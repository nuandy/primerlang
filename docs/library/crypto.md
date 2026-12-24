# Module `crypto`

Cryptography: hashes, keys made from other keys, authenticated encryption, a post-quantum key exchange
(X25519MLKEM768) and signatures (ML-DSA-65), passwords (Argon2id), and tokens.

```
import primer.crypto

const digest = crypto.sha256("hello".to_bytes())        // 32 bytes
const signed = crypto.hmac_sha256(key, data: request)  // 32 bytes only the key can make
const sealed = try crypto.seal(message, key: key)      // encrypted, and proof that it was not changed
const opened = try crypto.open(sealed, key: key)
const stored = crypto.hash_password(password)           // Argon2id, as text to keep
const good = try crypto.check_password(attempt, hash: stored)
const token = crypto.new_token()                        // for a session or a link
```

It is written in Primer, but for the compression of SHA-256 in a program for a Mac with Apple's
processors, which their own instructions do. SECURITY.md says how it was checked.

Its functions use `random`.

Types: `CryptoError`, `SecretKey`, `ExchangeKeys`, `Exchanged`, `SigningKey`

Functions: `sha256`, `hmac_sha256`, `hmac_sha512`, `hash_with`, `hash_of`, `hmac`, `hmac_with`, `same`, `hkdf_extract`, `hkdf_expand`, `new_secret_key`, `secret_key_from`, `seal`, `open`, `sha512`, `sha384`, `sha3_256`, `sha3_512`, `shake128`, `shake256`, `new_exchange_keys`, `exchange_with`, `new_signing_key`, `verify`, `hash_password`, `check_password`, `new_token`, `new_uuid`

## Types

### record `CryptoError`

```
record CryptoError
    message: Text
end
```

What the functions of this module fail with: `message` says why.

### secret record `SecretKey`

```
secret record SecretKey
    bytes: Bytes
end
```

A key for `seal` and `open`: 32 bytes. Keep it secret, and make it with `new_secret_key`, or from
other key material with `hkdf_expand`.

### secret record `ExchangeKeys`

```
secret record ExchangeKeys
    public: Bytes
    private: Bytes
end
```

Keys for one exchange: `public` (1216 bytes) goes to the other side, `private` is kept.

#### `receive`

```
function receive(self: ExchangeKeys, reply: Bytes) returns SecretKey fails CryptoError
```

The key that the other side made with `exchange_with`, from its reply. A reply that was changed on
the way gives a key that matches nothing, so the first message sealed with it does not open: every
byte of the reply and of the public key goes into the key. Nothing here says who the other side is:
for that, the public key or the reply has to be signed, or come over a channel that is trusted.

### record `Exchanged`

```
record Exchanged
    secret: SecretKey
    reply: Bytes
end
```

What `exchange_with` gives: the key, and the reply (1120 bytes) to send to the owner of the keys.

### secret record `SigningKey`

```
secret record SigningKey
    public: Bytes
    private: Bytes
end
```

A key for signing: `public` (1952 bytes) is given to whoever checks, `private` (4032 bytes) is kept.

#### `sign`

```
function sign(self: SigningKey, message: Bytes) returns Bytes fails CryptoError
    uses random
```

The signature of `message`, with fresh random bytes, so that signing the same message twice gives two
different signatures, both good (the "hedged" form of FIPS 204). Fails when the private key is not
one: a key that `new_signing_key` made always signs.

## Functions

### `sha256`

```
function sha256(data: Bytes) returns Bytes
```

The SHA-256 hash of `data`: 32 bytes that change completely when any bit of `data` changes.
The names of the steps are those of the standard that defines it, FIPS 180-4.

Examples:

```
sha256([]).length() == 32
sha256("abc".to_bytes()).slice(0, length: 4) == [0xba, 0x78, 0x16, 0xbf]
```

### `hmac_sha256`

```
function hmac_sha256(key: Bytes, data: Bytes) returns Bytes
```

The HMAC-SHA256 of `data` with `key` (RFC 2104): 32 bytes that only someone who has the key can make,
for signing tokens and requests. A key longer than 64 bytes is hashed first, as the standard says.

