# Module `rsa`

Checking RSA signatures (RFC 8017): what most certificates on the web are still signed with. Only
checking: Primer does not sign with RSA, which a quantum computer would break.

```
import primer.rsa

const good = rsa.verify_pkcs1(key, hash: "sha256", message: data, signature: signature)
const also = rsa.verify_pss(key, hash: "sha256", message: data, signature: signature)
```

`key` is a public key: its modulus and its exponent, as big-endian bytes. Every number here is
public, so nothing needs to be in constant time.

Its functions use no effects.

Types: `PublicKey`

Functions: `verify_pkcs1`, `verify_pss`

## Types

### record `PublicKey`

```
record PublicKey
    modulus: Bytes
    exponent: Bytes
end
```

An RSA public key: its two numbers, the highest byte first.

## Functions

### `verify_pkcs1`

```
function verify_pkcs1(key: PublicKey, hash: Text, message: Bytes, signature: Bytes) returns Boolean
```

True if `signature` is an RSASSA-PKCS1-v1_5 signature of `message` with `key` and the hash `hash`.
The whole block is built as it should be and compared, rather than taken apart, so that nothing in it
is read loosely.

### `verify_pss`

```
function verify_pss(key: PublicKey, hash: Text, message: Bytes, signature: Bytes) returns Boolean
```

True if `signature` is an RSASSA-PSS signature of `message` with `key`, the hash `hash` for the
message and for MGF1, and a salt as long as the hash, which TLS 1.3 requires and certificates use.
