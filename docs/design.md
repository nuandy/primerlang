# Why Primer is the way it is

Primer is built around one idea: a reader should be able to tell what code does, and what it is
allowed to do, from what is written, without running it and without guessing. That matters for people
reading each other's code, and more and more for people reviewing code that an AI agent wrote. Each
choice below follows from it. The [reference](reference.md) has the rules themselves.

## Words that say what happens

Primer is explicit on purpose: it writes down what other languages leave to the reader, and uses
words where they use symbols:

| Written | What it tells the reader |
|---|---|
| `move items` | `items` is gone from here; the callee owns it now |
| `change total` | the call can modify `total` |
| `try save(order)` | a failure goes up to the caller |
| `uses files` | the function touches the disk |
| `and`, `or`, `not`, `end` | the same as `&&`, `||`, `!` and `}`, but read aloud the way they are meant |

Explicit is better than implicit. The cost is a few more characters, and code is
read far more often than it is written.

## Effects in the signature

A function that touches the outside world says so: `uses console, files`. A function without a `uses`
line computes only from its arguments, and the checker holds every function to what it declares, and
every caller to what its callees declare. The signature is a promise the compiler keeps.

An effect can be narrowed: `uses files under "reports/"`, `uses network to "api.example.com"`,
`uses process running "git"`. The checker compares these between caller and callee, and the running
program enforces them too, because a path or a host is often only known at run time. `primer check --effects`
lists what a whole program can touch, so a reviewer can start from the permissions and not from ten
thousand lines. Sensitive data can be marked `secret record`, which cannot be printed or copied and is
wiped from memory when freed.

Effects also make other features possible: `primer replay` can run a recorded program again exactly,
because every way a program can learn something from outside goes through a declared effect, and
`atomically` can hold back what a block writes, because it knows which calls write.

## Failures that cannot be ignored

There are no exceptions. A function that can fail says `fails ParseError`, and every call to it is
marked: `try` passes the failure on, `else` handles it on the spot. A failure is an ordinary record,
so it carries whatever the caller needs, and nothing can fail without the reader seeing where.

There is no catch-all that hides what can fail, but there is one for convenience: a function that says
`fails Failure` can pass on any failure with `try`, keeping its message. It suits a first version and
the top of a program, and a function can be given a precise failure type later, with the checker
pointing at every place that then needs converting.

Mistakes in the program itself, such as an index past the end, dividing by zero or an `Integer`
that overflows, stop the program with a message, line number and stack trace, as Rust's panics do
(a `together` block with a `stopped` clause can also isolate a task's stop). Where a missing
value is a normal case, the library gives a `T?` instead: `items.at(i) else fallback`.

## No null

`nothing` exists only in a type that says so: `Text?`. It has to be dealt with before the value is
used, with `else` or `if const`. A `Text` is always a text.

## Ownership, without a garbage collector or lifetimes

Every list, map, record and text has one owner, and is freed when its owner goes away, so a Primer
program has no garbage collector and no pauses. Giving a value away is written `move`, copying it
`.copy()`, and lending it for a change `change`. The rules are simpler than Rust's: there are no
lifetimes to write, because a borrowed value can never be kept. Some programs are a little longer for
it, and every one of them is easier to follow.

## Tasks that cannot outlive their caller

Concurrency is part of the language, as in Go, and not a library with a runtime to choose. Tasks are
started inside a `together` block, which waits for all of them before it ends, so no task outlives the
function that started it and every effect a task uses appears in that function's `uses` line. Tasks
share nothing they can change: the checker refuses two tasks that could change the same value, so a
data race is found before the program runs. They talk through channels, and `select` waits on several.

## Exact numbers by default

`0.1 + 0.2 == 0.3` is true for a `Decimal`, which holds 34 digits exactly and is what a number with a
point is unless said otherwise. Money, measurements and percentages need it far more often than they
need the speed of a `Float`, which is there when it is wanted, and never mixed with the others by
accident: `Integer`, `Decimal` and `Float` never convert implicitly.

## One way to lay code out

`primer format` has no style options (only `--check` and an optional `--width`). Every Primer program
looks the same, so a reader never has to adjust, and a review is about what changed and not about
where the spaces went.

## A small core, and a library in Primer

The core is small: records, variants, tuples, functions and closures, generics, interfaces, tasks and
channels. Most of the standard library is written in Primer on top of it, from JSON and HTTP
to TLS 1.3, so its source reads like any other program, and the compiler checks its effects like any
other program's. The compiler is written in Primer too, and compiles itself.

On Linux and macOS (ARM64 and x86-64), Primer compiles directly to native ELF and Mach-O executables
with its own backends — no LLVM, no C compiler and no libc required for pure Primer programs. A
program that calls C libraries (`foreign "c"`) is linked with them by the system's C compiler.

## What Primer leaves out

- **Inheritance.** Interfaces say what a type can do; a type lists the ones it implements.
- **Exceptions.** Failures are values, written in the signature.
- **Null.** `T?` says where a value may be missing.
- **Global variables.** A module has functions and types; state is passed to whoever needs it.
- **Implicit conversions.** Numbers of different types never mix without a call that says so.
- **Macros and arbitrary operator overloading.** Only `Equatable` (`==`) and `Comparable` (`<`, `>`)
  can be customised; otherwise, what an expression does is what it says.
