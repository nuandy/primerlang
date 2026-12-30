# Primer

Primer is a compiled, self-hosted systems language with single-owner memory management, built-in concurrency, and an effect system that tracks what each function can access.

Most behavior is written directly in the code instead of inferred implicitly: `move` transfers ownership, `change` marks a mutable borrow, `try` propagates an error, and `uses files` declares disk access. See [docs/design.md](docs/design.md) for the reasoning behind these choices.

If you want to learn the language, start with the [tutorial](docs/tutorial.md). Everything else is documented in the [reference](docs/reference.md).

## The language at a glance

```
module lines

import primer.console
import primer.files

// Count lines in a file. Only allowed to access files under `examples/`.
function count_lines(path: Text) returns Integer fails FileError
    uses files under "examples/"
    const text = try files.read(path)
    return text.lines().length()
end

// Format one report line, returning the error text if reading fails.
function report(path: Text) returns Text
    uses files under "examples/"
    const count = count_lines(path) else return "{path}: {error.message}"
    return "{path}: {count} lines"
end

function main()
    uses console
    uses files under "examples/"

    const paths = ["examples/tasks.primer", "examples/channels.primer", "README.md"]
    var reports: List<Text> = []
    together
        for path in paths
            start report(path)
        end
    end into reports
    for line in reports
        console.print(line)
    end
end
```

Running this in the repository root prints:

```
examples/tasks.primer: 90 lines
examples/channels.primer: 64 lines
README.md: Cannot read README.md: it is outside `files under "examples/"`, which is all this function may use
```

A few things happening in that snippet:

- Scoped effects are checked at compile time and enforced at runtime. `README.md` exists, but `count_lines` is restricted to `examples/`. Running `primer check --effects` prints a summary of every capability a program can use.
- Errors have to be handled. `count_lines` declares `fails FileError`, so callers must either propagate it with `try` or handle it with `else`.
- `together` spawns structured tasks that all finish before the block exits, collecting results in start order. Built binaries run tasks in parallel across CPU cores (`primer run` runs them in a fixed single-threaded order for determinism), and the type checker rejects data races at compile time.

## Installing

Prebuilt releases are available for Linux and macOS (ARM64 and x86-64):

```sh
curl -fsSL https://raw.githubusercontent.com/nuandy/primerlang/main/install.sh | sh
```

This installs into `~/.primer` (putting `primer` in `~/.primer/bin`) and updates your shell profile unless you set `PRIMER_NO_MODIFY_PATH=1`. You can override the install path with `PRIMER_HOME=FOLDER` or pin a release with `PRIMER_VERSION=0.1.3`. Open a new shell or run `. ~/.primer/env` to pick it up.

Primer compiles directly to native ELF and Mach-O binaries with no LLVM, libc, or external linker needed. You only need a C compiler (`cc`, `gcc`, or `clang`) if your program calls into C. Run `primer version` to check the installed version.

## Usage

`primer run` type-checks and executes a file. The bundled examples live in `~/.primer/current` (or in the repo root, using `./primer`):

```sh
cd ~/.primer/current
primer run examples/inventory.primer                                  # check and run `main`
primer check examples/inventory.primer                                # check without running
primer check --effects examples/scoped_effects.primer                 # print all effects the program can use
primer run --record /tmp/dice.trace examples/record_replay.primer     # record I/O, clock, random, and task order
primer replay /tmp/dice.trace                                         # replay the recorded run without external I/O
primer test examples/inventory.primer                                 # run changed `example` tests (--all for every test)
primer format examples/inventory.primer                               # format source files
primer fix examples/inventory.primer                                  # insert missing `fails`/`uses` annotations
primer build examples/calculator/calculator.primer -o /tmp/calculator # compile to a native executable
```

Browse `examples/` for sample programs covering ownership, generics, HTTP, TLS, crash-safe storage, and [Undercoat](examples/undercoat/README.md) (tensors, autograd, and neural networks).

`benchmarks/` compares seven programs across Primer, Rust, Go, and Python; see [benchmarks/README.md](benchmarks/README.md).

## Overview

- Memory safety without GC or lifetime syntax: every value has a single owner, passed by read-only borrow, `change` borrow, `move`, or explicit `.copy()`.
- Native codegen: the self-hosted compiler emits ARM64 and x86-64 machine code and writes ELF/Mach-O executables directly without LLVM or a system linker.
- Scoped effects and secrets: declarations like `uses files under "reports/"`, `uses network to "..."`, and `uses process running "..."` are statically verified and enforced at runtime. `secret record` types cannot be printed or copied and are zeroed on free.
- Structured concurrency and atomic file updates: tasks, channels, `select`, and `together` blocks are part of the language, and `atomically` stages file writes so they either all commit or none do.
- Deterministic record and replay: `primer run --record` logs inputs, time, randomness, and scheduling so `primer replay` reproduces a run offline.
- Standard library: HTTP, TLS 1.3 (with post-quantum X25519MLKEM768 and strict TLS 1.2 client fallback), JSON, CSV, TOML, date/time, regex, crypto, a crash-safe key-value store, and [Undercoat](docs/reference.md#tensors-and-neural-networks).
- Tooling: formatter, doc generator, LSP server, package manager, C FFI, incremental `example` tests with isolated virtual clock/fs/env, `--check-memory` instrumentation, and DWARF debug info (`primer build --debug`) for gdb and lldb.

## Status

Current version: **v0.1.5**. The compiler, native ARM64/x86-64 backends, standard library, and CLI tools work on Linux and macOS. Windows is not supported yet, and parts of the language and stdlib will continue to change before 1.0. See [not built yet](docs/reference.md#not-built-yet) and the [roadmap](docs/roadmap.md).

## Building from source

Because Primer is self-hosted, building from source bootstraps using the prebuilt compiler listed in `bootstrap/stage0.txt`. On first use, `./primer` downloads that release (via `curl` or `wget`), verifies its SHA-256 checksum, and compiles `compiler/` natively without needing a C compiler.

You can also run the bootstrap and test suite directly:

```sh
sh bootstrap/build.sh
sh tests/run.sh
```

See [Building Primer from source](docs/reference.md#building-primer-from-source) for details.

## Documentation

- [Tutorial](docs/tutorial.md)
- [Language reference](docs/reference.md) (including [not built yet](docs/reference.md#not-built-yet))
- [Standard library docs](docs/library/index.md)
- [Bare-metal kernels (`--kernel`, `--target user-arm64`, `--target user-x86_64`)](docs/kernel.md)
- [Hardware virtualization (`primer.hypervisor`)](docs/hypervisor.md)
- [Apple Silicon GPU and Neural Engine (`primer.accelerator`)](docs/accelerator.md)
- [Design notes](docs/design.md)
- [Roadmap](docs/roadmap.md)
- [Editor support and LSP](docs/reference.md#in-an-editor)
- [Security policy](SECURITY.md)

## License

Dual-licensed under MIT or Apache 2.0, at your choice. See [LICENSE-MIT](LICENSE-MIT) and [LICENSE-APACHE](LICENSE-APACHE). Unless stated otherwise, any contribution intentionally submitted for inclusion is dual-licensed as above, with no additional terms.

## Name

Named after the 2004 film *Primer* by Shane Carruth. Like the time machine in the movie, `primer replay` lets you step back and replay a recorded run exactly as it happened.
