//! Proof of work. RandomX is built around what ordinary CPUs are good at, so a
//! household desktop is not shut out by specialised mining hardware.

use std::sync::{Arc, Mutex};

use randomx_rs::{RandomXCache, RandomXDataset, RandomXError, RandomXFlag, RandomXVM};

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Algorithm {
    RandomX,
    /// One BLAKE2b. Offers no protection at all; exists so tests of everything
    /// except the hash finish quickly.
    InsecureFast,
}

/// Memory mode for [`Algorithm::RandomX`].
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Mode {
    /// 256 MiB cache per context. The default, always used to check blocks.
    #[default]
    Light,
    /// Full ~2 GiB dataset shared across hashers built from the same context.
    Fast,
}

/// Blocks each RandomX key lasts.
pub const KEY_PERIOD: u64 = 2_048;
/// Blocks between the key block and the first block that uses it, so nodes
/// can prepare the next key in time.
pub const KEY_DELAY: u64 = 64;

/// Height of the block whose id is the RandomX key at `height`.
pub fn key_height(height: u64) -> u64 {
    if height <= KEY_PERIOD + KEY_DELAY {
        0
    } else {
        (height - KEY_DELAY - 1) / KEY_PERIOD * KEY_PERIOD
    }
}

#[derive(Clone)]
struct SharedCache(RandomXCache);

// SAFETY: `RandomXCache` owns an `Arc<RandomXCacheInner>` whose underlying
// `randomx_cache` is completely initialized in `RandomXCache::new` and never
// mutated afterward; RandomX VMs only read from it, and `Drop` runs only when
// the last `Arc` reference is released.
unsafe impl Send for SharedCache {}
// SAFETY: See `Send`; concurrent read-only access from multiple VMs is safe.
unsafe impl Sync for SharedCache {}

#[derive(Clone)]
struct SharedDataset(RandomXDataset);

// SAFETY: `RandomXDataset` owns an `Arc<RandomXDatasetInner>` whose underlying
// `randomx_dataset` is allocated and fully initialized (`start = 0`) before
// construction returns. Afterward it is read-only across VMs, and `Drop` runs
// only when the last `Arc` reference is released.
unsafe impl Send for SharedDataset {}
// SAFETY: See `Send`; concurrent read-only access from multiple mining VMs is
// safe and how RandomX fast mode is designed to be shared.
unsafe impl Sync for SharedDataset {}

trait Backend: Send + Sync {
    type Cache: Clone + Send + Sync;
    type Dataset: Clone + Send + Sync;
    type Vm;

    fn alloc_cache(&self, key: &[u8; 32]) -> Result<Self::Cache, RandomXError>;
    fn alloc_dataset(&self, cache: &Self::Cache) -> Result<Self::Dataset, RandomXError>;
    fn light_vm(&self, cache: &Self::Cache) -> Result<Self::Vm, RandomXError>;
    fn fast_vm(&self, dataset: &Self::Dataset) -> Result<Self::Vm, RandomXError>;
    fn calculate_hash(&self, vm: &Self::Vm, input: &[u8]) -> Result<[u8; 32], RandomXError>;
}

#[derive(Clone, Copy, Default)]
struct RealBackend;

impl Backend for RealBackend {
    type Cache = SharedCache;
    type Dataset = SharedDataset;
    type Vm = RandomXVM;

    fn alloc_cache(&self, key: &[u8; 32]) -> Result<Self::Cache, RandomXError> {
        let flags = RandomXFlag::get_recommended_flags();
        RandomXCache::new(flags, key).map(SharedCache)
    }

    fn alloc_dataset(&self, cache: &Self::Cache) -> Result<Self::Dataset, RandomXError> {
        RandomXDataset::new(RandomXFlag::FLAG_DEFAULT, cache.0.clone(), 0).map(SharedDataset)
    }

    fn light_vm(&self, cache: &Self::Cache) -> Result<Self::Vm, RandomXError> {
        let flags = RandomXFlag::get_recommended_flags();
        RandomXVM::new(flags, Some(cache.0.clone()), None)
    }

    fn fast_vm(&self, dataset: &Self::Dataset) -> Result<Self::Vm, RandomXError> {
        let flags = RandomXFlag::get_recommended_flags() | RandomXFlag::FLAG_FULL_MEM;
        RandomXVM::new(flags, None, Some(dataset.0.clone()))
    }

