# Module `undercoat`

Undercoat: tensors, gradients, and neural networks that learn.

Tensors are blocks of Floats with any number of dimensions:

```
const table = try undercoat.tensor([1.0, 2.0, 3.0, 4.0, 5.0, 6.0], shape: [2, 3])
const product = try table.matrix_multiply(try table.transpose())
console.print("{product}")                                    // [[14.0, 32.0], [32.0, 77.0]]
```

Shapes that do not go together are a `ShapeError`, which the caller has to deal with: the checker does
not let it pass. Two shapes go together when, counted from the last, each pair of sides is equal or one
of the two is 1 or missing: that side is then repeated, as NumPy and PyTorch do it.

Gradients say how much each number that went into a calculation changes what came out:

```
var tape = undercoat.tape()
const x = tape.variable(undercoat.single(3.0))
const y = try tape.add(try tape.multiply(x, by: x), with: x)  // x * x + x
const slopes = try tape.backward(y)
console.print("{tape.result(y)} {slopes.for_value(x)}")       // 12.0 7.0
```

A tape writes down each step of a calculation as it is made, and owns every result. What the program
holds is a `Value`, the number of a step. As each step reads only steps before it, going through the tape
from the end to the start meets every step after all that used it: that walk, `backward`, is the whole of
it. A `Value` belongs to the tape that made it. Make a new tape for each round of a calculation.

Networks are layers of weights, and a learner changes those by their gradients:

```
var generator = rng.from_seed(1)
var network = undercoat.network([784, 128, 10], generator: change generator)
var learner = undercoat.adam()
const wrong = try network.learn(images, labels: labels, learner: change learner, rate: 0.001)  // one step
const scores = try network.scores(images)                     // a row for each image
```

A learner can keep each step from being too large, and the rate can change from step to step:

```
var learner = undercoat.adamw(0.01).clipped_at(1.0)           // gradients no longer than 1, together
const rate = undercoat.warm_then_cosine(step, of: 10000, warm: 100, most: 0.001, least: 0.0001)
```

A checkpoint is the weights, what the learner remembers about them, and how many steps were taken, as bytes
to write to a file; learning that goes on from one comes to the same numbers as learning that never stopped:

```
const saved = network.checkpoint(learner, steps: step).to_bytes()
const back = try undercoat.checkpoint_from(saved)             // only numbers are read: nothing in it runs
network = try back.network_of()
learner = back.learner.copy()
```

Nothing here touches the outside world, and the same program gives the same numbers on every machine.
`primer.undercoat_gpu` has networks learn on the GPU of a Mac.

Its functions use no effects.

Types: `Tensor`, `ShapeError`, `Tape`, `Value`, `Step`, `Operation`, `Gradients`, `Window`, `Learner`, `Way`, `Network`, `Checkpoint`, `CheckpointError`

Functions: `tensor`, `tensor_from`, `single`, `filled`, `zeros`, `random`, `size_of`, `shape_together`, `starts`, `tape`, `window_of`, `chances_of`, `plain_steps`, `momentum`, `adagrad`, `rmsprop`, `adam`, `adamw`, `learner_named`, `clip`, `warm_then_cosine`, `falling`, `network`, `answers`, `checkpoint_from`

## Types

### record `Tensor`

```
record Tensor implements Showable
    shape: List<Integer>  // its sides; none for a single number
    numbers: List<Float>  // the last side runs fastest
end
```

Numbers in a shape.

#### `at`

```
function at(self: Tensor, place: List<Integer>) returns Float?
```

The number at a place, which has a position for each side.

#### `is_close`

```
function is_close(self: Tensor, other: Tensor, within: Float) returns Boolean
```

Whether both have one shape, and no two numbers are further apart than `within`.

#### `add`

```
function add(self: Tensor, other: Tensor) returns Tensor fails ShapeError
```

The numbers of two tensors added up, place by place.

#### `subtract`

```
function subtract(self: Tensor, other: Tensor) returns Tensor fails ShapeError
```

The numbers of another taken from these.

#### `multiply`

```
function multiply(self: Tensor, other: Tensor) returns Tensor fails ShapeError
```

