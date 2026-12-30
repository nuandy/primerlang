# Benchmarks

Seven small benchmarks implemented using the same algorithms and inputs in Primer, Rust, Go, and Python. `run.sh` verifies that every implementation produces identical output before timing.

```sh
sh benchmarks/run.sh              # build, verify, and time all benchmarks
sh benchmarks/run.sh fib words    # run a subset
```

Requires [hyperfine](https://github.com/sharkdp/hyperfine), `cargo`, `go`, and `python3`. Binaries, raw hyperfine results, and `results.md` are written to `benchmarks/out`.

## Programs

| Benchmark | Workload | What it exercises |
|---|---|---|
| `fib` | Recursive `fib(35)` | Function call overhead and checked integer arithmetic |
| `sieve` | Sieve of Eratosthenes up to 20,000,000 (`Bytes` array) | Tight loop byte indexing and writes |
| `trees` | Binary tree allocation, traversal, and deallocation (Benchmarks Game, without stretch tree) | Allocator throughput |
| `words` | Join 2,000,000 words, split, and count frequencies in a `Map` | Strings, `split`, and hash maps with `Text` keys |
| `sha` | Generate 64 MiB and compute SHA-256 | `primer.crypto` |
| `json_bench` | Serialize 200,000 objects to JSON, parse back, and sum `id` fields | `primer.json` |
| `hello` | Print one line and exit | Process startup and teardown |

## Results

Measured on an Apple M5 Pro (24 GB, macOS 27.3) on December 22, 2026: median of 10 runs (50 for `hello`, 3-5 for Python) after 1 warmup run.

| Benchmark | Primer | Rust | Rust (checked) | Go | Python |
|---|---|---|---|---|---|
| fib | 27.7 ms | 13.7 ms | 20.3 ms | 21.4 ms | 477.6 ms |
| sieve | 40.0 ms | 36.9 ms | 37.9 ms | 34.6 ms | 3,207.8 ms |
| trees | **355.1 ms** | 643.7 ms | 676.6 ms | 519.4 ms | 2,691.7 ms |
| words | **100.1 ms** | 135.9 ms | 140.0 ms | 107.6 ms | 552.9 ms |
| sha | 76.8 ms | 134.9 ms | 134.8 ms | 55.0 ms | 2,602.3 ms |
| json_bench | **107.6 ms** | 120.7 ms | 120.4 ms | 230.5 ms | 245.8 ms |
| hello | 1.0 ms | 1.0 ms | 0.9 ms | 1.3 ms | 10.8 ms |

Peak RSS and binary size:

| Metric | Primer | Rust | Go |
|---|---|---|---|
| fib, hello | 2 MB | 2 MB | 4 MB |
| sieve | 22 MB | 22 MB | 25 MB |
| trees | 35 MB | 19 MB | 41 MB |
| words | 116 MB | 101 MB | 116 MB |
| sha | 136 MB | 71 MB | 72 MB |
| json_bench | 205 MB | 232 MB | 209 MB |
| `hello` binary size | 298 KB | 436 KB | 2.4 MB |

Toolchains: Rust 1.100.1 (`--release`, single codegen unit), Go 1.27.5, Python 3.15.3, hyperfine 2.0.0. "Rust (checked)" enables `overflow-checks = true` to match Primer's always-on integer overflow checks.

## Notes on the results

- Arithmetic and indexing (`fib`, `sieve`): `sieve` is 8% slower than release Rust. `fib` is 36% slower than overflow-checked Rust, which keeps `n` and the first recursive result in registers with a smaller stack frame; unchecked Rust converts one of the recursive calls into a loop.
- Allocation (`trees`): Primer frees values deterministically via thread-local free lists with no GC, beating both Go's GC and Rust's default macOS `malloc` here (we have not investigated why Rust's `malloc` path is slower on this workload).
- `sha`: on macOS ARM64, the compiler lowers `primer.crypto`'s SHA-256 block compression to hardware `sha256h` instructions (`compiler/arm64.primer`), matching Rust's `sha2` and Go. On other targets it runs the pure-Primer fallback, which is several times slower. Roughly 65 ms of Primer's total time is spent generating the 64 MiB input buffer.
- `words`: 7% faster than Go and 26% faster than Rust (both Primer and Rust use SipHash-1-3).
- `json_bench`: 11% faster than Rust's `serde_json::Value` dynamic tree representation (which matches Primer's `json.Value`; typed `#[derive(Deserialize)]` in Rust is faster). Go and Python use their standard libraries.
- Python is included as a baseline reference.

## Optimization history

A caveat: several compiler and runtime optimizations were motivated by profiling these benchmarks, so these numbers benefit from that focus. All changes were general-purpose.

Pass 1 (M1, 8 GB) - faster string hashing, linear-scan small maps, inlined `Bytes.add`, avoiding intermediate copies in `for` over `text.split` and `value.items()`, fewer temporary strings in `primer.json`, `Bytes.zeros`, and `Map.add_to`:

| Benchmark | Primer before | Primer after | Rust |
|---|---|---|---|
| sieve | 160 ms | 72 ms | 59 ms |
| words | 515 ms | 250 ms | 240 ms |
| sha | 1,961 ms | 876 ms | 267 ms |
| json_bench | 1,026 ms | 292 ms | 227 ms |
| trees | 1,039 ms | 864 ms | 1,258 ms |

Pass 2 (M5 Pro, ARM64 backend and IR) - constant-folding range checks after inlining, better register reuse across non-overlapping live ranges (`x19`-`x28`), immediate encodings for bitmasks like `0xFFFF_FFFF`, lowering the callee-saved register threshold from 6 uses to 3, eliding `n - 1` overflow checks when guarded by `n >= 0`, and hardware SHA-256 intrinsics:

| Benchmark | Primer before | Primer after |
|---|---|---|
| fib | 28.4 ms | 27.2 ms |
| sieve | 41.2 ms | 39.4 ms |
| trees | 420.1 ms | 397.7 ms |
| words | 135.6 ms | 128.0 ms |
| sha | 496.6 ms | 84.2 ms |
| json_bench | 154.1 ms | 143.7 ms |

Pass 3 (M5 Pro, strings/maps/JSON/ARM64 ABI) - word-at-a-time string copy/compare/hash/length, single-pass integer formatting, specialized single-lookup string map entry ops, leaner allocator fast paths, single-pass JSON scanning, and keeping short-lived arguments in `x1`-`x8`:

| Benchmark | Primer before | Primer after |
|---|---|---|
| fib | 27.8 ms | 27.7 ms |
| sieve | 39.7 ms | 41.5 ms |
| trees | 414.5 ms | 353.6 ms |
| words | 132.7 ms | 100.2 ms |
| sha | 88.4 ms | 77.9 ms |
| json_bench | 146.8 ms | 107.7 ms |

(`sieve` varied within noise across runs, measuring 42.3 ms before and 41.2 ms after in a repeat run.)

## Caveats

- Only macOS ARM64 (Apple Silicon) was measured. The x86-64 backend does not yet have the ARM64 optimizations above, and Linux ARM64 uses software SHA-256 since hardware SHA-2 extensions are not guaranteed on all ARM64 chips.
- `words` generates its input in memory (no disk I/O), and `sha` includes buffer generation time.
- None of the benchmarks test networking or multi-core task scheduling.
- Shared CI runners fluctuate by 10-20% between runs, so these results were collected locally on an idle machine.