    fn calculate_hash(&self, vm: &Self::Vm, input: &[u8]) -> Result<[u8; 32], RandomXError> {
        let out = vm.calculate_hash(input)?;
        Ok(out.try_into().expect("RandomX returns 32 bytes"))
    }
}

type FallbackHandler = Box<dyn Fn(&RandomXError) + Send + Sync>;

enum PreparedKey<B: Backend> {
    Light { key: [u8; 32], cache: B::Cache },
    Fast { key: [u8; 32], dataset: B::Dataset },
}

impl<B: Backend> Clone for PreparedKey<B> {
    fn clone(&self) -> Self {
        match self {
            Self::Light { key, cache } => Self::Light {
                key: *key,
                cache: cache.clone(),
            },
            Self::Fast { key, dataset } => Self::Fast {
                key: *key,
                dataset: dataset.clone(),
            },
        }
    }
}

impl<B: Backend> PreparedKey<B> {
    fn key(&self) -> &[u8; 32] {
        match self {
            Self::Light { key, .. } | Self::Fast { key, .. } => key,
        }
    }
}

struct SharedState<B: Backend> {
    mode: Mode,
    current: Option<PreparedKey<B>>,
    on_fallback: Option<FallbackHandler>,
}

struct ContextInner<B: Backend> {
    algorithm: Algorithm,
    backend: B,
    state: Mutex<SharedState<B>>,
}

impl<B: Backend> ContextInner<B> {
    fn new(backend: B, algorithm: Algorithm, mode: Mode) -> Self {
        Self {
            algorithm,
            backend,
            state: Mutex::new(SharedState {
                mode,
                current: None,
                on_fallback: None,
            }),
        }
    }

    fn set_on_fallback(&self, handler: FallbackHandler) {
        self.state
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .on_fallback = Some(handler);
    }

    fn prepare(&self, key: &[u8; 32]) -> Result<PreparedKey<B>, RandomXError> {
        let mut fallback_notice = None;
        let prepared = {
            let mut state = self.state.lock().unwrap_or_else(|e| e.into_inner());
            if let Some(current) = state.current.as_ref().filter(|c| c.key() == key) {
                return Ok(current.clone());
            }
            // Release our reference first. VMs still finishing the old key
            // keep its memory alive until they switch keys or exit.
            state.current = None;

            let cache = self.backend.alloc_cache(key)?;
            let prepared = match state.mode {
                Mode::Light => PreparedKey::Light { key: *key, cache },
                Mode::Fast => match self.backend.alloc_dataset(&cache) {
                    Ok(dataset) => PreparedKey::Fast { key: *key, dataset },
                    Err(err) => {
                        state.mode = Mode::Light;
                        fallback_notice = state.on_fallback.take().map(|cb| (cb, err));
                        PreparedKey::Light { key: *key, cache }
                    }
                },
            };
            state.current = Some(prepared.clone());
            prepared
        };
        if let Some((cb, err)) = fallback_notice {
            cb(&err);
        }
        Ok(prepared)
    }
}

/// Shared configuration and dataset/cache state for a group of [`Hasher`]s.
///
/// In [`Mode::Fast`], hashers created from the same context share one ~2 GiB
/// dataset and rebuild it once when the RandomX key changes.
#[derive(Clone)]
pub struct HasherContext(Arc<ContextInner<RealBackend>>);

impl HasherContext {
    pub fn new(algorithm: Algorithm, mode: Mode) -> Self {
        Self(Arc::new(ContextInner::new(RealBackend, algorithm, mode)))
    }

    /// Calls `f` once if [`Mode::Fast`] cannot create the dataset and falls
    /// back to [`Mode::Light`].
    pub fn on_fallback(self, f: impl Fn(&RandomXError) + Send + Sync + 'static) -> Self {
        self.0.set_on_fallback(Box::new(f));
        self
    }

    pub fn hasher(&self) -> Hasher {
        Hasher(HasherCore {
            context: self.0.clone(),
            vm: None,
        })
    }
}

struct HasherCore<B: Backend> {
    context: Arc<ContextInner<B>>,
    vm: Option<([u8; 32], B::Vm)>,
}

