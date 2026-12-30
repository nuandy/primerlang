# Undercoat

Undercoat is Primer's tensor and autograd library (`primer.undercoat` on CPU, `primer.undercoat_gpu` on Apple Silicon). It provides N-dimensional tensors, reverse-mode automatic differentiation, optimizers, and neural network layers, written in Primer with no Python or C dependencies. On macOS 26+ with Apple Silicon, `primer.undercoat_gpu` drives Metal 4 and Core ML directly through `primer.accelerator` (see [GPU and Neural Engine](#gpu-and-neural-engine)).

## Quick start

```sh
primer run examples/undercoat/xor.primer
primer build examples/undercoat/digits.primer -o /tmp/digits && /tmp/digits
primer build examples/undercoat/shakespeare.primer -o /tmp/shakespeare && /tmp/shakespeare learn 3000
```

`digits.primer` downloads MNIST (70,000 images, 11 MB, cached in `mnist/`), trains on 60,000 examples, and evaluates on 10,000. On a 15-core Mac:

```
A network of 101770 numbers learns from 60000 digits, and is tested on 10000 others.

time 1: off by 0.2563, reads 96.46% of the others right, 0.3 s
...
time 5: off by 0.0402, reads 97.90% of the others right, 0.3 s
```

It then renders a few correct and misclassified digits in the terminal. Downloading over HTTPS, verifying SHA-256, and gunzipping are all implemented in Primer.

Autograd example:

```primer
var tape = undercoat.tape()
const x = tape.variable(undercoat.single(3.0))
const y = try tape.add(try tape.multiply(x, by: x), with: x)    // x * x + x
const slopes = try tape.backward(y)
console.print("{tape.result(y)} {slopes.for_value(x)}")         // 12.0 7.0
```

## Modules and examples

| Module | Contents |
|---|---|
| [`primer.undercoat`](../../docs/library/undercoat.md) | `Tensor` (creation, elementwise ops with NumPy-style broadcasting, reductions, matmul, batched matmul, transpose, indexing, reshape), `Tape` (autograd + `backward`), `Learner` (6 optimizers), `Network` (MLP layers with multi-core training) |
| [`primer.undercoat_gpu`](../../docs/library/undercoat_gpu.md) | `Network`, `Table`, and `Weights` on Apple Silicon GPUs, plus Core ML export for the Neural Engine |

| File | Description |
|---|---|
| `xor.primer`, `digits.primer`, `shakespeare.primer` | CPU training examples |
| `digits_fast.primer`, `shakespeare_fast.primer` | GPU training examples |
| `language_model.primer`, `accelerated_model.primer` | Character-level transformer (`Model`) on CPU and GPU |
| `mnist.primer`, `plays.primer` | Dataset loaders, ASCII digit rendering, model save/load |
| `check_graph.primer`, `check/against_torch.py` | Differential gradient tests against PyTorch on random graphs |
| `check_layers.primer`, `check/layers_against_torch.py` | Differential tests for MLPs and all 6 optimizers against PyTorch |
| `check_language_model.primer`, `check/language_model_against_torch.py` | Differential tests for random transformers against PyTorch |
| `check_accelerated.primer`, `check_accelerated_model.primer` | CPU vs GPU numerical agreement checks for MLPs and transformers |

## Character-level language model

```sh
/tmp/shakespeare learn 3000            # train and save to shakespeare/model.bin
/tmp/shakespeare write "ROMEO:" 800    # sample 800 characters
```

This downloads Tiny Shakespeare (1.1 MB) and trains a small transformer (4 layers, 4 heads, `d_model = 128`, context length 64, 816,128 parameters) on the first 90% of the text, holding out the last 10% for validation. On a 15-core Mac:

```
step 250: off by 2.479, and by 2.031 on the others, after 36 s
...
step 3000: off by 1.259, and by 1.535 on the others, after 472 s
```

Sample output after `ROMEO:`:

```
You pray to my redamrhening: now it's my deed.

Groom:
Had not but been now the strength nor and there.

TRANIO:
Pray you, mark you, that thou keep me his slave?

KING RICHARD II:
Northumberland thou art a princely vant:
I must not be gone for the last, that embraced
Was much, to desire this betide the time
```

Each step processes a batch of 64 sequences split across 8 tasks. Partial gradients are reduced in deterministic task-start order, so CPU training produces bit-identical weights across machines and core counts. Model files store weights as exact IEEE-754 bit patterns (`x.to_bits()`).

Seconds per training step on an Apple M5 Pro:

| Backend / precision | Seconds / step |
|---|---|
| Undercoat CPU (float64) | 0.127 |
| PyTorch CPU (float64) | 0.072 |
| PyTorch CPU (float32) | 0.028 |
| PyTorch MPS GPU (float32) | 0.008 |