Examples:

```
hmac_sha256("key".to_bytes(), data: "The quick brown fox jumps over the lazy dog".to_bytes()).slice(0, length: 4) == [0xf7, 0xbc, 0x83, 0xf4]
```

### `hmac_sha512`

```
function hmac_sha512(key: Bytes, data: Bytes) returns Bytes
```

The HMAC-SHA512 of `data` with `key`: 64 bytes.

Examples:

```
hmac_sha512("key".to_bytes(), data: "The quick brown fox jumps over the lazy dog".to_bytes()).slice(0, length: 4) == [0xb4, 0x2a, 0xf0, 0x90]
```

### `hash_with`

```
function hash_with(bits: Integer, data: Bytes) returns Bytes
```

The SHA-2 hash of `bits` bits of `data`: 384 and 512 are those, anything else is SHA-256.

### `hash_of`

```
function hash_of(name: Text, data: Bytes) returns Bytes fails CryptoError
```

The hash `name` of `data`: "sha256", "sha384" or "sha512". Fails for another name.

### `hmac`

```
function hmac(name: Text, key: Bytes, data: Bytes) returns Bytes fails CryptoError
```

HMAC (RFC 2104) with the hash `name`: "sha256", "sha384" or "sha512". A key longer than a block of
the hash is hashed first, as the standard says. Fails for another name.

### `hmac_with`

```
function hmac_with(bits: Integer, key: Bytes, data: Bytes) returns Bytes
```

HMAC with the SHA-2 hash of `bits` bits, as `hash_with` reads them.

### `same`

```
function same(a: Bytes, b: Bytes) returns Boolean
```

True if `a` and `b` hold the same bytes, in a time that depends only on their lengths. Compare a
digest or a tag with this and not with `==`, which stops at the first difference and so tells someone
who measures the time how much of a forged digest was right.

Examples:

```
same([1, 2, 3], b: [1, 2, 3])
not same([1, 2, 3], b: [1, 2, 4])
```

### `hkdf_extract`

```
function hkdf_extract(salt: Bytes, material: Bytes) returns Bytes
```

HKDF (RFC 5869) with SHA-256, the first half: a key of 32 bytes made from `material`, which may be
uneven (a shared secret from a key exchange), and a `salt`, which may be empty.

### `hkdf_expand`

```
function hkdf_expand(key: Bytes, info: Bytes, length: Integer) returns Bytes fails CryptoError
```

HKDF with SHA-256, the second half: `length` bytes of keys made from a key that `hkdf_extract` made,
different for each `info`. At most 8160 bytes, which the standard allows: more fails.

### `new_secret_key`

```
function new_secret_key() returns SecretKey
    uses random
```

A new key, from the system's secure random bytes.

### `secret_key_from`

```
function secret_key_from(bytes: Bytes) returns SecretKey fails CryptoError
```

A key from 32 bytes that were kept, or made with `hkdf_expand`. Fails for any other length.

### `seal`

```
function seal(message: Bytes, key: SecretKey) returns Bytes fails CryptoError
    uses random
```

`message` encrypted with XChaCha20-Poly1305, with a new random nonce of 24 bytes in front: 40 bytes
longer than `message`. Sealing the same message twice gives different bytes, and `open` notices any
change. The nonce is long enough that one key can seal as many messages as a program will ever have:
with the 12 bytes of plain ChaCha20-Poly1305 two would be likely to meet after some 2^32 messages,
and two messages with one nonce can be read and forged.

### `open`

```
function open(sealed: Bytes, key: SecretKey) returns Bytes fails CryptoError
```

What `seal` was given. Fails when the bytes were changed, or sealed with another key, and then gives
back nothing of them.

### `sha512`

```
function sha512(data: Bytes) returns Bytes
```

The SHA-512 hash of `data`: 64 bytes.

Examples:

```
sha512("abc".to_bytes()).slice(0, length: 4) == [0xdd, 0xaf, 0x35, 0xa1]
```

### `sha384`

```
function sha384(data: Bytes) returns Bytes
```

