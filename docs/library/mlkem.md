# Module `mlkem`

ML-KEM-768 and ML-KEM-1024 (FIPS 203): key exchange that a quantum computer is not known to break.
TLS uses ML-KEM-768 together with X25519 (X25519MLKEM768), so that a connection stays safe if either
one is broken.

```
import primer.mlkem

const keys = try mlkem.keys_from_seed(seed)         // seed: 64 secret random bytes
const sent = try mlkem.encapsulate_with(keys.public, message: random_32_bytes)
// sent.ciphertext goes to the owner of the keys, and both sides then have sent.secret:
const secret = try mlkem.decapsulate(keys.private, ciphertext: sent.ciphertext)
```

ML-KEM-1024 is the same with `_1024` at the end of each name: `keys_from_seed_1024`,
`encapsulate_with_1024` and `decapsulate_1024`. Its keys and ciphertexts are larger, and it has a
larger margin against attacks (category 5 of NIST, where ML-KEM-768 is in category 3). A key of one
set is refused by the functions of the other.

A program should use `crypto.new_exchange_keys`, which makes the random bytes itself and adds X25519.

Constant time (SECURITY.md): what is secret (the private key, the message, the noise) is
only added, multiplied and reduced with masks, never compared or used as an index. Sampling the
matrix rejects some bytes, with a branch, but those come from the public seed.

Its functions use no effects.

Types: `MlKemError`, `KeyPair`, `Encapsulated`

Functions: `reduced`, `pke_keys_from`, `keys_from_seed`, `encapsulate_with`, `decapsulate`, `keys_from_seed_1024`, `encapsulate_with_1024`, `decapsulate_1024`

## Types

### record `MlKemError`

```
record MlKemError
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

An encapsulation key (public) and its decapsulation key (secret): 1184 and 2400 bytes for ML-KEM-768,
1568 and 3168 bytes for ML-KEM-1024.

### secret record `Encapsulated`

```
secret record Encapsulated
    secret: Bytes
    ciphertext: Bytes
end
```

What encapsulation gives: the shared secret (32 bytes) and the ciphertext to send (1088 bytes for
ML-KEM-768, 1568 for ML-KEM-1024).

## Functions

### `reduced`

```
function reduced(x: UInt64) returns UInt64
```

x modulo q, for x below 2^35, with no branch: Barrett's reduction, then q taken off with a mask.
From about 2^35.7 the estimate is too far off and the answer is wrong. Nothing here gives it more
than the product of two numbers below q, which is under 2^24.

### `pke_keys_from`

```
function pke_keys_from(rho: Bytes, sigma: Bytes) returns KeyPair
```

The same from the two seeds that d gives: rho, which is public (it is part of the public key), and
sigma, which is secret. For ML-KEM-768.

### `keys_from_seed`

```
function keys_from_seed(seed: Bytes) returns KeyPair fails MlKemError
```

The key pair from a seed of 64 secret bytes: d and then z, as FIPS 203 keeps a private key.

### `encapsulate_with`

```
function encapsulate_with(public: Bytes, message: Bytes) returns Encapsulated fails MlKemError
```

A shared secret and the ciphertext that carries it to the owner of `public`, from 32 secret random
bytes. Fails when the key is not one.

### `decapsulate`

```
function decapsulate(private: Bytes, ciphertext: Bytes) returns Bytes fails MlKemError
```

The shared secret in a ciphertext. A ciphertext that was changed gives another secret, made from the
private key and the ciphertext, and not a failure, so that nobody learns whether it was accepted
("implicit rejection"). Fails only for lengths that are wrong, or a private key that does not hold
the hash of its own public key.

### `keys_from_seed_1024`

```
function keys_from_seed_1024(seed: Bytes) returns KeyPair fails MlKemError
```

The same as `keys_from_seed`, for ML-KEM-1024: an encapsulation key of 1568 bytes and a decapsulation
key of 3168 bytes.

### `encapsulate_with_1024`

```
function encapsulate_with_1024(public: Bytes, message: Bytes) returns Encapsulated fails MlKemError
```

The same as `encapsulate_with`, for an ML-KEM-1024 key: the ciphertext is 1568 bytes.

### `decapsulate_1024`

```
function decapsulate_1024(private: Bytes, ciphertext: Bytes) returns Bytes fails MlKemError
```

The same as `decapsulate`, with an ML-KEM-1024 key and ciphertext.
