# Raohane Core architecture

Status: initial implementation plan, updated alongside the first daemon
foundation. The Core API is experimental until a compatibility policy is
published.

## Purpose

Raohane Core owns session-scoped system capabilities that should not depend on
the lifetime of the Quickshell UI process. Quickshell remains responsible for
rendering, interaction and visual composition. Core provides shared system
state and controlled operations through a documented IPC boundary.

Core is not a replacement for system services such as NetworkManager,
PipeWire, BlueZ or logind. It is an adapter and coordinator for capabilities
that Raohane needs from those services and from the Linux session.

## Process model

```text
Hyprland / Wayland session
          |
          +-----------------------+
          |                       |
   Quickshell process       raohane-core
   QML surfaces             Rust + Tokio
          |                       |
          +------ session D-Bus --+
                                  |
                 +----------------+----------------+
                 |                |                |
              /proc            D-Bus APIs      Native backends
             /sys              system services  (future)
```

The daemon is a single user-session process. It must not run as root. The
first implementation exposes only a Manager interface so that process
ownership, activation and introspection can be validated before system
features are migrated.

## Responsibilities

### Core owns

- Session-level service lifecycle and readiness.
- Capability discovery and API version negotiation.
- Shared system snapshots and sampling policy.
- Subscription / lease accounting for expensive data sources.
- Backend health and structured diagnostics.
- Stable D-Bus contracts consumed by QML and CLI clients.

### Quickshell owns

- Windows, surfaces, focus and visual composition.
- User interaction and presentation state.
- Short-lived view-specific state.
- Rendering and animation.
- Calling Core APIs through a thin client adapter.

### Existing system services own

NetworkManager, PipeWire/WirePlumber, BlueZ, logind, portals and the
compositor remain authoritative for their domains. Core must not silently
duplicate their policy or bypass their permissions.

## D-Bus namespace

- Bus name: `org.raohane.Core1`
- Object path: `/org/raohane/Core1`
- Manager interface: `org.raohane.Core1.Manager`

The initial contract is versioned by the `Core1` namespace. Additive methods
and capabilities may be introduced during the experimental phase. Breaking
changes require a new interface namespace or an explicit migration plan.

## Planned API domains

| Domain | Proposed interface | First consumer |
|---|---|---|
| Manager | `org.raohane.Core1.Manager` | CLI, diagnostics, QML |\n| System | `org.raohane.Core1.System` | System information and widgets |
| System | `org.raohane.Core1.System` | System monitor widgets |
| Processes | `org.raohane.Core1.Processes` | Task Manager |
| Clipboard | `org.raohane.Core1.Clipboard` | Clipboard surface |
| Session | `org.raohane.Core1.Session` | Shell and lock policy |
| Devices | `org.raohane.Core1.Devices` | Control Center |

These are proposed domains, not implemented interfaces. Do not expose a
capability string until its behavior is implemented and tested.

## Sampling leases

System monitoring is the first planned backend because it can serve several
widgets without each widget starting its own polling process.

The intended lease model:

1. A client requests a lease for a named metric group and desired maximum
   update interval.
2. Core validates the request and returns an opaque lease identifier.
3. Multiple clients share one sampler per metric group.
4. The effective sampling interval is bounded by Core policy and the active
   leases; a client cannot request an unbounded high-frequency sampler.
5. Clients release leases explicitly. Disconnected clients are cleaned up.
6. When the last lease disappears, the sampler stops after a short grace
   period.
7. Samples carry a monotonic timestamp and validity metadata.

Leases must be tied to the D-Bus unique sender name so a client cannot release
another client's lease. Disconnect cleanup is mandatory. The API must also
define limits for lease count, sample frequency and payload size.

## Reliability and security

- Treat all D-Bus arguments as untrusted input.
- Bound arrays, strings, sample rates and outstanding requests.
- Do not execute arbitrary command strings supplied by clients.
- Prefer direct procfs/sysfs APIs or existing system D-Bus interfaces over
  shelling out.
- Operations that can terminate processes or alter devices require explicit
  authorization and narrow argument validation.
- A backend failure is isolated and reported; it must not crash the daemon.
- Use monotonic time for intervals and leases.
- Avoid retaining command lines or other potentially sensitive process data
  beyond the lifetime of an active Task Manager view.
- Log state transitions and failures, not clipboard contents or private data.

## Migration strategy

Do not rewrite all 31 QML service singletons at once.

1. Establish and test the daemon lifecycle and Manager contract.
2. Add a read-only system snapshot API.
3. Add demand-driven leases and move Task Manager sampling behind Core.
4. Introduce a thin QML client adapter and compare results with the existing
   implementation.
5. Migrate one service at a time, keeping a rollback path until parity is
   proven.
6. Add operations such as process termination only after permission and
   ownership semantics are reviewed.
7. Remove duplicated QML polling only after runtime tests confirm the new path.

## Explicit non-goals

- Replacing Quickshell or Hyprland.
- Reimplementing NetworkManager, PipeWire, BlueZ or logind.
- Starting one daemon per widget or per tiny feature.
- Moving animation, window layout or visual scene logic into Rust.
- Enabling the daemon automatically before package installation and recovery
  behavior are validated.
