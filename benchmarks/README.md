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

On an Apple M1 with 8 GB, macOS 15.7.3, on December 16, 2026: the median of 10 runs (50 for `hello`, and 3
to 5 for Python), after one that is not counted.

| Benchmark | Primer | Rust | Rust, checked | Go | Python |
|---|---|---|---|---|---|
| fib | 40.8 ms | 31.7 ms | 39.6 ms | 35.2 ms | 1,254.6 ms |
| sieve | 71.7 ms | 59.2 ms | 68.6 ms | 54.4 ms | 6,211.5 ms |
| trees | **864.2 ms** | 1,257.9 ms | 1,289.6 ms | 1,488.5 ms | 5,521.0 ms |
| words | 249.5 ms | 239.9 ms | 240.5 ms | 210.3 ms | 964.8 ms |
| sha | 876.2 ms | 267.2 ms | 265.4 ms | 93.6 ms | 4,487.8 ms |
| json_bench | 291.5 ms | 227.0 ms | 228.6 ms | 439.9 ms | 578.4 ms |
| hello | **1.4 ms** | 1.6 ms | 1.6 ms | 2.1 ms | 20.6 ms |

The most memory each used at once, and how large the programs are:

| | Primer | Rust | Go |
|---|---|---|---|
| fib, hello | 1 MB | 1 MB | 4 MB |
| sieve | 21 MB | 21 MB | 24 MB |
| trees | 35 MB | 20 MB | 50 MB |
| words | 116 MB | 107 MB | 114 MB |
| sha | 136 MB | 77 MB | 72 MB |
| json_bench | 205 MB | 224 MB | 206 MB |
| The program `hello` | 331 KB | 436 KB | 2.3 MB |

Rust 1.100.1 (`--release`, one codegen unit), Go 1.24.1, Python 3.13.2, hyperfine 2.0.0, and Primer as it
is in this repository. "Rust, checked" is the same Rust with `overflow-checks = true`, as Primer checks every
sum and product of Integers.

## What the numbers mean

- **Primer is close to Rust where a program does arithmetic and indexing** (`fib`, `sieve`): 20 to 30
  percent slower than Rust as it is built for a release, and 3 or 4 percent slower than Rust that checks
  for overflow too.
- **Taking and giving back memory is cheap.** Every value has one owner and is given back where the owner
  goes away, with no collector, from lists of free blocks that each thread keeps. `trees` is faster in
  Primer than in Rust, whose blocks come from macOS's `malloc`, and than in Go, which collects them; why
  Rust is slower here has not been looked into.
- **`sha` is slow.** Primer's SHA-256 is written in Primer, a word at a time. Go's uses the instructions
  of the processor for SHA-256, and Rust's `sha2` is a library tuned for it.
- **JSON.** Rust has no JSON of its own: this uses `serde_json`, into its `Value`, a tree of values like
  `json.Value`. Rust that reads JSON into records of its own (`#[derive(Deserialize)]`) is faster still.
  Go's `encoding/json` and Python's `json` are their standard libraries, Python's written in C.
- **Python** is here as a measure, not a rival: most of it is the interpreter going around a loop.

## Where Primer began

Many of the numbers above come from work on these same programs, and measuring a program on what it was
tuned for flatters it. The changes are general: the faster hash of a text, small maps that need no hash,
`Bytes.add` put in its caller, the copies `for` no longer makes of `text.split` and of `value.items()`, a
JSON writer and reader that make fewer texts, `Bytes.zeros` and `Map.add_to`. Before them, on the same
machine:

| Benchmark | Primer before | Primer now | Rust now |
|---|---|---|---|
| sieve | 160 ms | 72 ms | 59 ms |
| words | 515 ms | 250 ms | 240 ms |
| sha | 1,961 ms | 876 ms | 267 ms |
| json_bench | 1,026 ms | 292 ms | 227 ms |
| trees | 1,039 ms | 864 ms | 1,258 ms |

## What these do not say

- They are seven programs on one machine. Linux, x86-64, and processors other than the M1 are not measured
  here, and Primer has a backend of its own for x86-64.
- `words` makes its words in memory, and reads no file. `sha` counts the time it takes to make its 64 MiB.
- None of them reads from or writes to the network, and none uses tasks.
- A cloud machine of GitHub's varies by 10 to 20 percent from one run to the next: numbers worth
  comparing come from one machine, run after run, with nothing else running.
