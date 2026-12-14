use anyhow::Context;
use std::time::Duration;

use futures_util::StreamExt;
use tracing::{info, warn};
use zbus::connection::Builder;

mod leases;
mod system;
use system::{disconnected_unique_owner, System, SystemSignals};
use zbus::object_server::SignalEmitter;

const BUS_NAME: &str = "org.raohane.Core1";
const OBJECT_PATH: &str = "/org/raohane/Core1";
const SYSTEM_OBJECT_PATH: &str = "/org/raohane/Core1/System";
const INTERFACE_NAME: &str = "org.raohane.Core1.Manager";

#[derive(Debug, Default)]
struct Manager;

#[zbus::interface(name = "org.raohane.Core1.Manager")]
impl Manager {
    /// A lightweight health check for clients and diagnostics.
    fn ping(&self) -> String {
        "pong".to_owned()
    }

    /// Returns the semantic version of the running Core daemon.
    fn get_version(&self) -> String {
        env!("CARGO_PKG_VERSION").to_owned()
    }

    /// Returns the API capabilities implemented by this daemon.
    ///
    /// Capabilities are explicit so that clients can negotiate functionality
    /// without relying on daemon version string comparisons.
    fn get_capabilities(&self) -> Vec<String> {
        vec![
            "manager.ping".to_owned(),
            "manager.version".to_owned(),
            "manager.capabilities".to_owned(),
            "system.memory-snapshot".to_owned(),
            "system.uptime".to_owned(),
            "system.cpu-count".to_owned(),
            "system.cpu-times".to_owned(),
        ]
    }
}

#[tokio::main]
async fn main() -> anyhow::Result<()> {
    tracing_subscriber::fmt()
        .with_env_filter(
            tracing_subscriber::EnvFilter::try_from_default_env()
                .unwrap_or_else(|_| tracing_subscriber::EnvFilter::new("info")),
        )
        .with_target(false)
        .init();

    let system = System::default();
    let connection = Builder::session()
        .context("connect to the user D-Bus session")?
        .name(BUS_NAME)
        .context("request the Raohane Core D-Bus name")?
        .serve_at(OBJECT_PATH, Manager)
        .context("register the Raohane Core manager object")?
        .serve_at(SYSTEM_OBJECT_PATH, system.clone())
        .context("register the Raohane Core system object")?
        .build()
        .await
        .context("start the Raohane Core D-Bus service")?;

    info!(
        bus_name = BUS_NAME,
        object_path = OBJECT_PATH,
        system_object_path = SYSTEM_OBJECT_PATH,
        interface = INTERFACE_NAME,
        version = env!("CARGO_PKG_VERSION"),
        "Raohane Core is ready"
    );

    let owner_monitor_connection = connection.clone();
    let owner_monitor_system = system.clone();
    let owner_monitor = tokio::spawn(async move {
        if let Err(error) = run_owner_monitor(owner_monitor_connection, owner_monitor_system).await
        {
            tracing::error!(%error, "sampling lease owner monitor stopped");
        }
    });

    let expiry_system = system.clone();
    let expiry_worker = tokio::spawn(async move {
        run_lease_expiry(expiry_system).await;
    });

    let sampler_system = system.clone();
    let sampler_connection = connection.clone();
    let cpu_sampler = tokio::spawn(async move {
        if let Err(error) = run_cpu_sampler(sampler_connection, sampler_system).await {
            tracing::error!(%error, "CPU sampler stopped");
        }
    });

    wait_for_shutdown().await?;
    owner_monitor.abort();
    expiry_worker.abort();
    cpu_sampler.abort();

    // Keep the connection alive until the shutdown signal is received.
    drop(connection);
    info!("Raohane Core stopped cleanly");
    Ok(())
}

async fn run_owner_monitor(connection: zbus::Connection, system: System) -> anyhow::Result<()> {
    let proxy = zbus::fdo::DBusProxy::new(&connection)
        .await
        .context("create the D-Bus owner monitor")?;
    let mut owner_changes = proxy
        .receive_name_owner_changed()
        .await
        .context("subscribe to D-Bus NameOwnerChanged")?;

    loop {
        let signal = owner_changes
            .next()
            .await
            .context("D-Bus NameOwnerChanged stream ended")?;
        let args = signal
            .args()
            .context("decode D-Bus NameOwnerChanged signal")?;
        let name = args.name().to_string();
        let owner = disconnected_unique_owner(
            &name,
            args.old_owner().as_ref().is_some(),
            args.new_owner().as_ref().is_some(),
        );

        if let Some(owner) = owner {
            match system.remove_disconnected_owner(owner) {
                Ok(removed) if removed > 0 => {
                    info!(owner, removed, "removed leases for disconnected client");
                }
                Ok(_) => {}
                Err(error) => warn!(%error, owner, "could not clean up disconnected client leases"),
            }
        }
    }
}

