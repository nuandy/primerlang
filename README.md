# Primer

**A compiled language with Rust's safety and Go's built-in concurrency, where you can see what every function is allowed to do.**

Primer is explicit on purpose: what other languages leave for the reader to work out is written down,
in plain words. `move` says a value is gone from here, `change` that a call can modify it, `try` that a
failure goes up to the caller, and `uses files` that a function touches the disk. So people and AI
agents alike can see what code does without guessing. [Why Primer is the way it is](docs/design.md)
goes through each choice that follows from that.

New to Primer? Start with the [tutorial](docs/tutorial.md). To look something up, the
[reference](docs/reference.md) has every rule, built-in function and standard module.

## The language at a glance

```
module lines

import primer.console
import primer.files

// How many lines a file has. It may read files in `examples/`, and nothing else.
function count_lines(path: Text) returns Integer fails FileError
    uses files under "examples/"
    const text = try files.read(path)  // `try`: a failure goes up to the caller
    return text.lines().length()
end

// One line of the report. A file that cannot be read is reported, not hidden.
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
    together  // a task for each file, all at once
        for path in paths
            start report(path)  // `paths` is lent: nothing can change it meanwhile
        end
    end into reports  // waits for every task; results in order
    for line in reports
        console.print(line)
    end
end
```

Run in a folder that has `examples/`, it prints:

```
examples/tasks.primer: 90 lines
examples/channels.primer: 64 lines
README.md: Cannot read README.md: it is outside `files under "examples/"`, which is all this function may use
```

- **What a function may touch is on its first lines,** and holds when the program runs: `README.md`
  exists, but `count_lines` may only read in `examples/`. `primer check --effects` lists what the whole
  program can touch.
- **A failure cannot be ignored.** `count_lines` says it `fails FileError`; each call either passes the
  failure on with `try` or handles it with `else`.
- **Tasks run at the same time**, on every core in a built program (`primer run` runs them one at a time,
  in a fixed order, so a run goes the same way every time). The block's `end` waits for all of them, and
  the checker makes sure no two tasks can change the same value.

## Installing

On Linux and macOS, on x86-64 and on ARM64, as with Go and Rust, a release has the compiler built:

```sh
curl -fsSL https://raw.githubusercontent.com/nuandy/primerlang/main/install.sh | sh
```

It goes in `~/.primer`, with the command at `~/.primer/bin/primer`, and adds `~/.primer/bin` to your
`PATH` in your shell's startup files (`PRIMER_NO_MODIFY_PATH=1` leaves them alone). `PRIMER_HOME=FOLDER` puts it somewhere else, and
`PRIMER_VERSION=0.1.3` takes a given version and not the newest: set either for the `sh`. Open a new terminal,
or run `. ~/.primer/env`, to use it. Primer makes native executables itself and needs nothing else; a
program that calls C needs a C compiler (`cc`, `gcc` or `clang`) too. `primer version` says which
version is installed.

## Running

`primer run` checks a program and runs it. The examples come with Primer in `~/.primer/current` (or in
a checkout of the source, where the command is `./primer`):

```sh
cd ~/.primer/current
primer run examples/inventory.primer                          # check the program, then run `main`
primer check examples/inventory.primer                        # check without running
primer check --effects examples/scoped_effects.primer         # list what the program can touch
primer run --record /tmp/dice.trace examples/record_replay.primer  # record a run (clock, random, I/O)
primer replay /tmp/dice.trace                                 # replay that run identically
primer test examples/inventory.primer                         # run the `example`s in the file whose code changed (--all: every one)
primer format examples/inventory.primer                       # format in Primer's one layout
primer fix examples/inventory.primer                          # add the `fails` and `uses` lines the checker asks for
primer build examples/calculator/calculator.primer -o /tmp/calculator  # compile to a native executable
```

`examples/` has a program for most of the language and the standard library, from ownership and
generics to a web server, TLS, a store that survives a crash and
[neural networks that learn to read handwritten digits and to write like Shakespeare](examples/undercoat/README.md).

`benchmarks/` has seven programs written the same way in Primer, Rust, Go and Python, with how long
each takes: see [the benchmarks](benchmarks/README.md).

## What comes with it