Undercoat on GPU also runs in 0.008 s/step (see [Language model on GPU](#language-model-on-gpu)).

## Optimizers

Optimizers are created independently and passed into each training step:

```primer
var learner = undercoat.adam()
const wrong = try network.learn(images, labels: labels, learner: change learner, rate: 0.001)
```

Pass the optimizer name to `digits` (for example `/tmp/digits 5 adam` or `/tmp/digits 5 steps`). After 5 epochs on MNIST (untuned default learning rates):

| Optimizer | Description | Test accuracy |
|---|---|---|
| `plain_steps()` | SGD | 97.64% |
| `momentum(0.9)` | SGD with momentum | 97.90% |
| `adagrad()` | AdaGrad | 96.56% |
| `rmsprop()` | RMSProp | 97.20% |
| `adam()` | Adam | 97.60% |
| `adamw(0.01)` | AdamW with weight decay | 97.68% |

For custom architectures built directly on a `Tape`, call `learner.improve` to update variables.

## Why Primer fits this

- Single-owner tape: the `Tape` owns all intermediate tensors and values are integer handles, so there is no reference-counted autograd graph or GC overhead.
- Checked shape errors: mismatched dimensions fail with `ShapeError`, which the compiler requires you to handle.
- Bit-exact CPU determinism: parallel tasks cannot mutate shared state and reductions happen in start order, producing identical results across core counts and machines.
- Scoped effects: `digits.primer` is restricted to `mnist/` on disk and a single download host.
- No silent NaNs: invalid floating-point operations trap immediately at the op that caused them.

## Verification

```sh
primer test library/undercoat.primer && cd examples/undercoat
primer build check_graph.primer -o /tmp/check_graph
python check/against_torch.py /tmp/check_graph 20000
primer build check_layers.primer -o /tmp/check_layers
python check/layers_against_torch.py /tmp/check_layers 1000 1
primer build check_language_model.primer -o /tmp/check_language_model
python check/language_model_against_torch.py /tmp/check_language_model 40
```

## CPU performance notes

On an M5 Pro, one MNIST epoch (60,000 examples) takes ~0.3 s across cores (~0.7 s single-threaded), compared to ~0.15 s for PyTorch in float64 at the same accuracy. PyTorch uses Apple's AMX matrix hardware with fused multiply-add; Undercoat's CPU backend uses standard instructions with separate multiply/add rounding to preserve bit-identical results across platforms.

A few optimizations narrow the gap:

- Skipping zero inputs during matmul (most MNIST pixels are 0, and Primer floats cannot be `Inf`/`NaN`).
- In-place weight and gradient updates by moving tensors into and back out of the tape.
- Parallelizing large matmuls across tasks and prefetching the next batch in a background task.

## GPU and Neural Engine

```sh
primer build examples/undercoat/digits_fast.primer -o /tmp/digits_fast && /tmp/digits_fast
/tmp/digits_fast 5 adam 2048 2048                 # two 2,048-unit hidden layers
```

Requires Apple Silicon and macOS 26 or later. Primer's [`primer.accelerator`](../../docs/accelerator.md) calls Metal and Core ML directly with no C wrapper; the GPU kernels live in Metal Shading Language at the top of `library/undercoat_gpu.primer`.

- GPU training uses Apple's `matmul2d` (tensor cores on M5) with asynchronous command submission so Primer can queue the next step while the GPU executes the previous one.
- Validation in `digits_fast` exports the weights to a Core ML model after each epoch and evaluates the 10,000 test images on the Neural Engine in parallel with GPU training.

Seconds per MNIST epoch (60,000 examples, batch size 128) on an M5 Pro (16-core GPU):

| Hidden layers | Undercoat GPU | PyTorch MPS | PyTorch CPU |
|---|---|---|---|
| 128 | 0.034 | 0.10 | 0.12 |
| 1,024 x 1,024 | 0.15 | 0.19 | 0.68 |
| 2,048 x 2,048 | 0.47 | 0.55 | 2.3 |
| 4,096 x 4,096 | 1.5 | 1.8 | 8.8 |

All runs use float32 except matmuls in the three larger GPU models, which use bfloat16 on both Undercoat and PyTorch. PyTorch timings exclude data preparation.

GPU math does not guarantee cross-machine bit identity. `check_accelerated.primer` compares GPU vs CPU training across 200 random networks with RMSProp and Adam; median final weight difference is `< 1e-6`, matching PyTorch's float32-vs-float64 spread.

### Language model on GPU

```sh
primer build examples/undercoat/shakespeare_fast.primer -o /tmp/shakespeare_fast
/tmp/shakespeare_fast learn 3500                  # 6 layers, d_model=256, ctx=128 (4,798,976 params)
/tmp/shakespeare_fast learn 3000 small            # same 816k-param model as CPU
/tmp/shakespeare_fast write "ROMEO:" 800
```

The 816k model finishes 3,000 steps in 24 s (vs 472 s on CPU) with matching loss to 3 decimal places. The 4.8M model (6 layers, width 256, context 128, 20% dropout):

```
step 250: off by 2.486, and by 2.040 on the others, after 10 s
...
step 3500: off by 1.172, and by 1.473 on the others, after 138 s
```

Sample output after `ROMEO:`:

```
I have made a gall; and by my head,
I'll light to give thee that all thy brother.

ROMEO:
I talk no more of that, my son, lord, I will not;
Give me my army approach presence.

ROMEO:
I say, sir, I fear, here is it wounded the youth:
That thou hast lived; come to be your charity.
```

Seconds per step (batch size 64) on an M5 Pro (16-core GPU):

| Context, width, layers | Parameters | Undercoat (f32) | PyTorch (f32) | Undercoat (bf16 matmul) | PyTorch (bf16 matmul) |
|---|---|---|---|---|---|
| 64, 128, 4 | 816,128 | 0.0078 | 0.0079 | 0.0068 | 0.0072 |
| 128, 256, 6 | 4,798,976 | 0.061 | 0.066 | 0.038 | 0.043 |
| 256, 384, 6 | 10,786,560 | 0.264 | 0.278 | 0.152 | 0.161 |

In bf16 mode, weights remain float32 and only layer matmuls run in bfloat16. Final validation loss matches float32 (1.473 vs 1.479 after 219 s in f32).

`check_accelerated_model.primer` compares CPU vs GPU SGD across 100 random transformers: median weight difference is `< 3e-7`, max `< 2e-4`, and all 100 generate identical text.

## Current limitations

- Single built-in loss function (cross-entropy).
- GPU acceleration is macOS / Apple Silicon only, and currently covers `Network` and the transformer model rather than arbitrary `Tape` graphs.
- Model files save weights only (not optimizer state), so training cannot resume from mid-run optimizer momentum.
