use anyhow::Context;
use tracing::info;
use zbus::connection::Builder;

// The registry is unit-tested independently; D-Bus wiring is the next increment.
#[allow(dead_code)]
mod leases;
mod system;
use system::System;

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

    let connection = Builder::session()
        .context("connect to the user D-Bus session")?
        .name(BUS_NAME)
        .context("request the Raohane Core D-Bus name")?
        .serve_at(OBJECT_PATH, Manager)
        .context("register the Raohane Core manager object")?
        .serve_at(SYSTEM_OBJECT_PATH, System)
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

    wait_for_shutdown().await?;

    // Keep the connection alive until the shutdown signal is received.
    drop(connection);
    info!("Raohane Core stopped cleanly");
    Ok(())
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
