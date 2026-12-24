# Module `math`

Constants, and functions of two numbers. What is done to one number is that number's own function:
`2.power(10)`, `x.log()`, `angle.sin()`, `price.power(2)`.

Its functions use no effects.

Functions: `pi`, `e`, `angle`, `distance`, `tau`, `clamp`, `clamp_integer`, `lerp`, `to_radians`, `to_degrees`, `sign`, `sign_integer`, `sinh`, `cosh`, `tanh`, `is_nan`, `is_infinite`, `is_finite`, `sum_of_products`, `add_matrix_product`

## Functions

### `pi`

```
function pi() returns Float
```

π, the ratio of a circle's circumference to its diameter.

Examples:

```
pi() > 3.14159 and pi() < 3.1416
```

### `e`

```
function e() returns Float
```

e, the base of natural logarithms: `x.exp()` is e to the power x, and `x.log()` undoes it.

Examples:

```
e() > 2.71828 and e() < 2.7183
```

### `angle`

```
function angle(y: Float, x: Float) returns Float
```

The angle of the point (x, y) seen from (0, 0), from the x axis, in radians from -π to π. Other
languages call it atan2. It is right in every quarter of the plane, where `(y / x).atan()` is not.

Examples:

```
angle(1.0, x: 1.0) > 0.785 and angle(1.0, x: 1.0) < 0.786
angle(1.0, x: -1.0) > 2.356 and angle(1.0, x: -1.0) < 2.357
angle(0.0, x: -1.0) == pi()
angle(-1.0, x: 0.0) == 0.0 - pi() / 2.0
```

### `distance`

```
function distance(x: Float, y: Float) returns Float
```

How far the point (x, y) is from (0, 0): the square root of x² + y², worked out so that large numbers
do not go past what a Float holds on the way. Other languages call it hypot.

Examples:

```
distance(3.0, y: 4.0) == 5.0
distance(0.0, y: 0.0) == 0.0
distance(1.0, y: 1.0) > 1.4142 and distance(1.0, y: 1.0) < 1.4143
```

### `tau`

```
function tau() returns Float
```

τ (2π), the ratio of a circle's circumference to its radius.

Examples:

```
tau() > 6.28318 and tau() < 6.28319
```

### `clamp`

```
function clamp(value: Float, low: Float, high: Float) returns Float
```

Restricts `value` to the closed interval `[low, high]`.

Examples:

```
clamp(5.0, low: 0.0, high: 10.0) == 5.0
clamp(-2.0, low: 0.0, high: 10.0) == 0.0
clamp(15.0, low: 0.0, high: 10.0) == 10.0
```

### `clamp_integer`

```
function clamp_integer(value: Integer, low: Integer, high: Integer) returns Integer
```

Restricts an integer `value` to the closed interval `[low, high]`.

Examples:

```
clamp_integer(5, low: 0, high: 10) == 5
clamp_integer(-3, low: 0, high: 10) == 0
clamp_integer(99, low: 0, high: 10) == 10
```

### `lerp`

```
function lerp(from: Float, to: Float, by: Float) returns Float
```

Linear interpolation from `from` to `to` by factor `by` (`0.0` gives `from`, `1.0` gives `to`).

Examples:

```
lerp(10.0, to: 20.0, by: 0.0) == 10.0
lerp(10.0, to: 20.0, by: 0.5) == 15.0
lerp(10.0, to: 20.0, by: 1.0) == 20.0
```

### `to_radians`

```
function to_radians(degrees: Float) returns Float
```

Converts an angle in degrees to radians.

Examples:

```
to_radians(180.0) == pi()
to_radians(90.0) == pi() / 2.0
```

### `to_degrees`

```
function to_degrees(radians: Float) returns Float
```

Converts an angle in radians to degrees.

Examples:

```
to_degrees(pi()) == 180.0
to_degrees(0.0) == 0.0
```

### `sign`

```
function sign(x: Float) returns Float
```

The sign of a Float: -1.0, 0.0, or 1.0.

Examples:

```
sign(-3.5) == -1.0
sign(0.0) == 0.0
sign(2.5) == 1.0
```

