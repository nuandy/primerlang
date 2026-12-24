# Module `mlkem`

ML-KEM-768 (FIPS 203): key exchange that a quantum computer is not known to break. TLS uses it
together with X25519 (X25519MLKEM768), so that a connection stays safe if either one is broken.

```
import primer.mlkem

const keys = try mlkem.keys_from_seed(seed)         // seed: 64 secret random bytes
const sent = try mlkem.encapsulate_with(keys.public, message: random_32_bytes)
// sent.ciphertext goes to the owner of the keys, and both sides then have sent.secret:
const secret = try mlkem.decapsulate(keys.private, ciphertext: sent.ciphertext)
```

A program should use `crypto.new_exchange_keys`, which makes the random bytes itself and adds X25519.

Constant time (SECURITY.md): what is secret (the private key, the message, the noise) is
only added, multiplied and reduced with masks, never compared or used as an index. Sampling the
matrix rejects some bytes, with a branch, but those come from the public seed.

Its functions use no effects.

Types: `MlKemError`, `KeyPair`, `Encapsulated`

Functions: `reduced`, `pke_keys_from`, `keys_from_seed`, `encapsulate_with`, `decapsulate`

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

An encapsulation key (1184 bytes, public) and its decapsulation key (2400 bytes, secret).

### secret record `Encapsulated`

```
secret record Encapsulated
    secret: Bytes
    ciphertext: Bytes
end
```

What encapsulation gives: the shared secret (32 bytes) and the ciphertext to send (1088 bytes).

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
sigma, which is secret.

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