Number by number. `matrix_multiply` is the product of two tables.

#### `divide`

```
function divide(self: Tensor, other: Tensor) returns Tensor fails ShapeError
```

Dividing by a zero stops the program, as it does for any Float.

#### `where_above_zero`

```
function where_above_zero(self: Tensor, other: Tensor) returns Tensor fails ShapeError
```

These numbers where those of another of the same shape are above 0, and 0 elsewhere.

#### `each`

```
function each(self: Tensor, work: function(Float) returns Float) returns Tensor
```

Each number changed by a function of its own.

#### `scale`

```
function scale(self: Tensor, by: Float) returns Tensor
```

Every number times `by`.

#### `total`

```
function total(self: Tensor) returns Tensor
```

All the numbers added up, as a tensor of one number.

#### `total_along`

```
function total_along(self: Tensor, axis: Integer) returns Tensor fails ShapeError
```

Added up along one side, which becomes 1: a table of \[2, 3] along 1 gives \[2, 1].

#### `total_to`

```
function total_to(self: Tensor, shape: List<Integer>) returns Tensor fails ShapeError
```

Added up to a smaller shape that goes together with this one: each number goes where it would have been
repeated from. What repeats a side on the way forward, this undoes on the way back.

#### `add_on`

```
function add_on(change self: Tensor, other: Tensor) fails ShapeError
```

Adds the numbers of another to this one's, added up along the sides that this one does not have.

#### `add_scaled`

```
function add_scaled(change self: Tensor, other: Tensor, by: Float) fails ShapeError
```

Adds the numbers of another of the same shape, each times `by`.

#### `scale_on`

```
function scale_on(change self: Tensor, by: Float)
```

Multiplies every number by `by`.

#### `add_turned_product`

```
function add_turned_product(change self: Tensor, first: Tensor, by: Tensor) fails ShapeError
```

Adds the product of two tables, the first with its rows as columns: \[b, a] by \[b, c] is added to \[a, c].

#### `matrix_multiply`

```
function matrix_multiply(self: Tensor, by: Tensor) returns Tensor fails ShapeError
```

The product of two tables: \[a, b] by \[b, c] gives \[a, c]. The first may be a stack of tables, with more sides
before those two: each is then multiplied by the second, or by its own if that is as large a stack.

#### `swap`

```
function swap(self: Tensor, side: Integer, with: Integer) returns Tensor fails ShapeError
```

Two sides changed for each other: \[2, 5, 3] with 0 and 1 swapped is \[5, 2, 3].

#### `rows_at`

```
function rows_at(self: Tensor, places: List<Integer>) returns Tensor fails ShapeError
```

Rows of a table, as many times and in the order that they are asked for.

#### `add_rows`

```
function add_rows(change self: Tensor, rows: Tensor, places: List<Integer>) fails ShapeError
```

Adds each row of another table to the row of this one that `places` names.

#### `transpose`

```
function transpose(self: Tensor) returns Tensor fails ShapeError
```

A table with its rows as columns.

#### `reshape`

```
function reshape(self: Tensor, shape: List<Integer>) returns Tensor fails ShapeError
```

The same numbers in another shape of the same size.

### record `ShapeError`

```
record ShapeError
    message: Text
end
```

What is wrong with some shapes.

### record `Tape`

```
record Tape
    steps: List<Step>
end
```

A calculation, step by step.

#### `variable`

```
function variable(change self: Tape, move numbers: Tensor) returns Value
```

A tensor whose gradient is wanted, such as the weights of a network.

#### `constant`

```
function constant(change self: Tape, move numbers: Tensor) returns Value
```

A tensor that stays as it is, such as the data.

#### `result`

```
function result(self: Tape, value: Value) returns Tensor
```

What a step came to.

#### `shape_of`

```
function shape_of(self: Tape, value: Value) returns List<Integer>
```

The shape of what a step came to.

#### `add`

```
function add(change self: Tape, value: Value, with: Value) returns Value fails ShapeError
```

The sum of two results.

#### `subtract`

```
function subtract(change self: Tape, value: Value, less: Value) returns Value fails ShapeError
```