async fn run_lease_expiry(system: System) {
    let mut expiry_tick = tokio::time::interval(Duration::from_secs(5));
    expiry_tick.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Skip);

    loop {
        expiry_tick.tick().await;
        match system.expire_leases() {
            Ok(expired) if expired > 0 => {
                info!(expired, "expired inactive sampling leases");
            }
            Ok(_) => {}
            Err(error) => warn!(%error, "could not expire sampling leases"),
        }
    }
}

async fn run_cpu_sampler(connection: zbus::Connection, system: System) -> anyhow::Result<()> {
    let emitter = SignalEmitter::new(&connection, SYSTEM_OBJECT_PATH)
        .context("create the CPU sampling signal emitter")?;
    let mut plan = system.subscribe_sampling_plan();

    loop {
        let Some(interval_ms) = *plan.borrow_and_update() else {
            if plan.changed().await.is_err() {
                return Ok(());
            }
            continue;
        };

        let interval = Duration::from_millis(u64::from(interval_ms));
        let start = tokio::time::Instant::now() + interval;
        let mut ticks = tokio::time::interval_at(start, interval);
        ticks.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Skip);

        loop {
            tokio::select! {
                changed = plan.changed() => {
                    if changed.is_err() {
                        return Ok(());
                    }
                    break;
                }
                _ = ticks.tick() => {
                    match system.read_cpu_times() {
                        Ok((user, nice, system_ticks, idle, iowait, irq, softirq, steal)) => {
                            if let Err(error) = emitter.cpu_sampled(
                                interval_ms,
                                user,
                                nice,
                                system_ticks,
                                idle,
                                iowait,
                                irq,
                                softirq,
                                steal,
                            ).await {
                                warn!(%error, "could not publish CPU sample");
                            }
                        }
                        Err(error) => warn!(%error, "could not read CPU counters"),
                    }
                }
            }
        }
    }
}

async fn wait_for_shutdown() -> anyhow::Result<()> {
    #[cfg(unix)]
    {
        use tokio::signal::unix::{signal, SignalKind};

        let mut terminate = signal(SignalKind::terminate()).context("register SIGTERM handler")?;

        tokio::select! {
            result = tokio::signal::ctrl_c() => {
                result.context("wait for Ctrl+C")?;
                info!("received interrupt signal");
            }
            _ = terminate.recv() => {
                info!("received termination signal");
            }
        }
    }

    #[cfg(not(unix))]
    {
        tokio::signal::ctrl_c().await.context("wait for Ctrl+C")?;
    }

    Ok(())
}

#[cfg(test)]
mod tests {
    use super::Manager;

    #[test]
    fn manager_reports_a_valid_version() {
        let version = Manager.get_version();
        assert!(!version.is_empty());
        assert!(version.split('.').count() >= 2);
    }

    #[test]
    fn manager_advertises_only_implemented_capabilities() {
        let capabilities = Manager.get_capabilities();

        assert!(capabilities.contains(&"manager.ping".to_owned()));
        assert!(capabilities.contains(&"manager.version".to_owned()));
        assert!(capabilities.contains(&"manager.capabilities".to_owned()));
        assert!(capabilities.contains(&"system.memory-snapshot".to_owned()));
        assert!(capabilities.contains(&"system.uptime".to_owned()));
        assert!(capabilities.contains(&"system.cpu-count".to_owned()));
        assert!(capabilities.contains(&"system.cpu-times".to_owned()));
        assert_eq!(capabilities.len(), 7);
    }

    #[test]
    fn manager_health_check_is_stable() {
        assert_eq!(Manager.ping(), "pong");
    }
}

#[cfg(test)]
mod dbus_tests {
    use super::*;
    use std::time::Duration;
    use tokio::time::timeout;
    use zbus::{connection::Builder, Proxy};

