# Module `aead`

Authenticated encryption with additional data: the building block that protocols such as TLS are
made of. It encrypts, and it proves that nothing was changed: not the encrypted bytes, and not the
additional data, which is sent in the open (a header, say).

```
import primer.aead

const sealed = try aead.chacha20_poly1305_seal(key, nonce: nonce, data: message, extra: header)
const opened = try aead.chacha20_poly1305_open(key, nonce: nonce, sealed: sealed, extra: header)
```

A program should use `crypto.seal` and `crypto.open`, which make the nonce themselves. Here the caller
chooses it, as a protocol must, and a nonce must never be used twice with the same key: whoever sees
two messages sealed with the same key and nonce can read both and forge others.

ChaCha20-Poly1305 is that of RFC 8439: a 32-byte key, a 12-byte nonce, and a 16-byte tag after the
encrypted bytes. With a 256-bit key it is considered safe against quantum computers.
XChaCha20-Poly1305 is the same with a nonce of 24 bytes, which is long enough to be drawn at random
for every message: `crypto.seal` does that.

The functions to call are `chacha20`, the `seal` and `open` pairs and `same`: they look at what
they are given and fail with an `AeadError`. The others are the parts those are made of, and a
module has nothing to hide them with. They check less: `chacha20_block`, `hchacha20`,
`counter_block` and `expanded_key` give no bytes at all for a key, a nonce or a counter of the
wrong size, and `poly1305`, `encrypt_block` and the rest stop the program on a key that is too
short.

Constant time (SECURITY.md): nothing here branches on, or looks up memory with, the key or
the bytes. Only lengths, which are public, decide how often a loop goes round.

Its functions use no effects.

Types: `AeadError`

Functions: `chacha20_block`, `hchacha20`, `chacha20_poly1305_seal`, `chacha20_poly1305_open`, `xchacha20_poly1305_seal`, `xchacha20_poly1305_open`, `same`, `expanded_key`, `counter_block`, `aes_gcm_seal`, `aes_gcm_open`

## Types

### record `AeadError`

```
record AeadError
    message: Text
end
```

What the functions of this module fail with: `message` says why.

## Functions

### `chacha20_block`

```
function chacha20_block(key: Bytes, nonce: Bytes, counter: Integer) returns Bytes
```

The 64 bytes of key stream for one block. `key` is 32 bytes, `nonce` 12, and `counter` from 0 to
2^32 - 1. For anything else it gives no bytes at all, and never the block of another counter: block 0
is the one the key of Poly1305 comes from.

### `hchacha20`

```
function hchacha20(key: Bytes, nonce: Bytes) returns Bytes
```

HChaCha20 (draft-irtf-cfrg-xchacha, section 2.2): a key of 32 bytes made from a key and the first
16 bytes of a long nonce. No bytes at all when `key` is not 32 bytes or `nonce` not 16.

### `chacha20_poly1305_seal`

```
function chacha20_poly1305_seal(key: Bytes, nonce: Bytes, data: Bytes, extra: Bytes) returns Bytes fails AeadError
```

`data` encrypted, followed by the 16-byte tag that proves it and `extra` unchanged. Fails when the key
is not 32 bytes or the nonce not 12, or `data` is over 256 GB.

### `chacha20_poly1305_open`

```
function chacha20_poly1305_open(key: Bytes, nonce: Bytes, sealed: Bytes, extra: Bytes) returns Bytes fails AeadError
```

What `chacha20_poly1305_seal` was given as `data`. Fails, and gives back nothing of it, when the tag
does not match: the sealed bytes or `extra` were changed, or the key or the nonce is another.

### `xchacha20_poly1305_seal`

```
function xchacha20_poly1305_seal(key: Bytes, nonce: Bytes, data: Bytes, extra: Bytes) returns Bytes fails AeadError
```

`data` encrypted with XChaCha20-Poly1305, followed by the 16-byte tag that proves it and `extra`
unchanged. The key is 32 bytes and the nonce 24: long enough that a random one for every message never
comes twice in practice. Fails when a length is wrong.

### `xchacha20_poly1305_open`

```
function xchacha20_poly1305_open(key: Bytes, nonce: Bytes, sealed: Bytes, extra: Bytes) returns Bytes fails AeadError
```

What `xchacha20_poly1305_seal` was given as `data`. Fails, and gives back nothing of it, when the tag
does not match.

### `same`

```
function same(a: Bytes, b: Bytes) returns Boolean
```

True if `a` and `b` hold the same bytes, in a time that depends only on their lengths: every byte is
looked at, whatever the first difference is. For tags, digests and other secrets.

Examples:

```
same([1, 2, 3], b: [1, 2, 3])
not same([1, 2, 3], b: [1, 2, 4])
not same([1, 2], b: [1, 2, 3])
```

### `expanded_key`

```
function expanded_key(key: Bytes) returns Bytes
```

The round keys of AES-128 or AES-256: 16 bytes for each of 11 or 15 rounds, one after the other. No
bytes at all for a key that is not 16 or 32 bytes: AES-192 is not here.

### `counter_block`

```
function counter_block(nonce: Bytes, count: Integer) returns Bytes
```

The counter block for block `count` of a message: the nonce of 12 bytes, then the count as 4 bytes.
No bytes at all for a count that does not fit in them, or another nonce: never the block of
another count.

### `aes_gcm_seal`

```
function aes_gcm_seal(key: Bytes, nonce: Bytes, data: Bytes, extra: Bytes) returns Bytes fails AeadError
```

`data` encrypted with AES-GCM, followed by the 16-byte tag that proves it and `extra` unchanged. The key
is 16 bytes for AES-128 or 32 for AES-256, and the nonce 12. A program should use `crypto.seal`.

### `aes_gcm_open`

```
function aes_gcm_open(key: Bytes, nonce: Bytes, sealed: Bytes, extra: Bytes) returns Bytes fails AeadError
```

What `aes_gcm_seal` was given as `data`. Fails, and gives back nothing of it, when the tag does not
match: the sealed bytes or `extra` were changed, or the key or the nonce is another.