One result less another.

#### `multiply`

```
function multiply(change self: Tape, value: Value, by: Value) returns Value fails ShapeError
```

Number by number. `matrix_multiply` is the product of two tables.

#### `divide`

```
function divide(change self: Tape, value: Value, by: Value) returns Value fails ShapeError
```

One result divided by another, number by number. A zero in that stops the program, as it does for any Float.

#### `matrix_multiply`

```
function matrix_multiply(change self: Tape, value: Value, by: Value) returns Value fails ShapeError
```

The product of two tables, or of stacks of them, as `matrix_multiply` of a tensor.

#### `scale`

```
function scale(change self: Tape, value: Value, by: Float) returns Value
```

A result with every number times `by`.

#### `exp`

```
function exp(change self: Tape, value: Value) returns Value
```

e to the power of each number.

#### `log`

```
function log(change self: Tape, value: Value) returns Value
```

The natural logarithm. That of a number that is not above 0 stops the program, as it does for any Float.

#### `tanh`

```
function tanh(change self: Tape, value: Value) returns Value
```

The hyperbolic tangent of each number.

#### `sigmoid`

```
function sigmoid(change self: Tape, value: Value) returns Value
```

1 / (1 + e^-x) of each number, which is from 0 to 1.

#### `relu`

```
function relu(change self: Tape, value: Value) returns Value
```

What is below 0 becomes 0.

#### `total`

```
function total(change self: Tape, value: Value) returns Value
```

All the numbers of a result added up.

#### `total_along`

```
function total_along(change self: Tape, value: Value, axis: Integer) returns Value fails ShapeError
```

Along one side, which becomes 1.

#### `mean`

```
function mean(change self: Tape, value: Value) returns Value
```

The mean of all the numbers of a result.

#### `reshape`

```
function reshape(change self: Tape, value: Value, shape: List<Integer>) returns Value fails ShapeError
```

The same numbers in another shape of the same size.

#### `transpose`

```
function transpose(change self: Tape, value: Value) returns Value fails ShapeError
```

A table with its rows as columns.

#### `swap`

```
function swap(change self: Tape, value: Value, side: Integer, with: Integer) returns Value fails ShapeError
```

Two sides changed for each other.

#### `conv2d`

```
function conv2d(change self: Tape, value: Value, kernels: Value, stride: Integer, padding: Integer) returns Value fails ShapeError
```

The kernels, \[outputs, channels, height, width], put down on images at each place `stride` apart, with
`padding` zeros around them: \[images, outputs, out_height, out_width]. What PyTorch calls conv2d. A bias is
added after it, as a tensor of \[outputs, 1, 1].

#### `max_pool`

```
function max_pool(change self: Tape, value: Value, side: Integer, stride: Integer) returns Value fails ShapeError
```

The largest number in each window of `side` by `side`, the windows `stride` apart: max pooling.

#### `average_pool`

```
function average_pool(change self: Tape, value: Value, side: Integer, stride: Integer) returns Value fails ShapeError
```

The mean of each window of `side` by `side`, the windows `stride` apart: average pooling.

#### `rows_at`

```
function rows_at(change self: Tape, value: Value, places: List<Integer>) returns Value fails ShapeError
```

The rows of a table that `places` names: what is called an embedding, when each letter or word has a row of
numbers of its own, which are learned.

#### `chances`

```
function chances(change self: Tape, value: Value) returns Value fails ShapeError
```

Each row along the last side made into chances (`chances_of`): softmax.

#### `even_out`

```
function even_out(change self: Tape, value: Value) returns Value fails ShapeError
```

Each row along the last side moved and stretched, so that its mean is 0 and the mean of its squares is 1: layer
norm, without the numbers that are learned.

#### `rms_norm`

```
function rms_norm(change self: Tape, value: Value) returns Value fails ShapeError
```

Each row along the last side divided by the root of the mean of its squares: RMSNorm, as Llama has it, without
the numbers that are learned. 0.00001 is added to that mean, so that a row of zeros can be divided by it.

#### `gelu`

```
function gelu(change self: Tape, value: Value) returns Value
```

