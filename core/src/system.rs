#![allow(clippy::too_many_arguments)] // D-Bus signal fields are intentionally flat API arguments.

use std::fs;
use std::sync::{Arc, Mutex};
use tokio::sync::watch;

use zbus::{fdo, message::Header, object_server::SignalEmitter};

use crate::leases::LeaseRegistry;

pub(crate) type CpuTimes = (u64, u64, u64, u64, u64, u64, u64, u64);

/// System information and shared sampling lease state exposed to shell clients.
///
/// The daemon's CPU sampler observes the shared lease plan and publishes typed
/// updates independently of on-demand snapshot calls.
#[derive(Clone, Debug)]
pub struct System {
    leases: Arc<Mutex<LeaseRegistry>>,
    sampling_plan: watch::Sender<Option<u32>>,
}

impl Default for System {
    fn default() -> Self {
        let (sampling_plan, _) = watch::channel(None);
        Self {
            leases: Arc::new(Mutex::new(LeaseRegistry::new())),
            sampling_plan,
        }
    }
}

#[zbus::interface(name = "org.raohane.Core1.System")]
impl System {
    /// Returns total, available and used memory in bytes, in that order.
    fn get_memory_snapshot(&self) -> fdo::Result<(u64, u64, u64)> {
        let contents = fs::read_to_string("/proc/meminfo")
            .map_err(|error| fdo::Error::Failed(error.to_string()))?;
        let (total_kib, available_kib) = parse_meminfo(&contents)
            .ok_or_else(|| fdo::Error::Failed("MemTotal or MemAvailable is unavailable".into()))?;

        let total = total_kib.saturating_mul(1024);
        let available = available_kib.saturating_mul(1024).min(total);
        let used = total.saturating_sub(available);
        Ok((total, available, used))
    }

    /// Returns the system uptime in whole seconds.
    fn get_uptime_seconds(&self) -> fdo::Result<u64> {
        let contents = fs::read_to_string("/proc/uptime")
            .map_err(|error| fdo::Error::Failed(error.to_string()))?;
        parse_uptime(&contents)
            .ok_or_else(|| fdo::Error::Failed("could not parse /proc/uptime".into()))
    }

    /// Returns cumulative aggregate CPU counters from /proc/stat.
    ///
    /// The tuple is user, nice, system, idle, iowait, irq, softirq and steal
    /// ticks. Clients calculate utilization from deltas between snapshots;
    /// continuous updates are delivered separately through the `CpuSampled` signal.
    fn get_cpu_times(&self) -> fdo::Result<CpuTimes> {
        let contents = fs::read_to_string("/proc/stat")
            .map_err(|error| fdo::Error::Failed(error.to_string()))?;
        parse_cpu_times(&contents).ok_or_else(|| {
            fdo::Error::Failed("could not parse aggregate CPU counters from /proc/stat".into())
        })
    }

    /// Returns the number of logical CPUs available to this process.
    fn get_cpu_count(&self) -> u32 {
        std::thread::available_parallelism()
            .map(|count| u32::try_from(count.get()).unwrap_or(u32::MAX))
            .unwrap_or(1)
    }

    /// Creates a lease owned by the unique name of the calling D-Bus connection.
    #[zbus(out_args("lease_id", "effective_interval_ms"))]
    fn acquire_sampling_lease(
        &self,
        #[zbus(header)] header: Header<'_>,
        group: String,
        interval_ms: u32,
    ) -> fdo::Result<(String, u32)> {
        let owner = caller_unique_name(&header)?;
        let mut leases = self
            .leases
            .lock()
            .map_err(|_| fdo::Error::Failed("sampling lease registry is unavailable".into()))?;
        let result = leases.acquire(&owner, &group, interval_ms, std::time::Instant::now());
        self.publish_sampling_plan(&leases);
        let grant = result.map_err(|error| fdo::Error::Failed(error.to_string()))?;
        Ok((grant.lease_id, grant.effective_interval_ms))
    }

