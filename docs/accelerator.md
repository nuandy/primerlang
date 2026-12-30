# Apple Silicon GPU and Neural Engine (`primer.accelerator`)

`primer.accelerator` runs Metal compute shaders on the Apple Silicon GPU and executes Core ML models on the Neural Engine. There is no C wrapper: the Primer runtime dynamically loads Apple's Metal and Core ML frameworks at runtime and invokes them directly.

Requires an Apple Silicon Mac running macOS 26 or later. On unsupported platforms, fallible calls return an `AcceleratorError` cleanly.

```primer
module main

import primer.accelerator
import primer.console

function main() fails AcceleratorError
    uses accelerator, console
    try accelerator.build('
        kernel void scale(device float *t [[buffer(0)]], constant float &by [[buffer(1)]], uint i [[thread_position_in_grid]]) {
            t[i] = t[i] * by;
        }')
    const table = try accelerator.table(4 * 4)
    try accelerator.write_floats(table, at: 0, numbers: [1.0, 2.0, 3.0, 4.0])
    try accelerator.run("scale", tables: [table], whole: [], numbers: [2.5], count: 4)
    console.print("{try accelerator.read_floats(table, at: 0, count: 4)}")  // [2.5, 5.0, 7.5, 10.0]
    accelerator.free(table)
end
```

See [examples/undercoat](../examples/undercoat/README.md) for neural network training built on top of `primer.accelerator` via `primer.undercoat_gpu`.

## API

All functions require `uses accelerator`. All except `free` fail with `AcceleratorError(message: Text)`.

| Function | Description |
|---|---|
| `name()` | GPU device name (for example `Apple M5 Pro`). |
| `build(source)` | Compiles Metal 4 shader source, replacing previously built shaders. |
| `table(size)` | Allocates a zero-initialized GPU buffer of `size` bytes and returns its handle (up to 4,096 live buffers). |
| `free(table)` | Frees the buffer. Handles are never reused. |
| `write(table, at:, data:)` | Copies `Bytes` into `table` starting at byte offset `at`. |
| `write_floats(table, at:, numbers:)` | Writes `List<Float>` as 32-bit IEEE floats (4 bytes each). |
| `read(table, at:, length:)` | Reads `length` bytes from `table` starting at `at`. |
| `read_floats(table, at:, count:)` | Reads `count` 32-bit floats as `List<Float>`. Fails if any value is `Inf` or `NaN`. |
| `run(program, tables:, whole:, numbers:, count:)` | Dispatches a 1D compute kernel across `0..count-1`. |
| `run_groups(program, tables:, whole:, numbers:, across:, down:, threads:)` | Dispatches a 2D grid of `across x down` threadgroups of `threads` threads each. |
| `finish()` | Blocks until all queued GPU work finishes. |
| `answer(model, input:, questions:, rows:, columns:, output:, choices:)` | Runs inference on a compiled `.mlmodel` using Core ML (Neural Engine + CPU fallback). |

## Execution model

- Asynchronous dispatch: `run` and `run_groups` return immediately so Primer can queue work ahead of the GPU. Commands execute in submission order. `read`, `write`, and `finish` synchronize with the GPU and surface any GPU execution errors.
- Buffer binding layout: `tables` are bound to Metal buffer slots starting at 0, followed by a buffer of 32-bit integers (`whole`, if non-empty), followed by a buffer of 32-bit floats (`numbers`, if non-empty). Limits: up to 16 tables and up to 64 scalar arguments of each kind.
- Thread safety: multiple tasks can call `primer.accelerator` concurrently.
- Core ML inference: `answer` takes `.mlmodel` bytes and flat 32-bit float matrices (`rows x columns`, stacked per input) and returns `choices` outputs per row. It blocks the calling task, so run it inside `together` if you want it to overlap with GPU work.

## Caveats

- Metal shader code is not checked by the Primer compiler. Buffer handles and Primer-side offsets are bounds-checked, but an out-of-bounds write or infinite loop inside Metal shader source can corrupt GPU memory or hang the device. Use `primer check --effects` to audit `accelerator` usage.
- GPU arithmetic runs in 32-bit/16-bit floating point and does not guarantee bit-identical rounding across hardware.
- `primer run --record` and `primer replay` do not record accelerator calls.