x times the chance that a number from the normal distribution is below it, worked out with tanh as GPT-2 and
PyTorch's `GELU(approximate="tanh")` do: a smoother relu.

#### `squared_error`

```
function squared_error(change self: Tape, value: Value, targets: Value) returns Value fails ShapeError
```

How far `value` is from `targets`, of the same shape: the mean of the squares of the differences.

#### `binary_cross_entropy`

```
function binary_cross_entropy(change self: Tape, value: Value, targets: Value) returns Value fails ShapeError
```

How wrong scores are about answers that are each 0 or 1 (or a chance between), of the same shape: the mean of
what cross-entropy comes to for each, with the score made a chance by `sigmoid`. It is worked out from the
scores, as PyTorch's `BCEWithLogitsLoss` does, so that a large one is never made a chance of exactly 0 or 1.

#### `cross_entropy`

```
function cross_entropy(change self: Tape, value: Value, labels: List<Integer>) returns Value fails ShapeError
```

How wrong a table of scores is, as one number: a row for each question, a column for each answer it could
have, and `labels` has the number of the right one for each row. The scores of a row are made into chances
(`chances_of`), and what counts is the logarithm of the chance that the right answer got, averaged over the
rows: 0 is certain and right. This is what is called cross-entropy.

#### `backward`

```
function backward(self: Tape, value: Value) returns Gradients fails ShapeError
```

The gradients of one number, the result of `value`, by everything that went into it.

#### `room`

```
function room(self: Tape) returns Gradients
```

Room for the gradients of what is on the tape, with nothing found yet.

#### `backward_onto`

```
function backward_onto(self: Tape, value: Value, change slopes: Gradients) fails ShapeError
```

The same as `backward`, for gradients that are added to what is there already: what a value was given by
`begin_with`, or found before.

#### `go_back`

```
function go_back(change self: Tape, count: Integer)
```

Forgets the steps after the first `count`, to go on from there with something else.

#### `take_result`

```
function take_result(change self: Tape, value: Value) returns Tensor
```

What a step came to, given away and not copied, for when the tape is done with. The step is then a single 0.

### record `Value`

```
record Value
    step: Integer
end
```

A result on a tape.

### record `Step`

```
record Step
    made_by: Operation
    result: Tensor
    is_followed: Boolean  // whether a variable went into it: the others need no gradient
end
```

A step of a tape: what was done, and what it came to.

### variant `Operation`

```
variant Operation
    given
    sum(left: Integer, right: Integer)
    difference(left: Integer, right: Integer)
    product(left: Integer, right: Integer)
    quotient(left: Integer, right: Integer)
    matrix_product(left: Integer, right: Integer)
    scaled(from: Integer, by: Float)
    exponential(from: Integer)
    logarithm(from: Integer)
    hyperbolic_tangent(from: Integer)
    logistic(from: Integer)
    rectified(from: Integer)
    added_up(from: Integer)                                                            // over all, or along some sides
    rearranged(from: Integer)                                                          // the same numbers in another shape
    transposed(from: Integer)
    swapped(from: Integer, side: Integer, with: Integer)
    looked_up(from: Integer, places: List<Integer>)
    shared_out(from: Integer)                                                          // made into chances
    evened(from: Integer)                                                              // around 0, and as far from it everywhere
    root_evened(from: Integer)                                                         // as far from 0 everywhere
    convolved(from: Integer, kernels: Integer, stride: Integer, padding: Integer)
    pooled_most(from: Integer, side: Integer, stride: Integer, places: List<Integer>)  // where each largest one was
    pooled_mean(from: Integer, side: Integer, stride: Integer)
    smoothly_rectified(from: Integer)
    judged(from: Integer, labels: List<Integer>)                                       // how wrong scores are about the right answers
end
```

What a step did, and to which steps before it.

### record `Gradients`

```
record Gradients
    found: List<Tensor?>
    shapes: List<List<Integer>>
end
```

What `backward` found.

#### `for_value`

```
function for_value(self: Gradients, value: Value) returns Tensor
```

The gradient by a value: zeros if the result does not depend on it, or it is a constant.

#### `take`

