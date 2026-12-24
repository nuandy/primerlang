# Module `gzip`

gzip: bytes packed so that they take less room, and unpacked again.

```
import primer.gzip

const small = gzip.pack(text.to_bytes())
const again = try gzip.unpack(small, limit: 1000000)
```

What `unpack` reads is the format of `.gz` files and of the `gzip` program (RFC 1952, with DEFLATE,
RFC 1951, inside), whoever packed them. It checks the sum at the end, so bytes that were damaged on
the way fail and do not come out wrong. `limit` is the most bytes it gives: a few thousand packed bytes
can unpack to many millions, and a program that unpacks what a stranger sent has to say where to stop.

`pack` gives the same bytes every time for the same data. It packs less tightly than the `gzip`
program does, and what it packs every other program can unpack.

Its functions use no effects.

Types: `GzipError`

Functions: `crc32`, `unpack`, `pack`

## Types

### record `GzipError`

```
record GzipError
    message: Text
end
```

What the functions of this module fail with: `message` says why.

## Functions

### `crc32`

```
function crc32(data: Bytes) returns Integer
```

CRC-32 of `data`: a number that changes when any of the bytes does.

Examples:

```
crc32([]) == 0
crc32("123456789".to_bytes()) == 0xCBF43926
```

### `unpack`

```
function unpack(data: Bytes, limit: Integer) returns Bytes fails GzipError
```

Unpacks what `pack`, the `gzip` program or anything else packed in that format. Fails if it would give
more than `limit` bytes, and if the bytes are not what was packed.

Examples:

```
(unpack(pack("hello hello hello hello".to_bytes()), limit: 100) else []) == "hello hello hello hello".to_bytes()
(unpack(pack([]), limit: 0) else [1]) == []
(unpack(pack("hello hello hello hello".to_bytes()), limit: 10) else []) == []
(unpack([0x1f, 0x8b, 0x08, 0, 0, 0, 0, 0, 0, 0xff, 0x4b, 0x4c, 0x4a, 0x06, 0, 0xc2, 0x41, 0x24, 0x35, 3, 0, 0, 0], limit: 100) else []) == "abc".to_bytes()
(unpack([0x1f, 0x8b, 0x08, 0, 0, 0, 0, 0, 0, 0xff, 0x4b, 0x4c, 0x4a, 0x06, 0, 0xc2, 0x41, 0x24, 0x36, 3, 0, 0, 0], limit: 100) else []) == []
(unpack("not packed".to_bytes(), limit: 100) else []) == []
```

### `pack`

```
function pack(data: Bytes) returns Bytes
```

Packs the bytes. `unpack` gives them back.

Examples:

```
pack([]).length() == 20
pack("aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa".to_bytes()).length() < 30
pack("the same".to_bytes()) == pack("the same".to_bytes())
```
