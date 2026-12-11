use std::collections::HashMap;
use std::error::Error;
use std::fmt;
use std::time::{Duration, Instant};

pub const CPU_MIN_INTERVAL_MS: u32 = 250;
pub const CPU_MAX_INTERVAL_MS: u32 = 10_000;
pub const LEASE_TTL: Duration = Duration::from_secs(30);
const MAX_TOTAL_LEASES: usize = 128;
const MAX_LEASES_PER_OWNER: usize = 16;

#[derive(Clone, Copy, Debug, Eq, Hash, PartialEq)]
pub enum MetricGroup {
    Cpu,
}

impl MetricGroup {
    fn parse(value: &str) -> Result<Self, LeaseError> {
        match value {
            "cpu" => Ok(Self::Cpu),
            _ => Err(LeaseError::UnsupportedGroup),
        }
    }

    fn validate_interval(self, interval_ms: u32) -> Result<(), LeaseError> {
        let valid = match self {
            Self::Cpu => (CPU_MIN_INTERVAL_MS..=CPU_MAX_INTERVAL_MS).contains(&interval_ms),
        };
        if valid {
            Ok(())
        } else {
            Err(LeaseError::InvalidInterval)
        }
    }
}

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct LeaseGrant {
    pub lease_id: String,
    pub effective_interval_ms: u32,
}

#[derive(Debug, Eq, PartialEq)]
pub enum LeaseError {
    InvalidOwner,
    UnsupportedGroup,
    InvalidInterval,
    TooManyLeases,
    OwnerLimitReached,
    UnknownLease,
    OwnershipMismatch,
    IdentifierExhausted,
}

impl fmt::Display for LeaseError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let message = match self {
            Self::InvalidOwner => "D-Bus owner must be a non-empty unique name",
            Self::UnsupportedGroup => "metric group is not supported",
            Self::InvalidInterval => "sampling interval is outside the allowed range",
            Self::TooManyLeases => "global sampling lease limit reached",
            Self::OwnerLimitReached => "per-client sampling lease limit reached",
            Self::UnknownLease => "sampling lease does not exist or has expired",
            Self::OwnershipMismatch => "sampling lease belongs to another D-Bus client",
            Self::IdentifierExhausted => "sampling lease identifier space exhausted",
        };
        formatter.write_str(message)
    }
}

impl Error for LeaseError {}

#[derive(Debug)]
struct Lease {
    owner: String,
    group: MetricGroup,
    interval_ms: u32,
    expires_at: Instant,
}

/// In-memory lease registry. All expiry decisions use monotonic Instant.
///
/// IDs are opaque API handles, not authentication tokens. Every operation
/// still verifies the D-Bus unique name that owns the lease.
#[derive(Debug)]
pub struct LeaseRegistry {
    leases: HashMap<String, Lease>,
    next_id: u64,
}

impl Default for LeaseRegistry {
    fn default() -> Self {
        Self::new()
    }
}

impl LeaseRegistry {
    pub fn new() -> Self {
        Self {
            leases: HashMap::new(),
            next_id: 1,
        }
    }

    pub fn acquire(
        &mut self,
        owner: &str,
        group: &str,
        interval_ms: u32,
        now: Instant,
    ) -> Result<LeaseGrant, LeaseError> {
        self.expire(now);
        validate_owner(owner)?;
        let group = MetricGroup::parse(group)?;
        group.validate_interval(interval_ms)?;

        if self.leases.len() >= MAX_TOTAL_LEASES {
            return Err(LeaseError::TooManyLeases);
        }
        if self
            .leases
            .values()
            .filter(|lease| lease.owner == owner)
            .count()
            >= MAX_LEASES_PER_OWNER
        {
            return Err(LeaseError::OwnerLimitReached);
        }

        let lease_id = self.allocate_id()?;
        self.leases.insert(
            lease_id.clone(),
            Lease {
                owner: owner.to_owned(),
                group,
                interval_ms,
                expires_at: now + LEASE_TTL,
            },
        );

        Ok(LeaseGrant {
            lease_id,
            effective_interval_ms: self.effective_interval(group).unwrap_or(interval_ms),
        })
    }