```
function take(change self: Gradients, value: Value) returns Tensor
```

The same, given away and not copied. What is asked for the same value after that is zeros.

#### `begin_with`

```
function begin_with(change self: Gradients, value: Value, move slope: Tensor) fails ShapeError
```

What the gradient by a value is added to.

### record `Window`

```
record Window
    images: Integer
    channels: Integer
    height: Integer
    width: Integer
    across: Integer   // the kernel's height, or the pool's side
    along: Integer    // its width
    stride: Integer
    padding: Integer  // zeros all around
    out_height: Integer
    out_width: Integer
end
```

How a convolution or a pool goes over images.

### record `Learner`

```
record Learner
    way: Way
    keep: Float                  // how much of a pace is still there a step later
    keep_squares: Float          // and of what the squares came to
    shrink: Float                // how much is taken off every number in a step, times the rate
    longest: Float               // how long the gradients of a step may be together, or 0 for any length
    shapes: List<List<Integer>>  // of the tensors it changes, once it has seen them
    paces: List<Tensor>          // for each of them, how it has been moving
    squares: List<Tensor>        // and what the squares of its gradients came to
    early: Float                 // how much of the paces is still from before the first step, when they were 0
    early_squares: Float         // and of the squares
end
```

It remembers something for each number that it changes, so each network needs a learner of its own.

#### `clipped_at`

```
function clipped_at(self: Learner, longest: Float) returns Learner
```

The same learner, whose gradients are made shorter, all of them together, when they are longer than `longest`
(the square root of the sum of their squares), as PyTorch's `clip_grad_norm_` does. It keeps one step that
came out much too large from undoing what was learned. `longest` of 0 or less takes them as they are.

#### `get_ready`

```
function get_ready(change self: Learner, shapes: List<List<Integer>>) fails ShapeError
```

Makes room for what is remembered about tensors of these shapes. After the first time they have to be the
same: a learner that has been changing another network is refused.

Examples:

```
ready_for(adam(), first: [[2, 3], [3]], then: [[2, 3], [3]])
not ready_for(adam(), first: [[2, 3], [3]], then: [[3, 3], [3]])
```

#### `improve`

```
function improve(change self: Learner, change calculation: Tape, values: List<Value>, wrong: Value, rate: Float) returns List<Tensor> fails ShapeError
```

Changes each of `values` so that `wrong`, a single number, becomes less, and gives them back in the same
order. They are taken from the tape, which is done with after this.

Examples:

```
(improved(plain_steps(), times: 1) else []) == [0.8, -1.6]
(improved(momentum(0.5), times: 2) else []) == [0.54, -1.08]
(improved(adam(), times: 0) else []) == [1.0, -2.0]
```

#### `improve_with`

```
function improve_with(change self: Learner, change tables: List<Tensor>, slopes: List<Tensor>, rate: Float) fails ShapeError
```

Changes each of `tables` with a gradient worked out elsewhere, such as the sum of those of several tapes.

Examples:

```
(improved_with(plain_steps(), times: 1) else []) == (improved(plain_steps(), times: 1) else [])
(improved_with(momentum(0.5), times: 3) else []) == (improved(momentum(0.5), times: 3) else [])
(improved_with(adamw(0.1), times: 3) else []) == (improved(adamw(0.1), times: 3) else [])
(improved_with(momentum(0.5).clipped_at(1.0), times: 3) else []) == (improved(momentum(0.5).clipped_at(1.0), times: 3) else [])
(improved_with(adam().clipped_at(0.5), times: 3) else []) == (improved(adam().clipped_at(0.5), times: 3) else [])
(improved(plain_steps().clipped_at(1.0), times: 1) else []) != (improved(plain_steps(), times: 1) else [])
```

### variant `Way`

```
variant Way
    plain
    by_pace
    by_squares
    by_both
end
```

By what a learner takes its steps.

### record `Network`

```
record Network
    weights: List<Tensor>
    biases: List<Tensor>
end
```

Layers of weights. Each multiplies what comes in by its weights and adds its bias; between two layers, what is
below 0 becomes 0. The largest of the scores that come out is the network's answer.

#### `size`

