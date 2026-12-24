# The GPU and the Neural Engine of a Mac (`primer.accelerator`)

`primer.accelerator` has the GPU of a Mac work on tables of numbers, and its Neural Engine answer questions with a
Core ML model. There is no C in it: Primer's runtime loads Apple's Metal and Core ML as the program runs, and calls
them itself. It takes a Mac with Apple's processors and macOS 26 or later. Elsewhere every function that can fail
says that there is no accelerator, and the program goes on.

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

`primer.undercoat_gpu` has neural networks learn with it: see [examples/undercoat](../examples/undercoat/README.md).

## Functions

Each uses the effect `accelerator`. All but `free` can fail with an `AcceleratorError`, which has a `message`.

| Function | What it does |
|---|---|
| `name()` | The name of the GPU, such as `Apple M5 Pro`. |
| `build(source)` | Builds programs for the GPU from their text, in Metal's language (version 4). They take the place of those built before. |
| `table(size)` | Makes a table of so many bytes, all 0, and gives its number. There can be 4,096 at a time. |
| `free(table)` | Gives its memory back. Its number is never that of another table. |
| `write(table, at:, data:)` | Puts `Bytes` into a table, from its byte `at` on. |
| `write_floats(table, at:, numbers:)` | Puts Floats there as numbers of 32 bits, 4 bytes each: the nearest there are. |
| `read(table, at:, length:)` | So many bytes of a table. |
| `read_floats(table, at:, count:)` | So many numbers of 32 bits, as Floats. It fails if one is infinite or not a number, which a Float never is. |
| `run(program, tables:, whole:, numbers:, count:)` | Runs a program of those built once for each number from 0 to below `count`. |
| `run_groups(program, tables:, whole:, numbers:, across:, down:, threads:)` | Runs it in groups of `threads`, so many `across` and so many `down`. |
| `finish()` | Waits until the GPU has done all it was asked. |
| `answer(model, input:, questions:, rows:, columns:, output:, choices:)` | Puts questions to a Core ML model on the Neural Engine. |

## How it goes

- **`run` does not wait.** It asks for the work and comes back, so that a program can ask for the next while the GPU
  does the last. What was asked for is done in that order. `read` and `write` wait until all of it is done, and so
  does `finish`. If the GPU stops because of a mistake, the next one of them, or a later `run`, says so.
- **What a program is given:** the tables are its buffers from 0 on. After them comes a buffer with the whole
  numbers, 32 bits each, if there are any, and one with the other numbers, 32 bits each, if there are any. There can
  be 16 tables, and 64 numbers of each kind.
- **Tasks** can all use it at the same time.
- **`answer`** is given the bytes of a model file (`.mlmodel`) and questions that are tables of `rows` by `columns`
  numbers of 32 bits, one table after the other, as `read` gives them. It gives the `choices` numbers for each row
  back. Core ML has the Neural Engine work out what that can, and the processor the rest. It waits for the answers:
  started as a task, it leaves the program and the GPU free for something else.

## What it does not promise

- **Primer does not check a program for the GPU.** It checks the numbers of tables and every place that Primer code
  reads or writes. But a Metal program that goes past the end of a table can read or spoil what it should not, and
  one that never ends keeps the GPU busy. That is why the effect is there to be seen in `primer check --effects`.
- **The results are not the same everywhere.** The GPU has numbers of 32 bits and rounds in its own way.
- A [recording](reference.md#record-and-replay) does not hold what the accelerator gave.
