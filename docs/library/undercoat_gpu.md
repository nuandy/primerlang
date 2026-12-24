# Module `undercoat_gpu`

Networks of `primer.undercoat` on the GPU of a Mac, its tensor cores included, and their answers from its
Neural Engine.

```
const card = try undercoat_gpu.ready()                     // "Apple M5 Pro"
var fast = try undercoat_gpu.network(network, learner: undercoat.adam(), brief: false)
try fast.learn(images, labels: labels, order: order, start: 0, rows: 128, off: off, rate: 0.001)
const learned = try fast.to_network()                      // an `undercoat.Network` again
```

They take the same steps as on the processor, with numbers of 32 bits and not 64. The GPU adds those up in an
order of its own: what it makes is as good, but not the same to the last digit, nor on every machine. With
`brief`, the products of layers are those of 16-bit numbers (bfloat), and the weights keep their 32: that is
what the tensor cores are fastest at, and is for large networks, on an M5 or later.

What a network is made of can be used on its own, for one of another kind: tables of numbers that the GPU
works on.

```
const a = try undercoat_gpu.floats(128, columns: 784)
try product.multiply(a, by: b)       // is asked for here, and done while the program goes on
const bytes = try product.take()     // waits for all of it
```

What the GPU runs is `programs` below, in the one language it takes, Metal's. Primer does not check that, so
each function here looks at the sides of its tables before it asks for anything. A table keeps its memory
until it is given to `free`. It takes a Mac with Apple's processors and macOS 26, and `ready` fails on another.

Its functions use `accelerator`.

Types: `Kind`, `Table`, `Pieces`, `Heads`, `Weights`, `Network`, `Room`

Functions: `ready`, `table`, `floats`, `of_bytes`, `answers`, `weights`, `network`

## Types

### variant `Kind`

```
variant Kind
    float
    byte
    integer
    brief
end
```

What a table holds: numbers of 32 bits, bytes, whole numbers from 0 to 2147483647, or numbers of 16 bits.

### record `Table`

```
record Table
    number: Integer  // what `primer.accelerator` knows it by
    rows: Integer
    columns: Integer
    kind: Kind
end
```

A table on the GPU. A copy of this record is the same table.

#### `free`

```
function free(self: Table)
    uses accelerator
```

Gives back the memory of a table, which cannot be used after that.

#### `put_integers`

```
function put_integers(self: Table, numbers: List<Integer>) fails AcceleratorError
    uses accelerator
```

Writes whole numbers into a table of them, from its start on.

#### `put_bytes`

```
function put_bytes(self: Table, data: Bytes) fails AcceleratorError
    uses accelerator
```

Writes bytes into a table of them, from its start on.

#### `put_floats`

```
function put_floats(self: Table, numbers: List<Float>) fails AcceleratorError
    uses accelerator
```

Writes numbers into a table of 32 bits, from its start on.

#### `take`

```
function take(self: Table) returns Bytes fails AcceleratorError
    uses accelerator
```

What a table holds, a row after the other: a number of 32 bits is 4 bytes, the lowest first.

#### `take_floats`

```
function take_floats(self: Table) returns List<Float> fails AcceleratorError
    uses accelerator
```

The numbers of a table of 32 bits, a row after the other.

#### `total`

```
function total(self: Table) returns Float fails AcceleratorError
    uses accelerator
```

All its numbers added up.

#### `multiply`

```
function multiply(self: Table, left: Table, by: Table) fails AcceleratorError
    uses accelerator
```

Becomes the product of two tables, both of 32 bits or both brief.

#### `multiply_turned`

```
function multiply_turned(self: Table, left: Table, by: Table) fails AcceleratorError
    uses accelerator
```

The same, with the rows of the first as columns.

#### `multiply_by_turned`

```
function multiply_by_turned(self: Table, left: Table, by: Table) fails AcceleratorError
    uses accelerator
```

The same, with the rows of the second as columns.

#### `narrow`

```
function narrow(self: Table, from: Table) fails AcceleratorError
    uses accelerator
```

Becomes the numbers of a table of 32 bits, in 16.

#### `add_row`

```
function add_row(self: Table, row: Table) fails AcceleratorError
    uses accelerator
```

Adds one row to each of its rows.

#### `sum_rows`