impl<B: Backend> HasherCore<B> {
    fn hash(&mut self, key: &[u8; 32], input: &[u8]) -> Result<[u8; 32], RandomXError> {
        if self.context.algorithm == Algorithm::InsecureFast {
            return Ok(blake2_256(&[key, input].concat()));
        }
        if self.vm.as_ref().is_none_or(|(loaded, _)| loaded != key) {
            // Drop any previous VM (and its reference to the old dataset) before
            // requesting the new key so old dataset memory can be released.
            self.vm = None;
            let prepared = self.context.prepare(key)?;
            let vm = match prepared {
                PreparedKey::Light { cache, .. } => self.context.backend.light_vm(&cache)?,
                PreparedKey::Fast { dataset, .. } => self.context.backend.fast_vm(&dataset)?,
            };
            self.vm = Some((*key, vm));
        }
        let (_, vm) = self.vm.as_ref().expect("loaded above");
        self.context.backend.calculate_hash(vm, input)
    }
}

/// Hashes with one key loaded, reloading when asked for another.
pub struct Hasher(HasherCore<RealBackend>);

impl Hasher {
    /// Creates a standalone hasher. RandomX uses light mode (256 MiB cache).
    pub fn new(algorithm: Algorithm) -> Self {
        HasherContext::new(algorithm, Mode::Light).hasher()
    }

    pub fn hash(&mut self, key: &[u8; 32], input: &[u8]) -> Result<[u8; 32], RandomXError> {
        self.0.hash(key, input)
    }
}

/// BLAKE2b with a 32-byte output.
pub fn blake2_256(data: &[u8]) -> [u8; 32] {
    use blake2::{digest::consts::U32, Blake2b, Digest};
    Blake2b::<U32>::digest(data).into()
}

#[cfg(test)]
mod tests {
    use std::sync::atomic::{AtomicUsize, Ordering};

    use super::*;

    struct MockStats {
        cache_allocs: AtomicUsize,
        dataset_allocs: AtomicUsize,
        light_vms: AtomicUsize,
        fast_vms: AtomicUsize,
        fail_cache: AtomicUsize,
        fail_dataset_at: AtomicUsize,
    }

    impl MockStats {
        fn new() -> Self {
            Self {
                cache_allocs: AtomicUsize::new(0),
                dataset_allocs: AtomicUsize::new(0),
                light_vms: AtomicUsize::new(0),
                fast_vms: AtomicUsize::new(0),
                fail_cache: AtomicUsize::new(0),
                fail_dataset_at: AtomicUsize::new(0),
            }
        }
    }

    #[derive(Clone)]
    struct MockBackend {
        stats: Arc<MockStats>,
    }

    impl MockBackend {
        fn new() -> Self {
            Self {
                stats: Arc::new(MockStats::new()),
            }
        }
    }

    impl Backend for MockBackend {
        type Cache = [u8; 32];
        type Dataset = [u8; 32];
        type Vm = [u8; 32];

        fn alloc_cache(&self, key: &[u8; 32]) -> Result<Self::Cache, RandomXError> {
            let n = self.stats.cache_allocs.fetch_add(1, Ordering::SeqCst) + 1;
            let fail = self.stats.fail_cache.load(Ordering::SeqCst);
            if fail != 0 && n >= fail {
                return Err(RandomXError::CreationError("mock cache oom".into()));
            }
            Ok(*key)
        }

        fn alloc_dataset(&self, cache: &Self::Cache) -> Result<Self::Dataset, RandomXError> {
            let n = self.stats.dataset_allocs.fetch_add(1, Ordering::SeqCst) + 1;
            let fail = self.stats.fail_dataset_at.load(Ordering::SeqCst);
            if fail != 0 && n >= fail {
                return Err(RandomXError::CreationError("mock dataset oom".into()));
            }
            Ok(*cache)
        }

        fn light_vm(&self, cache: &Self::Cache) -> Result<Self::Vm, RandomXError> {
            self.stats.light_vms.fetch_add(1, Ordering::SeqCst);
            Ok(*cache)
        }

        fn fast_vm(&self, dataset: &Self::Dataset) -> Result<Self::Vm, RandomXError> {
            self.stats.fast_vms.fetch_add(1, Ordering::SeqCst);
            Ok(*dataset)
        }

        fn calculate_hash(&self, vm: &Self::Vm, input: &[u8]) -> Result<[u8; 32], RandomXError> {
            Ok(blake2_256(&[vm.as_slice(), input].concat()))
        }
    }

