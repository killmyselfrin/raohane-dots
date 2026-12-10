# Demand-driven sampling contract

Status: the in-memory lease registry is implemented and unit-tested. The three
lease methods are now wired to the D-Bus System interface and derive ownership
from the incoming message header. Disconnect monitoring through `NameOwnerChanged` and a periodic monotonic TTL
expiry worker are implemented. The shared CPU sampler and typed `CpuSampled` signal are implemented. The
sampler follows the fastest active CPU lease, stops when no lease remains, and
keeps read/emission failures from terminating the daemon. A live multi-connection
D-Bus integration test is still pending; no sampling capability is advertised.

## Goals

- Run one sampler per metric group, regardless of the number of shell clients.
- Start sampling only while at least one valid client lease exists.
- Stop sampling when the last lease is released or expires.
- Keep the daemon independent from QML widgets and presentation concerns.
- Bound resource use and prevent one client from forcing an excessive polling rate.

## D-Bus ownership

A lease belongs to the caller's D-Bus **unique name**, obtained from the incoming
method message header via zbus `Header::sender()`. The daemon never accepts an
owner name supplied as a method argument.

Every lease operation verifies both the lease ID and the caller's unique name.
A client cannot renew or release another client's lease, even if it guesses its ID.

The daemon must observe `org.freedesktop.DBus.NameOwnerChanged` and remove every
lease belonging to a unique name when that connection disappears. Lease expiry
is a second safety net, not a replacement for disconnect cleanup.

## D-Bus API

The following methods are exposed by `org.raohane.Core1.System`:

| Method | Contract |
|---|---|
| `AcquireSamplingLease(group, interval_ms)` | Creates a caller-owned lease and returns its opaque ID plus the effective interval. |
| `RenewSamplingLease(lease_id, interval_ms)` | Renews only a lease owned by the caller and updates its requested interval. |
| `ReleaseSamplingLease(lease_id)` | Releases only a lease owned by the caller. Releasing an absent or expired lease is idempotent. |

The initial supported group is `cpu`. Additional groups are introduced only
when their sampler and payload contracts are implemented. Unknown groups return
an explicit D-Bus failure.

## Limits and scheduling

- Requested CPU intervals are limited to 250–10,000 ms.
- Bound both total active leases and leases per unique owner.
- Each lease has a renewable lifetime of 30 seconds. Clients renew while active.
- Use a monotonic clock for expiry and scheduling; wall-clock changes must not
  extend or prematurely expire a lease.
- For a group with multiple leases, use the fastest valid requested interval.
- When the last lease disappears, cancel the group's sampler.
- Use Tokio's missed-tick skip behavior. A delayed event loop must not trigger a
  burst of catch-up reads.
- Read a metric snapshot once per sampling tick and fan the same snapshot out to
  all interested clients.

## Failure behavior

- Invalid intervals, unsupported groups, unknown IDs, ownership mismatches and
  exhausted limits return explicit D-Bus failures.
- A failed metric read must not terminate the daemon or unrelated samplers.
- A client disconnect must not leave a permanent lease.
- A client that stops renewing must lose its lease automatically.
- The daemon must not silently increase sampling frequency beyond the validated
  request.

## Implementation order

1. [x] Implement and unit-test the lease registry independently of D-Bus.
2. [x] Wire caller identity and lease methods through zbus; ownership checks are
   enforced by the registry. A live multi-connection D-Bus test remains pending.
3. [x] Remove leases when their unique D-Bus owner disconnects and periodically
   expire leases using monotonic time.
4. [x] Implement one shared CPU sampler and a typed update signal.
5. [ ] Add a D-Bus integration test that acquires two leases, verifies one
   effective sampler plan and signal delivery, releases one lease, then verifies
   shutdown after the last lease is removed.
6. [ ] Only then advertise a sampling capability and begin QML client integration.

The existing `GetCpuTimes()` method remains an on-demand snapshot API. It is
not continuous sampling.