    /// Renews a lease only when it belongs to the calling D-Bus connection.
    #[zbus(out_args("lease_id", "effective_interval_ms"))]
    fn renew_sampling_lease(
        &self,
        #[zbus(header)] header: Header<'_>,
        lease_id: String,
        interval_ms: u32,
    ) -> fdo::Result<(String, u32)> {
        let owner = caller_unique_name(&header)?;
        let mut leases = self
            .leases
            .lock()
            .map_err(|_| fdo::Error::Failed("sampling lease registry is unavailable".into()))?;
        let result = leases.renew(&owner, &lease_id, interval_ms, std::time::Instant::now());
        self.publish_sampling_plan(&leases);
        let grant = result.map_err(|error| fdo::Error::Failed(error.to_string()))?;
        Ok((grant.lease_id, grant.effective_interval_ms))
    }

    /// Releases a caller-owned lease. Releasing an absent lease is idempotent.
    #[zbus(out_args("released"))]
    fn release_sampling_lease(
        &self,
        #[zbus(header)] header: Header<'_>,
        lease_id: String,
    ) -> fdo::Result<bool> {
        let owner = caller_unique_name(&header)?;
        let mut leases = self
            .leases
            .lock()
            .map_err(|_| fdo::Error::Failed("sampling lease registry is unavailable".into()))?;
        let result = leases.release(&owner, &lease_id, std::time::Instant::now());
        self.publish_sampling_plan(&leases);
        let released = result.map_err(|error| fdo::Error::Failed(error.to_string()))?;
        Ok(released)
    }

    /// Emits one aggregate CPU counter snapshot to all subscribed clients.
    #[zbus(signal)]
    async fn cpu_sampled(
        emitter: &SignalEmitter<'_>,
        interval_ms: u32,
        user: u64,
        nice: u64,
        system: u64,
        idle: u64,
        iowait: u64,
        irq: u64,
        softirq: u64,
        steal: u64,
    ) -> zbus::Result<()>;
}

impl System {
    pub(crate) fn subscribe_sampling_plan(&self) -> watch::Receiver<Option<u32>> {
        self.sampling_plan.subscribe()
    }

    // Publish while holding the registry lock so concurrent mutations cannot
    // overwrite a newer plan. Unchanged intervals must not restart the timer.
    fn publish_sampling_plan(&self, leases: &LeaseRegistry) {
        let interval = leases.effective_interval(crate::leases::MetricGroup::Cpu);
        self.sampling_plan.send_if_modified(|current| {
            if *current == interval {
                return false;
            }
            *current = interval;
            true
        });
    }

    /// Reads aggregate CPU counters from procfs without holding the lease lock.
    pub(crate) fn read_cpu_times(&self) -> Result<CpuTimes, String> {
        let contents = fs::read_to_string("/proc/stat").map_err(|error| error.to_string())?;
        parse_cpu_times(&contents)
            .ok_or_else(|| "could not parse aggregate CPU counters from /proc/stat".to_owned())
    }

    /// Removes leases belonging to a D-Bus unique name that has disconnected.
    pub(crate) fn remove_disconnected_owner(&self, owner: &str) -> Result<usize, String> {
        let mut leases = self
            .leases
            .lock()
            .map_err(|_| "sampling lease registry is unavailable".to_owned())?;
        let removed = leases.remove_owner(owner);
        self.publish_sampling_plan(&leases);
        Ok(removed)
    }

    /// Periodically expires leases whose monotonic TTL has elapsed.
    pub(crate) fn expire_leases(&self) -> Result<usize, String> {
        self.expire_leases_at(std::time::Instant::now())
    }

    pub(crate) fn expire_leases_at(&self, now: std::time::Instant) -> Result<usize, String> {
        let mut leases = self
            .leases
            .lock()
            .map_err(|_| "sampling lease registry is unavailable".to_owned())?;
        let expired = leases.expire(now);
        self.publish_sampling_plan(&leases);
        Ok(expired)
    }
}

pub(crate) fn disconnected_unique_owner(
    name: &str,
    had_old_owner: bool,
    has_new_owner: bool,
) -> Option<&str> {
    if name.starts_with(':') && had_old_owner && !has_new_owner {
        Some(name)
    } else {
        None
    }
}

fn caller_unique_name(header: &Header<'_>) -> fdo::Result<String> {
    header
        .sender()
        .map(ToString::to_string)
        .ok_or_else(|| fdo::Error::Failed("D-Bus method call has no sender identity".into()))
}

