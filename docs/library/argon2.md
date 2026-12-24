# Module `argon2`

Argon2id (RFC 9106): hashing a password so that guessing it costs memory as well as time, and the
BLAKE2b hash (RFC 7693) it is built on.

```
import primer.argon2

const tag = try argon2.argon2id(password, salt: salt, passes: 2, memory: 19456, lanes: 1, length: 32, secret: [], extra: [])
const digest = try argon2.blake2b("abc".to_bytes(), length: 64)
```

A program uses `crypto.hash_password` and `crypto.check_password`, which choose the salt and the
costs and write the result as text. `memory` is in KiB, which is also the number of 1 KiB blocks.

Constant time (SECURITY.md): BLAKE2b and the mixing of blocks only add, multiply, shift and
xor. Argon2id picks the blocks it reads from values that do not depend on the password for the first
half of the first pass, and from the blocks themselves after that, by its design: the first half
keeps an attacker who can watch the memory from learning about the password, and the rest makes
guessing with less memory costly.

Its functions use no effects.

Types: `Argon2Error`

Functions: `blake2b`, `long_hash`, `argon2id`

## Types

### record `Argon2Error`

```
record Argon2Error
    message: Text
end
```

What the functions of this module fail with: `message` says why.

## Functions

### `blake2b`

```
function blake2b(data: Bytes, length: Integer) returns Bytes fails Argon2Error
```

The BLAKE2b hash of `data`, without a key: `length` bytes, from 1 to 64.

Examples:

```
(blake2b("abc".to_bytes(), length: 64) else []).slice(0, length: 4) == [0xba, 0x80, 0xa5, 0x3f]
(blake2b([], length: 32) else []).slice(0, length: 4) == [0x0e, 0x57, 0x51, 0xc0]
```

### `long_hash`

```
function long_hash(data: Bytes, length: Integer) returns Bytes
```

H' of RFC 9106: a hash of any length, from BLAKE2b.

### `argon2id`

```
function argon2id(password: Bytes, salt: Bytes, passes: Integer, memory: Integer, lanes: Integer, length: Integer, secret: Bytes, extra: Bytes) returns Bytes fails Argon2Error
```

The Argon2id tag of `password`: `length` bytes, from 4 up. `salt` is at least 8 bytes, `passes` at
least 1, `lanes` from 1 to 16777215, and `memory` at least 8 KiB per lane. `secret` and `extra` are
the key K and the associated data X of RFC 9106, usually empty.