```
function size(self: Network) returns Integer
```

How many numbers the network is made of.

#### `scores`

```
function scores(self: Network, questions: Tensor) returns Tensor fails ShapeError
```

The network's scores for a table with a question in each row.

#### `learn`

```
function learn(change self: Network, move questions: Tensor, labels: List<Integer>, change learner: Learner, rate: Float) returns Float fails ShapeError
```

One step of learning from a table of questions and the number of the right answer to each. Gives how wrong the
network was before the step.

#### `checkpoint`

```
function checkpoint(self: Network, learner: Learner, steps: Integer) returns Checkpoint
```

A checkpoint of a network and its learner: the weights, and then the biases, as `learn` gives them to it.

### record `Checkpoint`

```
record Checkpoint
    tables: List<Tensor>  // the tensors that learn, in the order in which the learner is given them
    learner: Learner
    steps: Integer        // how many steps of learning were taken, 0 or more
end
```

What is needed to go on learning.

#### `network_of`

```
function network_of(self: Checkpoint) returns Network fails CheckpointError
```

The network that `checkpoint` was given.

#### `to_bytes`

```
function to_bytes(self: Checkpoint) returns Bytes
```

The checkpoint as bytes: a line that says what this is, and then each number in 8 bytes, the lowest first.

### record `CheckpointError`

```
record CheckpointError
    message: Text
end
```

What is wrong with bytes that were to be a checkpoint.

## Functions

### `tensor`

```
function tensor(numbers: List<Float>, shape: List<Integer>) returns Tensor fails ShapeError
```

A tensor of these numbers, the last side running fastest.

### `tensor_from`

```
function tensor_from(move numbers: List<Float>, shape: List<Integer>) returns Tensor fails ShapeError
```

The same, of a list that is given to it, which takes no time however long it is.

### `single`

```
function single(number: Float) returns Tensor
```

A tensor of no dimensions: one number.

### `filled`

```
function filled(shape: List<Integer>, with: Float) returns Tensor
```

A tensor with the same number everywhere. A side below 1 counts as 1.

### `zeros`

```
function zeros(shape: List<Integer>) returns Tensor
```

A tensor of zeros.

### `random`

```
function random(shape: List<Integer>, spread: Float, change generator: rng.Rng) returns Tensor
```

Numbers drawn from a normal distribution around 0. The same generator gives the same numbers everywhere.

### `size_of`

```
function size_of(shape: List<Integer>) returns Integer
```

How many numbers a shape holds.

Examples:

```
size_of([2, 3, 4]) == 24
size_of([]) == 1
```

### `shape_together`

```
function shape_together(first: List<Integer>, second: List<Integer>) returns List<Integer> fails ShapeError
```

The shape that two shapes make together.

Examples:

```
(shape_together([2, 3], second: [3]) else []) == [2, 3]
(shape_together([4, 1], second: [1, 5]) else []) == [4, 5]
```

### `starts`

```
function starts(from: Integer, below: Integer, by: Integer) returns List<Integer>
```

From one number to below another, so many at a time: where each batch of a larger number begins.

Examples:

```
starts(4, below: 10, by: 4) == [4, 8]
starts(0, below: 0, by: 4) == []
starts(0, below: 2, by: 0) == [0, 1]
```

### `tape`

```
function tape() returns Tape
```

A tape with nothing on it yet.

### `window_of`

```
function window_of(shape: List<Integer>, across: Integer, along: Integer, stride: Integer, padding: Integer) returns Window fails ShapeError
```

The window for images of `shape`, or the reason it does not fit them.

Examples:

```
(window_of([2, 3, 8, 8], across: 3, along: 3, stride: 1, padding: 1) else Window(images: 0, channels: 0, height: 0, width: 0, across: 0, along: 0, stride: 0, padding: 0, out_height: 0, out_width: 0)).out_height == 8
(window_of([1, 1, 7, 7], across: 2, along: 2, stride: 2, padding: 0) else Window(images: 0, channels: 0, height: 0, width: 0, across: 0, along: 0, stride: 0, padding: 0, out_height: 0, out_width: 0)).out_width == 3
```