fn parse_meminfo(contents: &str) -> Option<(u64, u64)> {
    let mut total = None;
    let mut available = None;

    for line in contents.lines() {
        let (key, value) = line.split_once(':')?;
        let mut fields = value.split_whitespace();
        let kib = fields.next()?.parse::<u64>().ok()?;

        match key {
            "MemTotal" if fields.next() == Some("kB") => total = Some(kib),
            "MemAvailable" if fields.next() == Some("kB") => available = Some(kib),
            _ => {}
        }
    }

    Some((total?, available?))
}

fn parse_cpu_times(contents: &str) -> Option<CpuTimes> {
    let line = contents.lines().find(|line| line.starts_with("cpu "))?;
    let mut fields = line.split_whitespace();
    if fields.next()? != "cpu" {
        return None;
    }

    let values = fields
        .take(8)
        .map(str::parse::<u64>)
        .collect::<Result<Vec<_>, _>>()
        .ok()?;
    if values.len() != 8 {
        return None;
    }

    Some((
        values[0], values[1], values[2], values[3], values[4], values[5], values[6], values[7],
    ))
}

fn parse_uptime(contents: &str) -> Option<u64> {
    let seconds = contents.split_whitespace().next()?.parse::<f64>().ok()?;
    if !seconds.is_finite() || seconds < 0.0 {
        return None;
    }
    Some(seconds.floor() as u64)
}

#[cfg(test)]
mod tests {
    use super::{
        caller_unique_name, disconnected_unique_owner, parse_cpu_times, parse_meminfo, parse_uptime,
    };
    use zbus::message::Header;

    #[test]
    fn parses_memory_values_as_kib() {
        let input =
            "MemTotal:       16384 kB\nMemFree:         4096 kB\nMemAvailable:    8192 kB\n";
        assert_eq!(parse_meminfo(input), Some((16384, 8192)));
    }

    #[test]
    fn rejects_incomplete_memory_snapshots() {
        assert_eq!(parse_meminfo("MemTotal: 16384 kB\n"), None);
    }

    #[test]
    fn parses_aggregate_cpu_counters_and_ignores_per_core_lines() {
        let input = "cpu  100 20 30 400 5 6 7 8 9 10\ncpu0 50 10 15 200 2 3 3 4\n";
        assert_eq!(parse_cpu_times(input), Some((100, 20, 30, 400, 5, 6, 7, 8)));
    }

    #[test]
    fn rejects_incomplete_cpu_counters() {
        assert_eq!(parse_cpu_times("cpu 1 2 3 4 5\n"), None);
    }

    #[test]
    fn parses_uptime_seconds_and_ignores_idle_time() {
        assert_eq!(parse_uptime("1234.99 987.65\n"), Some(1234));
    }

    #[test]
    fn rejects_invalid_uptime() {
        assert_eq!(parse_uptime("not-a-number 0.0"), None);
        assert_eq!(parse_uptime("-1.0 0.0"), None);
    }

    #[test]
    fn only_disconnected_unique_names_are_removed() {
        assert_eq!(
            disconnected_unique_owner(":1.42", true, false),
            Some(":1.42")
        );
        assert_eq!(disconnected_unique_owner(":1.42", true, true), None);
        assert_eq!(disconnected_unique_owner(":1.42", false, false), None);
        assert_eq!(
            disconnected_unique_owner("org.example.Client", true, false),
            None
        );
    }

    #[test]
    fn unchanged_sampling_plan_does_not_notify_receivers() {
        let system = super::System::default();
        let mut plan = system.subscribe_sampling_plan();
        let mut leases = system.leases.lock().unwrap();
        let now = std::time::Instant::now();
        leases.acquire(":1.42", "cpu", 500, now).unwrap();
        system.publish_sampling_plan(&leases);
        assert!(plan.has_changed().unwrap());
        assert_eq!(*plan.borrow_and_update(), Some(500));

        leases.acquire(":1.43", "cpu", 1_000, now).unwrap();
        system.publish_sampling_plan(&leases);
        assert!(!plan.has_changed().unwrap());

        leases.remove_owner(":1.42");
        system.publish_sampling_plan(&leases);
        assert!(plan.has_changed().unwrap());
        assert_eq!(*plan.borrow_and_update(), Some(1_000));
    }

    #[test]
    fn caller_identity_extractor_uses_zbus_message_header() {
        let _identity_extractor: fn(&Header<'_>) -> zbus::fdo::Result<String> = caller_unique_name;
    }
}