### `sign_integer`

```
function sign_integer(x: Integer) returns Integer
```

The sign of an Integer: -1, 0, or 1.

Examples:

```
sign_integer(-42) == -1
sign_integer(0) == 0
sign_integer(7) == 1
```

### `sinh`

```
function sinh(x: Float) returns Float
```

Hyperbolic sine of `x`.

Examples:

```
sinh(0.0) == 0.0
sinh(1.0) > 1.1752 and sinh(1.0) < 1.1753
```

### `cosh`

```
function cosh(x: Float) returns Float
```

Hyperbolic cosine of `x`.

Examples:

```
cosh(0.0) == 1.0
cosh(1.0) > 1.5430 and cosh(1.0) < 1.5431
```

### `tanh`

```
function tanh(x: Float) returns Float
```

Hyperbolic tangent of `x`, avoiding overflow for large magnitudes.

Examples:

```
tanh(0.0) == 0.0
tanh(1.0) > 0.7615 and tanh(1.0) < 0.7616
tanh(100.0) == 1.0
tanh(-100.0) == -1.0
```

### `is_nan`

```
function is_nan(x: Float) returns Boolean
```

True if `x` is IEEE 754 NaN (not a number).

Examples:

```
not is_nan(1.0)
not is_nan(0.0)
```

### `is_infinite`

```
function is_infinite(x: Float) returns Boolean
```

True if `x` is positive or negative infinity.

Examples:

```
not is_infinite(1.0)
not is_infinite(0.0)
```

### `is_finite`

```
function is_finite(x: Float) returns Boolean
```

True if `x` is a normal/subnormal finite Float (neither NaN nor infinite).

Examples:

```
is_finite(1.0)
is_finite(-42.5)
```

### `sum_of_products`

```
function sum_of_products(first: List<Float>, start: Integer, other: List<Float>, other_start: Integer, count: Integer) returns Float
```

The numbers of one list from `start` on, each times the number of `other` at the same place from
`other_start` on, and all of it added up: the row of one table times the column of another, how alike
two lists are, a weighted sum. `count` is how many there are; a place outside a list stops the program.

Sixteen sums are kept side by side, and added up at the end in an order that never changes, so the result
is the same on every machine. The compiler has instructions of its own for this function, which work out two
of them at once in the very same order (`products_summed` in compiler/arm64.primer and compiler/x64.primer).

Examples:

```
sum_of_products([1.0, 2.0, 3.0], start: 0, other: [4.0, 5.0, 6.0], other_start: 0, count: 3) == 32.0
sum_of_products([1.0, 2.0, 3.0], start: 1, other: [4.0, 5.0, 6.0], other_start: 0, count: 2) == 23.0
sum_of_products([1.0], start: 0, other: [], other_start: 0, count: 0) == 0.0
```

### `add_matrix_product`

```
function add_matrix_product(change into: List<Float>, first: List<Float>, second: List<Float>, start: Integer, across: Integer, down: Integer, rows: Integer, columns: Integer)
```

Adds the product of two tables to the numbers of `into`: what a layer of a neural network works out, and what
turning and stretching points comes to. `second` is a table with `columns` numbers in each row, one row after
another, and `into` gets `rows` rows of as many. Each row of `into` has every row of `second` added to it,
times a number of `first`: the first of them at `start`, each next one `across` further on, and those of the
next row `down` further on.

```
// [2, 3] by [3, 2]: the rows of the first table one after another
math.add_matrix_product(change made, first: a, second: b, start: 0, across: 1, down: 3, rows: 2, columns: 2)
```

With `across: 3, down: 1` that is a table of \[3, 2] used with its columns as rows, so that it does not have to
be turned around first. A place outside a list stops the program.

The products are added to each number one after another, so the result is the same on every machine. A 0 in
`first` is passed over with all that it would multiply: a Float is always a number, so that changes nothing,
and a table that is mostly 0 takes less time. The compiler has instructions of its own for this function too
(`tables_multiplied` in compiler/arm64.primer and compiler/x64.primer).