    fn mock_hasher(ctx: &Arc<ContextInner<MockBackend>>) -> HasherCore<MockBackend> {
        HasherCore {
            context: ctx.clone(),
            vm: None,
        }
    }

    #[test]
    fn light_mode_never_allocates_a_dataset() {
        assert_eq!(Mode::default(), Mode::Light);
        let backend = MockBackend::new();
        let ctx = Arc::new(ContextInner::new(
            backend.clone(),
            Algorithm::RandomX,
            Mode::Light,
        ));
        let mut h = mock_hasher(&ctx);
        for key in [[1; 32], [2; 32]] {
            h.hash(&key, b"input").unwrap();
        }
        assert_eq!(backend.stats.light_vms.load(Ordering::SeqCst), 2);
        assert_eq!(backend.stats.fast_vms.load(Ordering::SeqCst), 0);
        assert_eq!(backend.stats.dataset_allocs.load(Ordering::SeqCst), 0);
    }

    #[test]
    fn fast_mode_shares_one_dataset_across_threads_and_key_changes() {
        let backend = MockBackend::new();
        let ctx = Arc::new(ContextInner::new(
            backend.clone(),
            Algorithm::RandomX,
            Mode::Fast,
        ));
        let key_a = [0x11; 32];
        let key_b = [0x22; 32];

        let hash_on_four_threads = |key: [u8; 32]| {
            std::thread::scope(|s| {
                let handles: Vec<_> = (0..4)
                    .map(|i| {
                        let ctx = &ctx;
                        s.spawn(move || {
                            let mut h = mock_hasher(ctx);
                            let first = h.hash(&key, b"same").unwrap();
                            let second = h.hash(&key, &[i]).unwrap();
                            assert_ne!(first, second);
                            first
                        })
                    })
                    .collect();
                handles
                    .into_iter()
                    .map(|j| j.join().unwrap())
                    .collect::<Vec<_>>()
            })
        };

        let hashes_a = hash_on_four_threads(key_a);
        assert!(hashes_a.windows(2).all(|w| w[0] == w[1]));
        assert_eq!(backend.stats.cache_allocs.load(Ordering::SeqCst), 1);
        assert_eq!(backend.stats.dataset_allocs.load(Ordering::SeqCst), 1);
        assert_eq!(backend.stats.fast_vms.load(Ordering::SeqCst), 4);
        assert_eq!(backend.stats.light_vms.load(Ordering::SeqCst), 0);

        let hashes_b = hash_on_four_threads(key_b);
        assert!(hashes_b.windows(2).all(|w| w[0] == w[1]));
        assert_ne!(hashes_a[0], hashes_b[0]);
        assert_eq!(backend.stats.cache_allocs.load(Ordering::SeqCst), 2);
        assert_eq!(backend.stats.dataset_allocs.load(Ordering::SeqCst), 2);
        assert_eq!(backend.stats.fast_vms.load(Ordering::SeqCst), 8);
        assert_eq!(backend.stats.light_vms.load(Ordering::SeqCst), 0);
    }

    #[test]
    fn fast_mode_falls_back_to_light_once_when_dataset_cannot_be_created() {
        let backend = MockBackend::new();
        backend.stats.fail_dataset_at.store(1, Ordering::SeqCst);
        let fallback_calls = Arc::new(AtomicUsize::new(0));
        let ctx = Arc::new(ContextInner::new(
            backend.clone(),
            Algorithm::RandomX,
            Mode::Fast,
        ));
        {
            let calls = fallback_calls.clone();
            ctx.set_on_fallback(Box::new(move |_| {
                calls.fetch_add(1, Ordering::SeqCst);
            }));
        }

        let key_a = [0xAA; 32];
        let key_b = [0xBB; 32];
        let mut h1 = mock_hasher(&ctx);
        let mut h2 = mock_hasher(&ctx);

        let out_a1 = h1.hash(&key_a, b"input").unwrap();
        let out_a2 = h2.hash(&key_a, b"input").unwrap();
        assert_eq!(out_a1, out_a2);
        assert_eq!(fallback_calls.load(Ordering::SeqCst), 1);
        assert_eq!(backend.stats.cache_allocs.load(Ordering::SeqCst), 1);

        // Once fallen back, subsequent key changes stay in light mode without repeating dataset failures.
        let out_b = h1.hash(&key_b, b"input").unwrap();
        assert_ne!(out_a1, out_b);
        assert_eq!(fallback_calls.load(Ordering::SeqCst), 1);
        assert_eq!(backend.stats.dataset_allocs.load(Ordering::SeqCst), 1);
        assert_eq!(backend.stats.light_vms.load(Ordering::SeqCst), 3);
        assert_eq!(backend.stats.fast_vms.load(Ordering::SeqCst), 0);
    }

