# Module `modular`

Arithmetic with large whole numbers modulo an odd number: what checking RSA and ECDSA signatures needs.

```
import primer.modular

const n = try modular.modulus_of(big_endian_bytes)          // fails unless odd and above 1
const m = modular.power(signature, exponent: e, modulus: n)    // signature^e modulo n
```

A number is a `List<UInt64>` of limbs of 32 bits, the lowest first, as many as the modulus has, so
that a product of two limbs and a carry fit in 64 bits. Products modulo n are made with Montgomery's
method.

Not constant time. This is for checking signatures, where every number is public. Code that handles
a secret uses the arithmetic of its own algorithm (SECURITY.md).

Its functions use no effects.

Types: `ModularError`, `Modulus`

Functions: `from_bytes`, `to_bytes`, `compare`, `is_zero`, `minus`, `plus`, `subtract`, `modulus_of`, `montgomery`, `times`, `into`, `out_of`, `power`, `inverse_modulo_prime`

## Types

### record `ModularError`

```
record ModularError
    message: Text
end
```

What the functions of this module fail with: `message` says why.

### record `Modulus`

```
record Modulus
    limbs: List<UInt64>
    inverse: UInt64
    r_squared: List<UInt64>
    bytes: Integer
end
```

An odd modulus, with what Montgomery's method needs: -1/n modulo 2^32, and R^2 modulo n, where R is
2^(32 times the number of limbs).

## Functions

### `from_bytes`

```
function from_bytes(data: Bytes, count: Integer) returns List<UInt64>
```

The number in big-endian bytes, in `count` limbs. Bytes that do not fit are left out: the caller checks
the length first.

### `to_bytes`

```
function to_bytes(value: List<UInt64>, length: Integer) returns Bytes
```

The number as `length` big-endian bytes, the highest that do not fit left out.

### `compare`

```
function compare(a: List<UInt64>, b: List<UInt64>) returns Integer
```

-1 when a \< b, 0 when they are the same, 1 when a > b. Both have the same number of limbs.

### `is_zero`

```
function is_zero(a: List<UInt64>) returns Boolean
```

Whether the number is 0.

### `minus`

```
function minus(a: List<UInt64>, b: List<UInt64>) returns List<UInt64>
```

a - b, for a at least b.

### `plus`

```
function plus(a: List<UInt64>, b: List<UInt64>, modulus: Modulus) returns List<UInt64>
```

a + b modulo n, for a and b below n.

### `subtract`

```
function subtract(a: List<UInt64>, b: List<UInt64>, modulus: Modulus) returns List<UInt64>
```

a - b modulo n, for a and b below n.

### `modulus_of`

```
function modulus_of(data: Bytes) returns Modulus fails ModularError
```

The modulus of big-endian bytes. Fails unless it is odd and above 1.

### `montgomery`

```
function montgomery(a: List<UInt64>, b: List<UInt64>, modulus: Modulus) returns List<UInt64>
```

a b / R modulo n (Montgomery's product, in the CIOS form), for a and b below n.

### `times`

```
function times(a: List<UInt64>, b: List<UInt64>, modulus: Modulus) returns List<UInt64>
```

a b modulo n, for a and b below n.

### `into`

```
function into(a: List<UInt64>, modulus: Modulus) returns List<UInt64>
```

a in Montgomery's form, a R modulo n, and back.

### `out_of`

```
function out_of(a: List<UInt64>, modulus: Modulus) returns List<UInt64>
```

The number that `a` stands for in Montgomery form.

### `power`

```
function power(base: List<UInt64>, exponent: Bytes, modulus: Modulus) returns List<UInt64>
```

base^exponent modulo n, the exponent in big-endian bytes, for a base below n.

### `inverse_modulo_prime`

```
function inverse_modulo_prime(a: List<UInt64>, modulus: Modulus) returns List<UInt64>
```

1 / a modulo a prime n, as a^(n - 2). For a that is not 0 modulo n.
