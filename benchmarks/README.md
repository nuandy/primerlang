# Benchmarks

Seven small programs, each written the same way in Primer, Rust, Go and Python: the same algorithm, the
same input, and the same output, which `run.sh` checks before it times anything.

```
sh benchmarks/run.sh              # builds them, checks them, and times every one
sh benchmarks/run.sh fib words    # only these
```

It needs [hyperfine](https://github.com/sharkdp/hyperfine), `cargo`, `go` and `python3`. What it builds,
the times of each run as hyperfine writes them, and `results.md` go in `benchmarks/out`.

## The programs

| Program | What it does | What it shows |
|---|---|---|
| `fib` | `fib(35)`, by a function that calls itself twice | What a call costs, and an `Integer` that is checked for overflow |
| `sieve` | The primes below 20,000,000, by the sieve of Eratosthenes, a byte for each number | Reading and writing `Bytes` in a loop |
| `trees` | Binary trees made, walked and given back, as in the Benchmarks Game, but without its stretch tree | What a block of memory costs to take and to give back |
| `words` | 2,000,000 words joined into a text, split again, and counted in a map | Text, `split`, and a map with `Text` keys |
| `sha` | The SHA-256 hash of 64 MiB, with the time it takes to make the bytes | `primer.crypto`, which is written in Primer |
| `json_bench` | 200,000 objects written as JSON, read back, and their `id`s added up | `primer.json`, which is written in Primer |
| `hello` | One line printed | How long a program takes to start and end |

## The results

On an Apple M5 Pro with 24 GB, macOS 27.3, on December 22, 2026: the median of 10 runs (50 for `hello`,
and 3 to 5 for Python), after one that is not counted.

| Benchmark | Primer | Rust | Rust, checked | Go | Python |
|---|---|---|---|---|---|
| fib | 27.2 ms | 13.8 ms | 21.4 ms | 20.4 ms | 458.9 ms |
| sieve | 39.4 ms | 37.4 ms | 37.1 ms | 34.4 ms | 3,188.7 ms |
| trees | **397.7 ms** | 606.7 ms | 624.0 ms | 504.9 ms | 2,619.8 ms |
| words | 128.0 ms | 126.7 ms | 126.9 ms | 103.7 ms | 534.9 ms |
| sha | 84.2 ms | 132.9 ms | 133.1 ms | 53.7 ms | 2,522.9 ms |
| json_bench | 143.7 ms | 114.2 ms | 113.4 ms | 223.9 ms | 239.7 ms |
| hello | **0.9 ms** | 1.0 ms | 1.0 ms | 1.3 ms | 10.6 ms |

The most memory each used at once, and how large the programs are:

| | Primer | Rust | Go |
|---|---|---|---|
| fib, hello | 2 MB | 2 MB | 4 MB |
| sieve | 22 MB | 22 MB | 25 MB |
| trees | 35 MB | 19 MB | 41 MB |
| words | 116 MB | 101 MB | 116 MB |
| sha | 136 MB | 71 MB | 72 MB |
| json_bench | 205 MB | 232 MB | 209 MB |
| The program `hello` | 298 KB | 436 KB | 2.4 MB |

Rust 1.100.1 (`--release`, one codegen unit), Go 1.27.5, Python 3.15.3, hyperfine 2.0.0, and Primer as it
is in this repository. "Rust, checked" is the same Rust with `overflow-checks = true`, as Primer checks every
sum and product of Integers.

## What the numbers mean

- **Primer is close to Rust where a program does arithmetic and indexing** (`fib`, `sieve`): `sieve` is 5
  percent slower than Rust as it is built for a release. `fib` is 27 percent slower than Rust that checks
  for overflow too, which keeps `n` and the first result in registers through the calls and makes its
  frame in fewer instructions; Rust without the checks turns one of the two calls into a loop.
- **Taking and giving back memory is cheap.** Every value has one owner and is given back where the owner
  goes away, with no collector, from lists of free blocks that each thread keeps. `trees` is faster in
  Primer than in Rust, whose blocks come from macOS's `malloc`, and than in Go, which collects them; why
  Rust is slower here has not been looked into.
- **`sha` uses the processor's instructions for SHA-256** on a Mac with Apple's processors, as Go's and
  Rust's `sha2` do: `primer.crypto`'s compression of the blocks is written in Primer, and a program built
  for macOS on ARM64 calls `sha256h` and the others in its place (`compiler/arm64.primer`). Elsewhere it is
  the function written in Primer, several times slower. About 65 ms of Primer's time is making the 64 MiB.
- **`words`** is as fast in Primer as in Rust, and Go is faster than both.
- **JSON.** Rust has no JSON of its own: this uses `serde_json`, into its `Value`, a tree of values like
  `json.Value`. Rust that reads JSON into records of its own (`#[derive(Deserialize)]`) is faster still.
  Go's `encoding/json` and Python's `json` are their standard libraries, Python's written in C.
- **Python** is here as a measure, not a rival: most of it is the interpreter going around a loop.

## Where Primer began

Many of the numbers above come from work on these same programs, and measuring a program on what it was
tuned for flatters it. The changes are general: the faster hash of a text, small maps that need no hash,
`Bytes.add` put in its caller, the copies `for` no longer makes of `text.split` and of `value.items()`, a
JSON writer and reader that make fewer texts, `Bytes.zeros` and `Map.add_to`. Before them, on an Apple M1
with 8 GB:

| Benchmark | Primer before | Primer after | Rust |
|---|---|---|---|
| sieve | 160 ms | 72 ms | 59 ms |
| words | 515 ms | 250 ms | 240 ms |
| sha | 1,961 ms | 876 ms | 267 ms |
| json_bench | 1,026 ms | 292 ms | 227 ms |
| trees | 1,039 ms | 864 ms | 1,258 ms |

Then, on the M5 Pro, in the native backend for ARM64 and its intermediate form: a check of a number's range
worked out when the number is known, once a small function is put in its caller; registers given back to
short values when they run out, and x19 to x28 shared by values that do not live at the same time; a
number such as `0xFFFF_FFFF` written in an `and`, `orr` or `eor` itself; a value kept in a register through
calls when it is used three times, not six; no check of `n - 1` where a comparison has shown `n` is at least
0, as after `if n < 2 return n end`; and the instructions for SHA-256. Before them:

| Benchmark | Primer before | Primer after |
|---|---|---|
| fib | 28.4 ms | 27.2 ms |
| sieve | 41.2 ms | 39.4 ms |
| trees | 420.1 ms | 397.7 ms |
| words | 135.6 ms | 128.0 ms |
| sha | 496.6 ms | 84.2 ms |
| json_bench | 154.1 ms | 143.7 ms |

## What these do not say

- They are seven programs on one machine. Linux, x86-64, and processors other than Apple's are not measured
  here. Primer has a backend of its own for x86-64, which has none of the changes to ARM64's above, and a
  program for Linux on ARM64 hashes with the SHA-256 written in Primer, as a processor there may not have
  the instructions.
- `words` makes its words in memory, and reads no file. `sha` counts the time it takes to make its 64 MiB.
- None of them reads from or writes to the network, and none uses tasks.
- A cloud machine of GitHub's varies by 10 to 20 percent from one run to the next: numbers worth
  comparing come from one machine, run after run, with nothing else running.
