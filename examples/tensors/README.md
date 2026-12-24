# Tensors, gradients and layers, written in Primer

A small version of what is at the heart of PyTorch: blocks of numbers with any number of dimensions, and
**automatic gradients**, which say how much each number that went into a calculation changes the result. That
is what a neural network learns by.

It is all Primer: no C, no Python, no other library. `digits_fast.primer` also uses the GPU of a Mac, whose programs
have to be in Metal's language: see [On the GPU](#on-the-gpu-of-a-mac).

    primer run examples/tensors/xor.primer            a small network learns "one or the other, but not both"
    primer build examples/tensors/digits.primer -o /tmp/digits && /tmp/digits
                                                      a larger one learns to read handwritten digits

The second fetches the 70,000 digits of the MNIST collection (11 MB, kept in `mnist/` in the folder it is run
in), learns from 60,000 of them, and is tested on the 10,000 others. On a Mac with 15 cores:

    A network of 101770 numbers learns from 60000 digits, and is tested on 10000 others.

    time 1: off by 0.2563, reads 96.46% of the others right, 0.3 s
    ...
    time 5: off by 0.0402, reads 97.90% of the others right, 0.3 s

Then it draws a few that it read, and a few that it read wrong. Fetching over HTTPS, checking what came with
SHA-256 and unpacking it are Primer too.

```primer
var tape = gradients.tape()
const x = tape.variable(tensors.single(3.0))
const y = try tape.add(try tape.multiply(x, by: x), with: x)    // x * x + x
const slopes = try tape.backward(y)
console.print("{tape.result(y)} {slopes.for_value(x)}")         // 12.0 7.0
```

| File | What is in it |
|---|---|
| `tensors.primer` | `Tensor`: making one, arithmetic number by number with sides repeated as NumPy does, sums, matrix products, transposing and reshaping |
| `gradients.primer` | `Tape`: the same steps, written down as they are made, and `backward`, which goes through them from the end to the start |
| `layers.primer` | `Network`: layers of weights, a step of learning shared out among the cores, and the network's answers |
| `learners.primer` | `Learner`: six ways to change weights by their gradients, from plain steps to Adam |
| `mnist.primer` | The handwritten digits: fetching them, and drawing them |
| `xor.primer`, `digits.primer` | The examples |
| `gpu.primer` | Tables on the GPU, and what is done with them there |
| `accelerated.primer`, `core_ml.primer`, `digits_fast.primer` | A `Network` on the GPU, the same as a file for the Neural Engine, and the example |
| `check_graph.primer`, `check/against_torch.py` | Random calculations, worked out here and by PyTorch, and every gradient compared |
| `check_layers.primer`, `check/layers_against_torch.py` | Random networks that learn, each in one of the six ways, here and in PyTorch, and every weight compared |
| `check_accelerated.primer` | Random networks that learn on the GPU and with `layers.primer`, and how far apart they end up |

## Ways to learn

A learner is made on its own, and given to the network for each step:

```primer
var learner = learners.adam()
const wrong = try network.learn(images, labels: labels, learner: change learner, rate: 0.001)
```

`/tmp/digits 5 adam` learns the digits with another one than momentum. After five times through them:

| Learner | What it does | Reads right |
|---|---|---|
| `steps()` | goes against the gradient | 97.64% |
| `momentum(0.9)` | and keeps most of the pace it had | 97.90% |
| `adagrad()` | smaller steps for a number, the more its gradients have come to | 96.56% |
| `rmsprop()` | the same, but forgets what is long ago | 97.20% |
| `adam()` | a pace, and steps by the size of the late gradients | 97.60% |
| `adamw(0.01)` | the same, and takes a little off every weight in each step | 97.68% |

The size of the steps was not searched for, so this does not say which is best. `learner.improve` changes the
variables of any tape, for a network that is not made of these layers.

What Primer brings to it:

- **One owner for everything.** The tape owns every result and a value is only the number of a step, so there is
  no graph of references and nothing to collect.
- **Shapes that do not go together cannot be passed over.** They are a `ShapeError`, and the checker refuses a
  program that does not deal with it.
- **The same result on every machine**, to the last bit, and on any number of cores: tasks cannot change what they
  share, and what they give back comes in the order they were started.
- **It says what it touches.** `digits.primer` may use the files under `mnist/` and one server, and nothing else.
- **No "not a number".** A calculation that goes wrong stops where it goes wrong.

## Checking it

    cd examples/tensors
    primer test layers.primer && primer test learners.primer
    primer build check_graph.primer -o /tmp/check_graph
    python check/against_torch.py /tmp/check_graph 20000      # a Python that has torch
    primer build check_layers.primer -o /tmp/check_layers
    python check/layers_against_torch.py /tmp/check_layers 1000 1

## How fast it is

On a Mac with an M5 Pro, going through the 60,000 digits once takes about 0.3 s, and 0.7 s on one core. PyTorch
takes 0.15 s with the same kind of network, 64-bit numbers and the same score at the end. It multiplies with the
matrix hardware of Apple's processors, which rounds once for a product and a sum together. Here each is rounded
by itself, with instructions that every processor has, so that every machine gives the same digits.

What makes up for some of that:

- Most of a digit is blank paper, and what a 0 would multiply is passed over. In Primer a number is never
  infinite, so that changes nothing.
- Weights and gradients are changed where they are. The tape is given them, and gives them back.
- Large products are shared out among tasks, and one task makes the digits ready ahead of the learning.

## On the GPU of a Mac

    primer build examples/tensors/digits_fast.primer -o /tmp/digits_fast && /tmp/digits_fast
    /tmp/digits_fast 5 adam 2048 2048                 a larger network: two layers of 2,048 in between

It takes a Mac with Apple's processors and macOS 26 or later. There is no C: Primer's own
[`primer.accelerator`](../../docs/accelerator.md) talks to the GPU and the Neural Engine. What the GPU itself runs,
about 90 lines at the start of `gpu.primer`, is in Metal's language, the only one it takes.

- **The GPU learns.** Its programs multiply with Apple's `matmul2d`, which the tensor cores in the GPU of an M5 work
  out. A program in Primer asks for the next steps while the GPU does the last ones.
- **The Neural Engine reads.** After each time through the digits it is given the network as a Core ML file, and
  reads the 10,000 unseen ones while the GPU goes on learning. It does not learn: Apple describes it for answers.

Seconds to go through the 60,000 digits once, 128 at a time, on an M5 Pro with 16 GPU cores:

| Layers in between | This | PyTorch on the GPU | PyTorch on the processor |
|---|---|---|---|
| 128 | 0.034 | 0.10 | 0.12 |
| 1,024 and 1,024 | 0.15 | 0.19 | 0.68 |
| 2,048 and 2,048 | 0.47 | 0.55 | 2.3 |
| 4,096 and 4,096 | 1.5 | 1.8 | 8.8 |

All are with 32-bit numbers, but for the products of the three larger networks on the GPU, here and in PyTorch,
which are of 16 bits (bfloat): that is what tensor cores are fastest at. PyTorch's times leave out the making ready
of the digits.

The GPU rounds in its own way, so the promise of the same result on every machine does not hold here.
`check_accelerated.primer` has it learn beside `layers.primer`: over 200 random networks with each of RMSProp and
Adam, half ended up less than 0.000001 apart, as PyTorch's do between 32 and 64 bits.

## What it does not do

There is one kind of layer, and one loss function, for choosing among answers. Only the networks of `layers.primer`
learn on the GPU, not any calculation on a `Tape`, and only on a Mac.