```
function sum_rows(self: Table, from: Table) fails AcceleratorError
    uses accelerator
```

Becomes all rows of another added up.

#### `sum_many_rows`

```
function sum_many_rows(self: Table, from: Table, sums: Table) fails AcceleratorError
    uses accelerator
```

The same for many rows, which is faster in two rounds: `sums` has room for a row for every 128 of them.

#### `rectify`

```
function rectify(self: Table) fails AcceleratorError
    uses accelerator
```

What is below 0 becomes 0.

#### `rectify_back`

```
function rectify_back(self: Table, made: Table) fails AcceleratorError
    uses accelerator
```

Slopes on the way back through `rectify`, which made `made`.

#### `gather`

```
function gather(self: Table, from: Table, order: Table, start: Integer) fails AcceleratorError
    uses accelerator
```

Becomes the rows of a table of bytes that `order` names from `start` on, with 255 as 1.

#### `judge`

```
function judge(self: Table, labels: Table, order: Table, off: Table, start: Integer) fails AcceleratorError
    uses accelerator
```

Scores become the slopes by them of the mean cross entropy with the right answers, and how wrong each row was
goes into `off`.

#### `blend`

```
function blend(self: Table, from: Table, keep: Float, by: Float) fails AcceleratorError
    uses accelerator
```

Each number becomes `keep` of itself and `by` of the one in the same place of another.

#### `step_by_squares`

```
function step_by_squares(self: Table, squares: Table, slope: Table, keep_squares: Float, rate: Float) fails AcceleratorError
    uses accelerator
```

A step against the slope, by what its squares came to: as a learner of `primer.undercoat` takes it.

#### `step_by_both`

```
function step_by_both(self: Table, paces: Table, squares: Table, slope: Table, keep: Float, keep_squares: Float, step: Float, larger: Float, shrink: Float) fails AcceleratorError
    uses accelerator
```

The same against its pace, as `adam` does. The table is multiplied by `shrink` first.

#### `seen_as`

```
function seen_as(self: Table, columns: Integer) returns Table fails AcceleratorError
```

The same numbers as rows of another width.

#### `plus`

```
function plus(self: Table, one: Table, other: Table) fails AcceleratorError
    uses accelerator
```

Becomes two others added up.

#### `leave_out`

```
function leave_out(self: Table, from: Table, part: Float, seed: Integer) fails AcceleratorError
    uses accelerator
```

Becomes another, but for a `part` of its numbers, which are 0; the others are as much larger as makes up for
that. The same `seed` leaves out the same ones: it is from 0 to 2147483647.

#### `mark`

```
function mark(self: Table, pieces: Pieces) fails AcceleratorError
    uses accelerator
```

Each row has a 1 in the place of its letter, and 0 elsewhere.

#### `judge_next`

```
function judge_next(self: Table, pieces: Pieces, off: Table) fails AcceleratorError
    uses accelerator
```

As `judge`, where the right answer to each letter is the one after it. How wrong each row was goes into `off`,
which has room for all the pieces that `starts` has.

#### `even_out`

```
function even_out(self: Table, from: Table, stretch: Table, move_by: Table) fails AcceleratorError
    uses accelerator
```

Becomes the rows of another evened out, and then stretched and moved: layer norm.

#### `even_back`

```
function even_back(self: Table, of_stretch: Table, from: Table, stretch: Table) fails AcceleratorError
    uses accelerator
```

Slopes on the way back through `even_out`. Those by `stretch` are the rows of `of_stretch` added up.

#### `fit`

```
function fit(self: Table, one: Table, other: Table, heads: Heads) fails AcceleratorError
    uses accelerator
```

Becomes, for each head, the products of every row of `one` with every row of `other`.

#### `mix`

```
function mix(self: Table, shares: Table, from: Table, turned: Boolean, heads: Heads) fails AcceleratorError
    uses accelerator
```

Becomes, for each head, the rows of `from` added up by the shares in each row of `shares`, or in each column.

#### `soften`

```
function soften(self: Table, span: Integer, by: Float) fails AcceleratorError
    uses accelerator
```

Fits times `by` become chances, in each row those of the letters up to its own.

#### `soften_back`

```
function soften_back(self: Table, chances: Table, span: Integer, by: Float) fails AcceleratorError
    uses accelerator
```