- **Native speed without LLVM or a garbage collector:** every value has one owner (lent to calls,
  mutated with `change`, transferred with `move`, or copied explicitly with `.copy()`), so the compiler
  frees values without a GC or lifetime annotations. On Linux and macOS (ARM64 and x86-64), the
  self-hosted compiler emits ELF and Mach-O executables directly with no LLVM, libc or linker required.
- **Effects and secrets you can audit:** `uses files under "reports/"`, `uses network to "..."`, and
  `uses process running "..."` declare what a function may touch — checked statically and enforced at
  runtime, and summarised for the whole program by `primer check --effects`. `secret record` values
  cannot be printed or copied and are wiped from memory when freed.
- **Concurrency built into the language:** tasks, channels and `select`, with no async runtime to pick.
  A `together` block waits for every task it started, so no task outlives the function that began it,
  and the checker refuses two tasks that could change the same value, so a data race is found before
  the program runs. `atomically` makes changes to files happen together or not at all.
- **Deterministic record and replay:** `primer run --record` captures a program's inputs, clock, random
  values and task order so `primer replay` reproduces a run (including rare failures) exactly, without
  touching disk or network.
- **A standard library** written mostly in Primer: HTTP and TLS 1.3 with a post-quantum key exchange,
  JSON, CSV, TOML, dates and times, regular expressions, cryptography, a crash-safe key-value store, and
  [Undercoat](docs/reference.md#tensors-and-neural-networks): tensors, gradients and neural networks.
- **Tools:** a formatter, a docs generator, a language server for editors, packages, calling C,
  built-in `example` tests with a virtual clock and a folder and environment of their own, which only
  run again when their code changes, a memory checker (`--check-memory`), and the lines and
  calls of a program for gdb and lldb (`primer build --debug`).

## Status

Primer is at **v0.1.4**: the self-hosted compiler, native ARM64 and x86-64 backends, standard library and
tooling work on Linux and macOS. Windows is not supported yet, and parts of the language and standard
library may still evolve before 1.0. See [not built yet](docs/reference.md#not-built-yet) and the
[roadmap](docs/roadmap.md).

## Building from source

Primer is written in Primer, so building it needs a Primer that is already built, as with Go and
Rust. In a checkout of the source, with curl or wget, `./primer` does this the first time it is used:
it downloads the release that `bootstrap/stage0.txt` names, once, checks it against the SHA-256 written
there, and has it build the compiler from `compiler/`, natively, with no C compiler. `sh bootstrap/build.sh` does the same on its own, and `sh tests/run.sh`
runs the tests. See [Building Primer from source](docs/reference.md#building-primer-from-source) in
the reference.

## Documentation

- [Tutorial](docs/tutorial.md): the language, step by step
- [Reference](docs/reference.md): every rule, built-in function, standard module and tool, and what is
  [not built yet](docs/reference.md#not-built-yet)
- [The pages of the standard modules](docs/library/index.md)
- [Bare-metal kernels for ARM64 and x86-64 (`--kernel`, `--target user-arm64`, `--target user-x86_64`)](docs/kernel.md)
- [Hardware virtualization (`primer.hypervisor`)](docs/hypervisor.md)
- [The GPU and the Neural Engine of a Mac (`primer.accelerator`)](docs/accelerator.md)
- [Why Primer is the way it is](docs/design.md)
- [Roadmap](docs/roadmap.md)
- [Editors](docs/reference.md#in-an-editor): the language server, and an extension for VS Code
- [Security](SECURITY.md): how to report a vulnerability

## License

Primer is free to use, change and share under the MIT License or the Apache License 2.0, whichever you
prefer, as Rust is: see [LICENSE-MIT](LICENSE-MIT) and [LICENSE-APACHE](LICENSE-APACHE). Unless you say
otherwise, what you send to be included in Primer is offered under both, as the Apache License defines
a contribution, with no other terms.

## The name

Primer is named after *Primer*, Shane Carruth's 2004 film about engineers who build a time machine in
a garage. The film was made for about $7,000, won the Grand Jury Prize at Sundance, and is known for
precise, technical dialogue that rewards careful attention, much as Primer code is meant to be
understood from what is written on the page. And like the machine in the film, Primer can go back:
`primer replay` runs a recorded program again exactly as it happened.
