# Raohane Core D-Bus API

The API is experimental. The authoritative initial introspection description
is `core/dbus/org.raohane.Core1.xml`.

## Connection

| Item | Value |
|---|---|
| Bus | User session bus |
| Bus name | `org.raohane.Core1` |
| Object | `/org/raohane/Core1` |
| Interface | `org.raohane.Core1.Manager` |

## Methods

### `Ping() -> s`

Returns `pong` when the daemon is responsive.

### `GetVersion() -> s`

Returns the daemon package version.

### `GetCapabilities() -> as`

Returns the implemented capability identifiers. The first release advertises:

- `manager.ping`
- `manager.version`
- `manager.capabilities`

Clients must treat this list as authoritative. Planned functionality must not
be advertised before it exists.

## Compatibility

The `Core1` namespace identifies the first API generation. The API is
experimental and may change before the first stable release. Consumers should
check capabilities instead of comparing version strings.

## System interface

Object path: `/org/raohane/Core1/System`

Interface: `org.raohane.Core1.System`

### `GetMemorySnapshot() -> (t, t, t)`

Returns total, available and used memory in bytes. Values are read from
`/proc/meminfo` on demand. The used value is calculated as total minus
available, not total minus free.

### `GetUptimeSeconds() -> t`

Returns whole system uptime seconds from `/proc/uptime`.

### `GetCpuCount() -> u`

Returns the logical CPU count available to the daemon process, respecting its
current CPU affinity.

These calls do not start a polling loop. Continuous CPU utilization,
subscriptions and sampling leases are future work.
