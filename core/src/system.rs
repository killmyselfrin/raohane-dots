use std::fs;

use zbus::fdo;

/// Read-only, on-demand system information exposed to shell clients.
///
/// This interface deliberately performs no background polling. Continuous
/// sampling and client leases will be introduced as a separate API once the
/// snapshot contract has been validated.
#[derive(Debug, Default)]
pub struct System;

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
    /// the daemon does not run a background sampler.
    fn get_cpu_times(&self) -> fdo::Result<(u64, u64, u64, u64, u64, u64, u64, u64)> {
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

fn parse_cpu_times(contents: &str) -> Option<(u64, u64, u64, u64, u64, u64, u64, u64)> {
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
    use super::{parse_cpu_times, parse_meminfo, parse_uptime};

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
}