### `chances_of`

```
function chances_of(table: Tensor) returns Tensor fails ShapeError
```

The scores of each row of a table, or of a stack of tables, made into chances, which are all above or at 0 and
add up to 1: what is called softmax.

### `plain_steps`

```
function plain_steps() returns Learner
```

Against the gradient, and nothing else.

### `momentum`

```
function momentum(keep: Float) returns Learner
```

Each number has a pace: `keep` of what it was, such as 0.9, and the new gradient.

### `adagrad`

```
function adagrad() returns Learner
```

Smaller steps for a number the more its gradients have come to so far.

### `rmsprop`

```
function rmsprop() returns Learner
```

The same, but what is long ago is forgotten.

### `adam`

```
function adam() returns Learner
```

A pace, and steps by the size of the lately found gradients.

### `adamw`

```
function adamw(shrink: Float) returns Learner
```

The same, and each step takes a little off every number, so that none grows for nothing: `shrink`, such as 0.01,
times the rate.

### `learner_named`

```
function learner_named(name: Text) returns Learner?
```

A learner by its name: `steps`, `momentum`, `adagrad`, `rmsprop`, `adam` or `adamw`.

### `clip`

```
function clip(change slopes: List<Tensor>, longest: Float) returns Float
```

Makes gradients shorter, all of them together, when they are longer than `longest`: the square root of the
sum of all their squares, added up in order. Gives how long they were.

Examples:

```
clipped_length([3.0, 4.0], longest: 10.0) == 5.0
clipped_length([3.0, 4.0], longest: 1.0) == 5.0
(clipped_to([3.0, 4.0], longest: 1.0)).is_close(tensor([0.6, 0.8], shape: [2]) else single(0.0), within: 0.000001)
(clipped_to([3.0, 4.0], longest: 10.0)) == (tensor([3.0, 4.0], shape: [2]) else single(0.0))
```

### `warm_then_cosine`

```
function warm_then_cosine(step: Integer, of: Integer, warm: Integer, most: Float, least: Float) returns Float
```

The rate of step `step` of `of`, counted from 1: rising evenly to `most` over the first `warm` steps, and then
falling along half a cosine to `least` at the last step.

Examples:

```
warm_then_cosine(1, of: 100, warm: 10, most: 1.0, least: 0.0) == 0.1
warm_then_cosine(10, of: 100, warm: 10, most: 1.0, least: 0.0) == 1.0
((warm_then_cosine(55, of: 100, warm: 10, most: 1.0, least: 0.0)) - 0.5).absolute() < 0.000000001
((warm_then_cosine(100, of: 100, warm: 10, most: 1.0, least: 0.1)) - 0.1).absolute() < 0.000000001
((warm_then_cosine(500, of: 100, warm: 10, most: 1.0, least: 0.1)) - 0.1).absolute() < 0.000000001
```

### `falling`

```
function falling(step: Integer, of: Integer, most: Float) returns Float
```

The rate of step `step` of `of`, counted from 1: falling evenly from `most` at the first step to `most` divided
by `of` at the last.

Examples:

```
falling(1, of: 4, most: 1.0) == 1.0
falling(4, of: 4, most: 1.0) == 0.25
falling(9, of: 4, most: 1.0) == 0.25
```

### `network`

```
function network(sizes: List<Integer>, change generator: rng.Rng) returns Network
```

A network that knows nothing yet. `sizes` has how many numbers go in, how many each layer in between
makes, and how many come out: at least the first and the last of those.

### `answers`

```
function answers(table: Tensor) returns List<Integer>
```

The number of the largest score of each row.

### `checkpoint_from`

```
function checkpoint_from(data: Bytes) returns Checkpoint fails CheckpointError
```

The checkpoint that `to_bytes` was given, number for number.

Examples:

```
read_back_the_same(adam())
read_back_the_same(plain_steps())  // which remembers the shapes, and no numbers after them
read_back_the_same(rmsprop().clipped_at(0.25))
goes_on_the_same()
not is_checkpoint("primer undercoat checkpoint 1\n".to_bytes())
not is_checkpoint("a weight file\n".to_bytes())
```