    #[test]
    fn fast_mode_falls_back_if_key_change_dataset_fails() {
        let backend = MockBackend::new();
        backend.stats.fail_dataset_at.store(2, Ordering::SeqCst);
        let fallback_calls = Arc::new(AtomicUsize::new(0));
        let ctx = Arc::new(ContextInner::new(
            backend.clone(),
            Algorithm::RandomX,
            Mode::Fast,
        ));
        {
            let calls = fallback_calls.clone();
            ctx.set_on_fallback(Box::new(move |_| {
                calls.fetch_add(1, Ordering::SeqCst);
            }));
        }

        let mut h = mock_hasher(&ctx);
        let a = h.hash(&[1; 32], b"x").unwrap();
        let b = h.hash(&[2; 32], b"x").unwrap();
        assert_ne!(a, b);
        assert_eq!(fallback_calls.load(Ordering::SeqCst), 1);
        assert_eq!(backend.stats.fast_vms.load(Ordering::SeqCst), 1);
        assert_eq!(backend.stats.light_vms.load(Ordering::SeqCst), 1);
    }

    #[test]
    fn cache_allocation_failure_returns_error_without_fallback() {
        let backend = MockBackend::new();
        backend.stats.fail_cache.store(1, Ordering::SeqCst);
        let fallback_calls = Arc::new(AtomicUsize::new(0));
        let ctx = Arc::new(ContextInner::new(backend, Algorithm::RandomX, Mode::Fast));
        {
            let calls = fallback_calls.clone();
            ctx.set_on_fallback(Box::new(move |_| {
                calls.fetch_add(1, Ordering::SeqCst);
            }));
        }

        let mut h = mock_hasher(&ctx);
        assert!(h.hash(&[1; 32], b"x").is_err());
        assert_eq!(fallback_calls.load(Ordering::SeqCst), 0);
    }

    #[test]
    fn fast_and_light_modes_produce_identical_hashes_across_key_change() {
        let key_a = [0x11; 32];
        let key_b = [0x22; 32];
        let inputs = [
            b"This is a test".as_slice(),
            b"block-header-1".as_slice(),
            b"block-header-2".as_slice(),
        ];

        let mut light = Hasher::new(Algorithm::RandomX);
        let light_a: Vec<[u8; 32]> = inputs
            .iter()
            .map(|&input| light.hash(&key_a, input).unwrap())
            .collect();
        let light_b: Vec<[u8; 32]> = inputs
            .iter()
            .map(|&input| light.hash(&key_b, input).unwrap())
            .collect();
        assert_eq!(light.hash(&key_a, inputs[0]).unwrap(), light_a[0]);
        assert_ne!(light_a[0], light_b[0]);
        drop(light);

        let ctx = HasherContext::new(Algorithm::RandomX, Mode::Fast)
            .on_fallback(|err| panic!("fast mode unexpectedly fell back to light mode: {err}"));

        // Two threads share the single fast-mode dataset for `key_a`, then exit
        // before the key change so peak memory stays at one dataset.
        std::thread::scope(|s| {
            for _ in 0..2 {
                let ctx = &ctx;
                let light_a = &light_a;
                s.spawn(move || {
                    let mut fast = ctx.hasher();
                    for (&input, expected) in inputs.iter().zip(light_a) {
                        assert_eq!(&fast.hash(&key_a, input).unwrap(), expected);
                    }
                });
            }
        });

        let mut fast = ctx.hasher();
        assert_eq!(fast.hash(&key_a, inputs[0]).unwrap(), light_a[0]);
        for (&input, expected) in inputs.iter().zip(&light_b) {
            assert_eq!(&fast.hash(&key_b, input).unwrap(), expected);
        }
        assert_eq!(fast.hash(&key_a, inputs[0]).unwrap(), light_a[0]);
    }
}