    pub fn renew(
        &mut self,
        owner: &str,
        lease_id: &str,
        interval_ms: u32,
        now: Instant,
    ) -> Result<LeaseGrant, LeaseError> {
        self.expire(now);
        validate_owner(owner)?;

        let (group, lease_owner) = self
            .leases
            .get(lease_id)
            .map(|lease| (lease.group, lease.owner.clone()))
            .ok_or(LeaseError::UnknownLease)?;
        if lease_owner != owner {
            return Err(LeaseError::OwnershipMismatch);
        }
        group.validate_interval(interval_ms)?;

        let lease = self
            .leases
            .get_mut(lease_id)
            .ok_or(LeaseError::UnknownLease)?;
        lease.interval_ms = interval_ms;
        lease.expires_at = now + LEASE_TTL;

        Ok(LeaseGrant {
            lease_id: lease_id.to_owned(),
            effective_interval_ms: self.effective_interval(group).unwrap_or(interval_ms),
        })
    }

    /// Returns false when the lease has already expired or was already released.
    pub fn release(
        &mut self,
        owner: &str,
        lease_id: &str,
        now: Instant,
    ) -> Result<bool, LeaseError> {
        self.expire(now);
        validate_owner(owner)?;

        let Some(lease) = self.leases.get(lease_id) else {
            return Ok(false);
        };
        if lease.owner != owner {
            return Err(LeaseError::OwnershipMismatch);
        }
        self.leases.remove(lease_id);
        Ok(true)
    }

    /// Removes every lease owned by a disconnected D-Bus unique name.
    pub fn remove_owner(&mut self, owner: &str) -> usize {
        let before = self.leases.len();
        self.leases.retain(|_, lease| lease.owner != owner);
        before - self.leases.len()
    }

    /// Expires stale leases and returns the number removed.
    pub fn expire(&mut self, now: Instant) -> usize {
        let before = self.leases.len();
        self.leases.retain(|_, lease| lease.expires_at > now);
        before - self.leases.len()
    }

    pub fn effective_interval(&self, group: MetricGroup) -> Option<u32> {
        self.leases
            .values()
            .filter(|lease| lease.group == group)
            .map(|lease| lease.interval_ms)
            .min()
    }

    #[cfg(test)]
    pub fn lease_count(&self) -> usize {
        self.leases.len()
    }

    fn allocate_id(&mut self) -> Result<String, LeaseError> {
        let id = self.next_id;
        self.next_id = self
            .next_id
            .checked_add(1)
            .ok_or(LeaseError::IdentifierExhausted)?;
        Ok(format!("cpu-{id:016x}"))
    }
}

fn validate_owner(owner: &str) -> Result<(), LeaseError> {
    if owner.starts_with(':') && owner.len() > 1 {
        Ok(())
    } else {
        Err(LeaseError::InvalidOwner)
    }
}

#[cfg(test)]
mod tests {
    use super::{
        LeaseError, LeaseRegistry, MetricGroup, CPU_MAX_INTERVAL_MS, CPU_MIN_INTERVAL_MS, LEASE_TTL,
    };
    use std::time::{Duration, Instant};

    const OWNER_A: &str = ":1.42";
    const OWNER_B: &str = ":1.43";

    #[test]
    fn uses_fastest_interval_for_shared_group() {
        let now = Instant::now();
        let mut registry = LeaseRegistry::new();
        let slow = registry.acquire(OWNER_A, "cpu", 1_000, now).unwrap();
        let fast = registry.acquire(OWNER_B, "cpu", 500, now).unwrap();

        assert_eq!(slow.effective_interval_ms, 1_000);
        assert_eq!(fast.effective_interval_ms, 500);
        assert_eq!(registry.effective_interval(MetricGroup::Cpu), Some(500));

        registry.release(OWNER_B, &fast.lease_id, now).unwrap();
        assert_eq!(registry.effective_interval(MetricGroup::Cpu), Some(1_000));
    }

