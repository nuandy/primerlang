# Module `rng`

Deterministic seeded pseudo-random number generator (xoshiro256** seeded via SplitMix64).
Pure Primer: needs no effects and produces identical sequences across platforms, ideal for
simulations, games, and reproducible tests.

```
import primer.rng

var gen = rng.from_seed(42)
const roll = gen.integer(1, to: 6)
const unit = gen.float()
var deck = [1, 2, 3, 4, 5]
gen.shuffle(change deck)
```

Its functions use no effects.

Types: `Rng`

Functions: `from_seed`

## Types

### record `Rng`

```
record Rng
    s0: UInt64
    s1: UInt64
    s2: UInt64
    s3: UInt64
end
```

Where a run of numbers has got to: made by `from_seed`, and changed by each number that is drawn.

#### `next_uint64`

```
function next_uint64(change self: Rng) returns UInt64
```

Returns the next 64-bit unsigned word.

#### `float`

```
function float(change self: Rng) returns Float
```

Returns a uniform Float in \[0.0, 1.0).

#### `boolean`

```
function boolean(change self: Rng) returns Boolean
```

Returns a uniform Boolean (true or false with equal probability).

#### `integer`

```
function integer(change self: Rng, from: Integer, to: Integer) returns Integer
```

Returns a uniform Integer in \[from, to] (inclusive).

#### `bytes`

```
function bytes(change self: Rng, count: Integer) returns Bytes
```

Returns `count` deterministic bytes.

#### `shuffle`

```
function shuffle<T>(change self: Rng, change items: List<T>)
```

Shuffles `items` in place using the Fisher-Yates algorithm.

## Functions

### `from_seed`

```
function from_seed(seed: Integer) returns Rng
```

Creates a deterministic generator from any 64-bit integer seed.