The SHA-384 hash of `data`: 48 bytes. It is SHA-512 with other starting values, cut short.

Examples:

```
sha384("abc".to_bytes()).slice(0, length: 4) == [0xcb, 0x00, 0x75, 0x3f]
```

### `sha3_256`

```
function sha3_256(data: Bytes) returns Bytes
```

The SHA3-256 hash of `data`: 32 bytes.

Examples:

```
sha3_256([]).slice(0, length: 4) == [0xa7, 0xff, 0xc6, 0xf8]
```

### `sha3_512`

```
function sha3_512(data: Bytes) returns Bytes
```

The SHA3-512 hash of `data`: 64 bytes.

Examples:

```
sha3_512([]).slice(0, length: 4) == [0xa6, 0x9f, 0x73, 0xcc]
```

### `shake128`

```
function shake128(data: Bytes, length: Integer) returns Bytes
```

SHAKE128: as many bytes from `data` as are asked for, each `length` a longer run of the same bytes.

Examples:

```
shake128([], length: 4) == [0x7f, 0x9c, 0x2b, 0xa4]
```

### `shake256`

```
function shake256(data: Bytes, length: Integer) returns Bytes
```

SHAKE256: the same with a larger security margin.

Examples:

```
shake256([], length: 4) == [0x46, 0xb9, 0xdd, 0x2b]
```

### `new_exchange_keys`

```
function new_exchange_keys() returns ExchangeKeys
    uses random
```

New keys for an exchange, from the system's secure random bytes.

### `exchange_with`

```
function exchange_with(public: Bytes) returns Exchanged fails CryptoError
    uses random
```

The other side of an exchange: a key shared with the owner of `public`, and the reply that lets it
make the same key. Fails when `public` is not a public key of `new_exchange_keys`.

### `new_signing_key`

```
function new_signing_key() returns SigningKey
    uses random
```

A new key for signing, from the system's secure random bytes.

### `verify`

```
function verify(message: Bytes, signature: Bytes, key: Bytes) returns Boolean
```

True if `signature` is a signature of `message` by the private key whose public key is `key`.

### `hash_password`

```
function hash_password(password: Text) returns Text
    uses random
```

`password` hashed with Argon2id and a new random salt of 16 bytes, as text to store. Hashing the
same password twice gives two different texts, and `check_password` accepts both.

### `check_password`

```
function check_password(password: Text, hash: Text) returns Boolean fails CryptoError
```

True if `password` is the one that `hash` was made from, by `hash_password` or by another
implementation of Argon2id that writes the same form. The costs and the salt are read from `hash`,
so a text made with other costs is still checked. The two hashes are compared in constant time.
Fails when `hash` is not such a text, and when it asks for more than a check may cost: more than
1 GiB of memory, more than 4 GiB times passes of work (`most_password_work`), more than 255 lanes,
or a hash of under 16 or over 512 bytes. A stored text is not believed about its costs: whoever can
change one, in a database or a list of users from elsewhere, could otherwise stop a server at the
next login.

Examples:

```
(check_password("password", hash: "$argon2id$v=19$m=64,t=1,p=1$c29tZXNhbHQ$cpx6VEQbwTVZvcpxNIxOVUWZ5xnAipUmAe1cg2GMG70") else false)
not (check_password("passwore", hash: "$argon2id$v=19$m=64,t=1,p=1$c29tZXNhbHQ$cpx6VEQbwTVZvcpxNIxOVUWZ5xnAipUmAe1cg2GMG70") else true)
```

### `new_token`

```
function new_token() returns Text
    uses random
```

A new token that cannot be guessed, as text that fits in an address, a cookie or a file name: 32
random bytes in base 64 for addresses (RFC 4648, `-` and `_`, no `=`), 43 characters. For sessions,
links that reset a password, keys for an API.

### `new_uuid`

```
function new_uuid() returns Text
    uses random
```

A new random UUID (version 4 of RFC 9562): 122 random bits, as 36 characters such as
`f47ac10b-58cc-4372-a567-0e02b2c3d479`. For names that must not collide. It is not meant to be secret:
for that, `new_token`.