    #[test]
    fn rejects_invalid_owners_groups_and_intervals() {
        let now = Instant::now();
        let mut registry = LeaseRegistry::new();

        assert_eq!(
            registry.acquire("not-a-unique-name", "cpu", 500, now),
            Err(LeaseError::InvalidOwner)
        );
        assert_eq!(
            registry.acquire(OWNER_A, "memory", 500, now),
            Err(LeaseError::UnsupportedGroup)
        );
        assert_eq!(
            registry.acquire(OWNER_A, "cpu", CPU_MIN_INTERVAL_MS - 1, now),
            Err(LeaseError::InvalidInterval)
        );
        assert_eq!(
            registry.acquire(OWNER_A, "cpu", CPU_MAX_INTERVAL_MS + 1, now),
            Err(LeaseError::InvalidInterval)
        );
    }

    #[test]
    fn prevents_cross_owner_renewal_and_release() {
        let now = Instant::now();
        let mut registry = LeaseRegistry::new();
        let grant = registry.acquire(OWNER_A, "cpu", 500, now).unwrap();

        assert_eq!(
            registry.renew(OWNER_B, &grant.lease_id, 750, now),
            Err(LeaseError::OwnershipMismatch)
        );
        assert_eq!(
            registry.release(OWNER_B, &grant.lease_id, now),
            Err(LeaseError::OwnershipMismatch)
        );
        assert_eq!(registry.lease_count(), 1);
    }

    #[test]
    fn expires_leases_using_monotonic_time() {
        let now = Instant::now();
        let mut registry = LeaseRegistry::new();
        registry.acquire(OWNER_A, "cpu", 500, now).unwrap();

        assert_eq!(
            registry.expire(now + LEASE_TTL - Duration::from_millis(1)),
            0
        );
        assert_eq!(registry.expire(now + LEASE_TTL), 1);
        assert_eq!(registry.lease_count(), 0);
    }

    #[test]
    fn renews_lease_and_extends_expiry() {
        let now = Instant::now();
        let mut registry = LeaseRegistry::new();
        let grant = registry.acquire(OWNER_A, "cpu", 1_000, now).unwrap();
        let renewed_at = now + Duration::from_secs(20);

        let renewed = registry
            .renew(OWNER_A, &grant.lease_id, 750, renewed_at)
            .unwrap();
        assert_eq!(renewed.effective_interval_ms, 750);
        assert_eq!(registry.expire(now + LEASE_TTL + Duration::from_secs(1)), 0);
        assert_eq!(registry.expire(renewed_at + LEASE_TTL), 1);
    }

    #[test]
    fn removes_all_leases_when_owner_disconnects() {
        let now = Instant::now();
        let mut registry = LeaseRegistry::new();
        registry.acquire(OWNER_A, "cpu", 500, now).unwrap();
        registry.acquire(OWNER_A, "cpu", 750, now).unwrap();
        registry.acquire(OWNER_B, "cpu", 1_000, now).unwrap();

        assert_eq!(registry.remove_owner(OWNER_A), 2);
        assert_eq!(registry.lease_count(), 1);
        assert_eq!(registry.effective_interval(MetricGroup::Cpu), Some(1_000));
    }

    #[test]
    fn enforces_per_owner_lease_limit() {
        let now = Instant::now();
        let mut registry = LeaseRegistry::new();
        for _ in 0..16 {
            registry.acquire(OWNER_A, "cpu", 500, now).unwrap();
        }
        assert_eq!(
            registry.acquire(OWNER_A, "cpu", 500, now),
            Err(LeaseError::OwnerLimitReached)
        );
        assert_eq!(registry.lease_count(), 16);
    }

    #[test]
    fn enforces_global_lease_limit() {
        let now = Instant::now();
        let mut registry = LeaseRegistry::new();
        for index in 0..128 {
            let owner = format!(":1.{}", index + 1);
            registry.acquire(&owner, "cpu", 500, now).unwrap();
        }
        assert_eq!(
            registry.acquire(":1.999", "cpu", 500, now),
            Err(LeaseError::TooManyLeases)
        );
        assert_eq!(registry.lease_count(), 128);
    }

    #[test]
    fn release_is_idempotent_for_missing_lease() {
        let now = Instant::now();
        let mut registry = LeaseRegistry::new();
        assert!(!registry.release(OWNER_A, "cpu-missing", now).unwrap());
    }
}
