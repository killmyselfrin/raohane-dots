# Demand-driven sampling contract

Status: the in-memory lease registry is implemented and unit-tested. D-Bus methods,
disconnect monitoring and the shared background sampler are not wired yet; no
sampling capability is advertised by the daemon.

## Goals

- Run one sampler per metric group, regardless of the number of shell clients.
- Start sampling only while at least one valid client lease exists.
- Stop sampling when the last lease is released or expires.
- Keep the daemon independent from QML widgets and presentation concerns.
- Bound resource use and prevent one client from forcing an excessive polling rate.

## D-Bus ownership

A lease belongs to the caller's D-Bus **unique name**, obtained from the incoming
method message header (`Header::sender()`). The daemon must never accept an owner
name supplied as a method argument.

Every lease operation must verify both the lease ID and the caller's unique name.
A client must not be able to renew or release another client's lease, even if it
guesses its ID.

The daemon must observe `org.freedesktop.DBus.NameOwnerChanged` and remove every
lease belonging to a unique name when that connection disappears. Lease expiry
is a second safety net, not a replacement for disconnect cleanup.

## Proposed API

The following methods are proposed for `org.raohane.Core1.System`:

| Method | Contract |
|---|---|
| `AcquireSamplingLease(group, interval_ms)` | Creates a caller-owned lease and returns its opaque ID plus the effective interval. |
| `RenewSamplingLease(lease_id, interval_ms)` | Renews only a lease owned by the caller and updates its requested interval. |
| `ReleaseSamplingLease(lease_id)` | Releases only a lease owned by the caller. Releasing an already expired lease is idempotent. |

The initial supported group should be `cpu`. Additional groups are introduced
only when their sampler and payload contracts are implemented. Unknown groups
must return a typed D-Bus error.

## Limits and scheduling

- Requested intervals must be validated against a documented group-specific
  minimum and maximum. Initial CPU target: 250 ms minimum and 10,000 ms maximum.
- Bound both total active leases and leases per unique owner.
- Give each lease a short renewable lifetime (initial target: 30 seconds).
  Clients renew while actively consuming metrics.
- Use a monotonic clock for expiry and scheduling; wall-clock changes must not
  extend or prematurely expire a lease.
- For a group with multiple leases, use the fastest valid requested interval,
  clamped to the group's minimum. Do not start duplicate samplers.
- When the last lease disappears, cancel the group's sampler.
- Use Tokio's missed-tick skip behavior. A delayed event loop must not trigger a
  burst of catch-up reads.
- Read a metric snapshot once per sampling tick and fan the same snapshot out to
  all interested clients.

## Failure behavior

- Invalid intervals, unsupported groups, unknown IDs, ownership mismatches and
  exhausted limits must return explicit errors.
- A failed metric read must not terminate the daemon or unrelated samplers.
- A client disconnect must not leave a permanent lease.
- A client that stops renewing must lose its lease automatically.
- The daemon must not silently increase sampling frequency beyond the validated
  request.

## Implementation order

1. [x] Implement and unit-test the lease registry independently of D-Bus.
2. [ ] Wire caller identity and lease methods through zbus; test ownership isolation.
3. [ ] Add disconnect cleanup through `NameOwnerChanged` and expiry tests.
4. [ ] Implement one shared CPU sampler and a typed update signal.
5. [ ] Add a D-Bus integration test that acquires two leases, verifies one
   effective sampler plan, releases one lease, then verifies shutdown after the
   last lease is removed.
6. [ ] Only then advertise a sampling capability and begin QML client integration.

The existing `GetCpuTimes()` method remains an on-demand snapshot API throughout
this work. It must not be described as continuous sampling.
