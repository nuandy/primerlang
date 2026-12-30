# Roadmap

Planned work after v0.1, in rough priority order, with no fixed timeline. For a detailed list of current language gaps, see [Not built yet](reference.md#not-built-yet).

## Shipped in v0.1

- Self-hosted compiler with native ARM64 and x86-64 backends on Linux and macOS (Apple Silicon and Intel).
- Standard library written mostly in Primer: HTTP/HTTPS (keep-alive and streaming), TLS 1.3 (with strict TLS 1.2 client fallback), JSON, CSV, TOML, SemVer, dates, Unicode regexes, cryptography, streaming file/process I/O, UDP, crash-safe key-value store, Apple Silicon GPU/Neural Engine acceleration (`primer.accelerator`), and Undercoat (`primer.undercoat` / `primer.undercoat_gpu`).
- Tooling: `primer format`, `primer doc` (Markdown and HTML), incremental `primer test` with a virtual clock, package manager, `primer replay` (including `--step`), `--check-memory`, DWARF debug info (`primer build --debug`), LSP server (references, rename, signature help), and a VS Code extension.

## Next

- Undercoat on Apple Silicon: deterministic GPU execution mode, record/replay support for accelerator runs, quantized inference, and stronger compile-time shape checking.
- Agent tooling (MCP): a library for building Model Context Protocol tools where each tool's Primer effects are visible in `primer check --effects`, plus JSON field-name mapping (such as `camelCase`).
- Windows support.
- Editor quick-fixes: expose `primer fix` diagnostics as LSP code actions.
- HTTP client improvements: cookie jar and response decompression.
- Package manager: public package registry and SemVer version ranges.
- Dates: IANA time zone support by name.
- Debugging: variable inspection in `primer build --debug` and richer state inspection in `primer replay --step`.

## Later

- Pure-Primer SQLite file format reader/writer so database I/O goes through Primer's effect checker.
- Pure-Primer PDF generation.
- 256-bit integers (`Int256`, `UInt256`).

## Non-goals

Inheritance, exceptions, null, global variables, implicit conversions, macros, and arbitrary operator overloading. See [docs/design.md](design.md).
