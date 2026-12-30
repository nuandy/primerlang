# Module `mldsa`

ML-DSA-65 and ML-DSA-87 (FIPS 204): digital signatures that a quantum computer is not known to break.
Packages on a shelf are signed with ML-DSA-65.

```
import primer.mldsa

const keys = try mldsa.keys_from_seed(seed)                   // seed: 32 secret random bytes
const signature = try mldsa.sign(keys.private, message: data, random: fresh_32_bytes)
const good = mldsa.verify(keys.public, message: data, signature: signature)
```

`keys_from_seed_87`, `sign_87` and `verify_87` do the same with ML-DSA-87, the strongest set of FIPS
204 (security category 5, where ML-DSA-65 is 3), whose keys and signatures are larger. A program should
use `crypto.new_signing_key`, which makes the random bytes itself. These are the "pure" signatures of
FIPS 204 with an empty context.

Constant time (SECURITY.md): the secret polynomials are only added, multiplied and reduced
with masks. Two things depend on secrets by the design of ML-DSA, as in every implementation: how
often signing starts again (the rejection loop of FIPS 204), and sampling the secret polynomials,
which leaves out some of the bytes of SHAKE.

Its functions use no effects.

Types: `MlDsaError`, `KeyPair`

Functions: `keys_from_seed`, `sign`, `verify`, `keys_from_seed_87`, `sign_87`, `verify_87`

## Types

### record `MlDsaError`

```
record MlDsaError
    message: Text
end
```

What the functions of this module fail with: `message` says why.

### secret record `KeyPair`

```
secret record KeyPair
    public: Bytes
    private: Bytes
end
```

A public key and its private key: 1952 and 4032 bytes with ML-DSA-65, 2592 and 4896 with ML-DSA-87.

## Functions

### `keys_from_seed`

```
function keys_from_seed(seed: Bytes) returns KeyPair fails MlDsaError
```

A key pair from a seed of 32 secret bytes (ML-DSA.KeyGen_internal).

### `sign`

```
function sign(private: Bytes, message: Bytes, random: Bytes) returns Bytes fails MlDsaError
```

The signature of `message` (3309 bytes), with 32 fresh random bytes, or 32 zeros for the deterministic
form of FIPS 204. Fails when the private key is not 4032 bytes, or holds a number that no key has.

### `verify`

```
function verify(public: Bytes, message: Bytes, signature: Bytes) returns Boolean
```

True if `signature` is a signature of `message` by the private key of `public`. False for anything
that is not, also when a length is wrong: a check of a signature has only those two answers.

### `keys_from_seed_87`

```
function keys_from_seed_87(seed: Bytes) returns KeyPair fails MlDsaError
```

A key pair of ML-DSA-87 from a seed of 32 secret bytes: a public key of 2592 bytes and a private key
of 4896 bytes.

### `sign_87`

```
function sign_87(private: Bytes, message: Bytes, random: Bytes) returns Bytes fails MlDsaError
```

The signature of `message` with ML-DSA-87 (4627 bytes), with 32 fresh random bytes, or 32 zeros for
the deterministic form. Fails when the private key is not 4896 bytes, or holds a number that no key
has.

### `verify_87`

```
function verify_87(public: Bytes, message: Bytes, signature: Bytes) returns Boolean
```

True if `signature` is an ML-DSA-87 signature of `message` by the private key of `public`. False for
anything that is not, also when a length is wrong.