    async fn wait_for_plan(
        plan: &mut tokio::sync::watch::Receiver<Option<u32>>,
        expected: Option<u32>,
    ) {
        timeout(Duration::from_secs(4), async {
            loop {
                if *plan.borrow_and_update() == expected {
                    break;
                }
                plan.changed()
                    .await
                    .expect("sampling plan sender remains alive");
            }
        })
        .await
        .expect("sampling plan reaches expected interval");
    }

    #[tokio::test]
    async fn dbus_clients_share_sampler_and_disconnect_releases_their_leases() {
        let system = System::default();
        let service = Builder::session()
            .expect("session bus is available")
            .name(BUS_NAME)
            .expect("service name is available")
            .serve_at(OBJECT_PATH, Manager)
            .expect("manager object registers")
            .serve_at(SYSTEM_OBJECT_PATH, system.clone())
            .expect("system object registers")
            .build()
            .await
            .expect("service connection starts");

        let owner_monitor = {
            let connection = service.clone();
            let system = system.clone();
            tokio::spawn(async move {
                run_owner_monitor(connection, system)
                    .await
                    .expect("owner monitor remains active");
            })
        };
        let sampler = {
            let connection = service.clone();
            let system = system.clone();
            tokio::spawn(async move {
                run_cpu_sampler(connection, system)
                    .await
                    .expect("CPU sampler remains active");
            })
        };

        let client_a = Builder::session()
            .expect("client A connects to session bus")
            .build()
            .await
            .expect("client A connection starts");
        let client_b = Builder::session()
            .expect("client B connects to session bus")
            .build()
            .await
            .expect("client B connection starts");
        let proxy_a = Proxy::new(
            &client_a,
            BUS_NAME,
            SYSTEM_OBJECT_PATH,
            "org.raohane.Core1.System",
        )
        .await
        .expect("client A creates system proxy");
        let proxy_b = Proxy::new(
            &client_b,
            BUS_NAME,
            SYSTEM_OBJECT_PATH,
            "org.raohane.Core1.System",
        )
        .await
        .expect("client B creates system proxy");
        let mut samples = proxy_a
            .receive_signal("CpuSampled")
            .await
            .expect("client A subscribes to CPU samples");
        let mut plan = system.subscribe_sampling_plan();

        let grant_a: (String, u32) = proxy_a
            .call("AcquireSamplingLease", &("cpu", 1_000u32))
            .await
            .expect("client A acquires a sampling lease");
        assert_eq!(grant_a.1, 1_000);
        wait_for_plan(&mut plan, Some(1_000)).await;

        let grant_b: (String, u32) = proxy_b
            .call("AcquireSamplingLease", &("cpu", 250u32))
            .await
            .expect("client B acquires a faster sampling lease");
        assert_eq!(grant_b.1, 250);
        wait_for_plan(&mut plan, Some(250)).await;

        let sample = timeout(Duration::from_secs(3), samples.next())
            .await
            .expect("sampler publishes within three seconds");
        assert!(sample.is_some(), "CPU sample signal is delivered");

        drop(proxy_b);
        drop(client_b);
        wait_for_plan(&mut plan, Some(1_000)).await;

        let released: bool = proxy_a
            .call("ReleaseSamplingLease", &(grant_a.0,))
            .await
            .expect("client A releases its lease");
        assert!(released);
        wait_for_plan(&mut plan, None).await;

        let expiring_grant: (String, u32) = proxy_a
            .call("AcquireSamplingLease", &("cpu", 500u32))
            .await
            .expect("client A acquires a lease for TTL expiry");
        assert_eq!(expiring_grant.1, 500);
        wait_for_plan(&mut plan, Some(500)).await;

        // Exercise the production five-second worker against a real lease TTL.
        let expiry_worker = tokio::spawn(run_lease_expiry(system.clone()));
        timeout(Duration::from_secs(36), async {
            loop {
                if plan.borrow_and_update().is_none() {
                    break;
                }
                plan.changed()
                    .await
                    .expect("sampling plan sender remains alive");
            }
        })
        .await
        .expect("periodic expiry worker removes the lease after its 30-second TTL");

        let released_after_expiry: bool = proxy_a
            .call("ReleaseSamplingLease", &(expiring_grant.0,))
            .await
            .expect("releasing an expired lease remains idempotent");
        assert!(!released_after_expiry);
        expiry_worker.abort();

        owner_monitor.abort();
        sampler.abort();
        drop(proxy_a);
        drop(client_a);
        drop(service);
    }
}
