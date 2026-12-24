# Module `mldsa`

ML-DSA-65 (FIPS 204): digital signatures that a quantum computer is not known to break. Packages on a
shelf are signed with it.

```
import primer.mldsa

const keys = try mldsa.keys_from_seed(seed)                   // seed: 32 secret random bytes
const signature = try mldsa.sign(keys.private, message: data, random: fresh_32_bytes)
const good = mldsa.verify(keys.public, message: data, signature: signature)
```

A program should use `crypto.new_signing_key`, which makes the random bytes itself. These are the
"pure" signatures of FIPS 204 with an empty context.

Constant time (SECURITY.md): the secret polynomials are only added, multiplied and reduced
with masks. Two things depend on secrets by the design of ML-DSA, as in every implementation: how
often signing starts again (the rejection loop of FIPS 204), and sampling the secret polynomials,
which leaves out some of the bytes of SHAKE.

Its functions use no effects.

Types: `MlDsaError`, `KeyPair`

Functions: `keys_from_seed`, `sign`, `verify`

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

A public key (1952 bytes) and its private key (4032 bytes).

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
