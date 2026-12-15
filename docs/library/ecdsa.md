# Module `ecdsa`

ECDSA on the curves P-256 and P-384 (FIPS 186-5), what many certificates and TLS servers sign with,
and the key exchange ECDH on the same curves. A quantum computer would break both: TLS uses them
because certificates are still classical, and for a side that has no post-quantum key exchange.

```
import primer.ecdsa

const good = ecdsa.verify("P-256", key: point, hash: "sha256", message: data, signature: der)
const signature = try ecdsa.sign("P-256", private: d, hash: "sha256", message: data, random: fresh)
const secret = try ecdsa.shared_secret("P-256", private: d, public: their_point)
```

A point is 65 or 97 bytes, 4 then x then y. A signature is in DER, as in certificates and TLS.
Checking uses only public numbers. Signing and ECDH handle a secret, and are in constant time (see
below).

Its functions use no effects.

Types: `CurveError`

Functions: `verify`, `sign`, `sign_numbers`, `public_of`, `raw_public_of`, `is_private_key`, `shared_secret`, `raw_shared_secret`

## Types

### record `CurveError`

```
record CurveError
    message: Text
end
```

A curve y^2 = x^3 - 3x + b modulo the prime p, with the generator G of prime order n.

## Functions

### `verify`

```
function verify(curve: Text, key: Bytes, hash: Text, message: Bytes, signature: Bytes) returns Boolean
```

True if `signature`, in DER, is an ECDSA signature of `message` with the public point `key` on the
curve `curve`, "P-256" or "P-384", and the hash `hash`: "sha256", "sha384" or "sha512".

### `sign`

```
function sign(curve: Text, private: Bytes, hash: Text, message: Bytes, random: Bytes) returns Bytes fails CurveError
```

An ECDSA signature in DER of `message` with the private key `private` (its number d, `size` bytes) on
the curve `curve` ("P-256" or "P-384"), the hash `hash` ("sha256" or "sha384"), and 32 fresh random
bytes, which make the signature hedged: different each time, and still safe if the random bytes are
not. Fails for a curve, hash or key that is not one.

### `sign_numbers`

```
function sign_numbers(curve: Text, private: Bytes, hash: Text, message: Bytes, random: Bytes) returns Bytes fails CurveError
```

The same, as the two numbers r and s, each as many bytes as the curve's, one after the other. They
are the signature, and so public: putting them in DER looks at their bytes. This is the part that
decides nothing by the key, so it does not ask whether the key is a number from 1 to n - 1 as `sign`
does: with 0 it gives a signature that proves nothing.

### `public_of`

```
function public_of(curve: Text, private: Bytes) returns Bytes fails CurveError
```

The public point, 4 then x then y, of a private key: for checking that a key belongs to a certificate,
and for the public half of a key exchange. Fails for a key that is not a number from 1 to n - 1.

### `raw_public_of`

```
function raw_public_of(curve: Text, private: Bytes) returns Bytes fails CurveError
```

`public_of` without asking whether the key is one: the part that decides nothing by the key. With 0
it gives 4 and zeros, which is no point.

### `is_private_key`

```
function is_private_key(curve: Text, private: Bytes) returns Boolean
```

True if `private` can be the secret of a key exchange on `curve`: as many bytes as the curve's, and a
number from 1 to n - 1. Random bytes are out of range about once in 2^32 tries on P-256 and never in
practice on P-384, so the caller takes new ones then. Compares without branching on the bytes.

### `shared_secret`

```
function shared_secret(curve: Text, private: Bytes, public: Bytes) returns Bytes fails CurveError
```

The shared secret of ECDH (SEC 1, section 3.3.1): the x of `private` times the other side's point
`public`, which is 4 then x then y. Fails for a point that is not on the curve, which is how a
key exchange on a curve is attacked, and for a private key that is not a number from 1 to n - 1. The
multiplication is the constant-time one of signing.

### `raw_shared_secret`

```
function raw_shared_secret(curve: Text, private: Bytes, public: Bytes) returns Bytes fails CurveError
```

`shared_secret` without asking whether the private key is one: the part that decides nothing by it.
With 0 it gives zeros.
