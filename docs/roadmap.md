# Roadmap

What comes after v0.1, roughly in order. Nothing here is promised for a date. What is missing today,
in detail, is in the reference's [Not built yet](reference.md#not-built-yet).

## In v0.1

The language as the [reference](reference.md) describes it; self-hosted native ARM64 and x86-64
backends; a standard library written mostly in
Primer, with HTTP/HTTPS (including keep-alive and streaming), TLS 1.3, JSON, CSV, TOML, SemVer,
dates, Unicode patterns, cryptography, streaming file/process I/O, UDP, and a crash-safe store; and
the tools: `primer format`, `primer doc` (Markdown and HTML), `primer test` (with a virtual clock),
packages, `primer replay` (including `--step`), a memory checker (`--check-memory`), the lines and
calls of a program for gdb and lldb (`primer build --debug`), a language server (with references,
rename and signature help) and an extension for VS Code. On Linux (x86-64 and ARM64) and macOS (Apple silicon
and Intel).

## Next

- **Tools for AI agents.** A library for writing tools that agents call over the Model Context
  Protocol, where each tool's effects are part of what it declares, so the permissions report says
  what an agent can make it do. JSON with field names of another style (`inputSchema`) comes first.
- **More platforms:** Windows.
- **The editor:** offering the fixes of `primer fix` as code actions in the editor, one at a time.
- **HTTP:** a client that keeps cookies, and compressed bodies.
- **Packages:** a public registry to publish to, and version ranges.
- **Dates:** time zones by name (IANA tzdata).
- **Debugging:** the values of variables in a debugger (`primer build --debug`), and richer
  inspection in `primer replay --step`.

## Later

- A database written in Primer that reads and writes SQLite's file format, so that what it touches
  is checked like any other code.
- Making PDFs, written in Primer.
- Whole numbers of 256 bits (`Int256`, `UInt256`).

## Not planned

Inheritance, exceptions, null, global variables, implicit conversions, macros and arbitrary operator
overloading. [Why Primer is the way it is](design.md) says why.
