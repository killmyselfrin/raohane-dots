# Raohane Core

Raohane Core is the system-service layer planned for the Raohane desktop shell.
This first increment establishes the daemon boundary and a small, versioned
D-Bus manager interface. It intentionally does not replace existing QML
services yet.

## Current status

Implemented in this foundation:

- A standalone Rust executable.
- A session D-Bus name: `org.raohane.Core1`.
- An object path: `/org/raohane/Core1`.
- A manager interface: `org.raohane.Core1.Manager`.
- A read-only system interface for memory, uptime and available CPU count.
- Health, version and capability methods.
- On-demand memory, uptime, CPU-count and cumulative CPU-time snapshots from Linux procfs/runtime APIs.
- D-Bus sampling lease methods with caller ownership derived from the incoming message header.
- One demand-driven CPU sampler that follows the fastest active lease and emits aggregate counter snapshots through `CpuSampled`.
- Automatic lease cleanup on unique-name disconnect and periodic monotonic TTL expiry.
- A two-client D-Bus integration test covering shared sampler cadence, signal delivery, disconnect cleanup, final lease release and deterministic TTL expiry.
- Clean shutdown on SIGINT and SIGTERM.
- A user systemd unit template.
- An introspection XML contract.

Not implemented yet:

- Process enumeration or process control.
- Clipboard, network, Bluetooth, audio or display backends.
- Automatic installation, activation or migration from existing QML services.
- A stable public API guarantee.

## Build

Requirements: Rust 1.80 or newer, `dbus-run-session`/`dbus-daemon` for the isolated integration test, a working session D-Bus for manual runs, and the system
development libraries required by zbus on the target distribution.

From the repository root:

```sh
dbus-run-session -- cargo test --manifest-path core/Cargo.toml
cargo build --release --manifest-path core/Cargo.toml
```

The executable is produced at:

```text
core/target/release/raohane-core
```

## Run manually

Run the daemon from a graphical user session:

```sh
RUST_LOG=info cargo run --manifest-path core/Cargo.toml
```

In another terminal, inspect the service:

```sh
busctl --user introspect org.raohane.Core1 /org/raohane/Core1
busctl --user call org.raohane.Core1 /org/raohane/Core1 org.raohane.Core1.Manager Ping
busctl --user call org.raohane.Core1 /org/raohane/Core1 org.raohane.Core1.Manager GetVersion
busctl --user call org.raohane.Core1 /org/raohane/Core1 org.raohane.Core1.Manager GetCapabilities
busctl --user call org.raohane.Core1 /org/raohane/Core1/System org.raohane.Core1.System GetMemorySnapshot
busctl --user call org.raohane.Core1 /org/raohane/Core1/System org.raohane.Core1.System GetUptimeSeconds
busctl --user call org.raohane.Core1 /org/raohane/Core1/System org.raohane.Core1.System GetCpuCount
busctl --user call org.raohane.Core1 /org/raohane/Core1/System org.raohane.Core1.System GetCpuTimes
busctl --user call org.raohane.Core1 /org/raohane/Core1/System org.raohane.Core1.System AcquireSamplingLease su cpu 1000
```

Do not enable the supplied systemd unit yet. Its install path is a packaging
contract placeholder until the installer and Nix package are updated together.

## Design constraints

- The daemon runs as the logged-in user; it must not require root.
- D-Bus is the process boundary. QML remains a client, not a second owner of
  the same system state.
- Capabilities are negotiated explicitly rather than inferred from versions.
- Expensive sampling must be demand-driven and shared between clients.
- A failed optional backend must not take down the shell or unrelated services.
- Every API added after this bootstrap needs documented ownership, units,
  error behavior, cancellation and compatibility expectations.