Slopes of the chances that `soften` made become, in their place, those of the fits it made them of. `by` is the same.

### record `Pieces`

```
record Pieces
    text: Table
    starts: Table
    first: Integer
    span: Integer
end
```

Pieces of a text, a byte for each letter, that begin where `starts` says from its place `first` on: `span`
letters of each, and the one that comes after.

### record `Heads`

```
record Heads
    span: Integer
    count: Integer
end
```

How the rows of a table are shared out: `span` of them to a piece, and the numbers of each to so many heads.

### record `Weights`

```
record Weights
    learner: undercoat.Learner  // how they learn: what that remembers is in the tables below
    tables: List<Table>
    slopes: List<Table>
    paces: List<Table>
    squares: List<Table>
end
```

The weights of a network, with what a learner remembers about them.

#### `add`

```
function add(change self: Weights, rows: Integer, columns: Integer, numbers: List<Float>) fails AcceleratorError
    uses accelerator
```

Puts a table of weights, a row after the other, with those that learn.

#### `free`

```
function free(self: Weights)
    uses accelerator
```

Gives back all the memory that they have of the GPU.

#### `improve`

```
function improve(change self: Weights, rate: Float) fails AcceleratorError
    uses accelerator
```

Changes the weights by their slopes, as `Learner.improve` does.

### record `Network`

```
record Network
    sizes: List<Integer>
    brief: Boolean
    weights: Weights     // a table for each layer, and then its bias for each
    briefs: List<Table>  // the weights in 16 bits
    rooms: List<Room>
end
```

A network of `primer.undercoat` that the GPU has.

#### `to_network`

```
function to_network(self: Network) returns undercoat.Network fails AcceleratorError
    uses accelerator
```

What the network has become, as one of `primer.undercoat`.

#### `free`

```
function free(self: Network)
    uses accelerator
```

Gives back all the memory that it has of the GPU.

#### `learn`

```
function learn(change self: Network, images: Table, labels: Table, order: Table, start: Integer, rows: Integer, off: Table, rate: Float) fails AcceleratorError
    uses accelerator
```

One step of learning, from the rows of `images` and the right answers that `order` names from `start` on. How
wrong the network was about each of them goes into the same places of `off`.

#### `to_core_ml`

```
function to_core_ml(self: Network, batch: Integer) returns Bytes fails AcceleratorError
    uses accelerator
```

The network as a file that Core ML takes, for questions that come `batch` at a time. They go in as `questions`,
and `scores` come out.

### record `Room`

```
record Room
    rows: Integer
    made: List<Table>  // the questions, and what each layer made of them
    back: List<Table>  // the slopes by the same
    brief_made: List<Table>
    brief_back: List<Table>
end
```

The tables that a step makes on its way, for a number of rows at a time.

## Functions

### `ready`

```
function ready() returns Text fails AcceleratorError
    uses accelerator
```

Makes the GPU ready and gives its name. It comes before all else here.

### `table`

```
function table(rows: Integer, columns: Integer, kind: Kind) returns Table fails AcceleratorError
    uses accelerator
```

A table of zeros.

### `floats`

```
function floats(rows: Integer, columns: Integer) returns Table fails AcceleratorError
    uses accelerator
```

A table of zeros of 32 bits.

### `of_bytes`

```
function of_bytes(data: Bytes, columns: Integer) returns Table fails AcceleratorError
    uses accelerator
```

A table of bytes, with these in its rows.

### `answers`

```
function answers(model: Bytes, questions: Bytes, columns: Integer, batch: Integer, choices: Integer) returns List<Integer> fails AcceleratorError
    uses accelerator
```

What the network in a Core ML file (`to_core_ml`) answers to each row of the questions, `batch` rows at a
time: which of its `choices` has the highest score. The questions are what `take` gives of a table of floats.
As a task, it goes on while the GPU does something else.

### `weights`

```
function weights(learner: undercoat.Learner) returns Weights fails AcceleratorError
```

Room for weights. The learner has to be a new one.

### `network`

```
function network(from: undercoat.Network, learner: undercoat.Learner, brief: Boolean) returns Network fails AcceleratorError
    uses accelerator
```

A network as it is, taken over by the GPU. The learner has to be a new one.
