# Module `encoding`

Bytes written as text, in base 16 and in base 64.

```
import primer.encoding

encoding.to_hex(data)            // "4869"
encoding.to_base64(data)         // "SGk="
```

Its functions use no effects.

Functions: `to_hex`, `from_hex`, `to_base64`, `from_base64`, `to_base64url`, `from_base64url`

## Functions

### `to_hex`

```
function to_hex(data: Bytes) returns Text
```

The bytes in base 16: two digits for each byte, with the letters a to f in lower case.

Examples:

```
to_hex([72, 105, 255]) == "4869ff"
to_hex([]) == ""
```

### `from_hex`

```
function from_hex(text: Text) returns Bytes fails ConversionError
```

The bytes that a text in base 16 stands for. Letters may be in either case.

Examples:

```
(from_hex("4869FF") else []) == [72, 105, 255]
(from_hex("486") else [0]) == [0]
```

### `to_base64`

```
function to_base64(data: Bytes) returns Text
```

The bytes in base 64: four characters for every three bytes, with `=` to fill the last four.
This is the usual form, with `+` and `/`.

Examples:

```
to_base64([72, 105]) == "SGk="
to_base64([72, 105, 33]) == "SGkh"
to_base64([]) == ""
```

### `from_base64`

```
function from_base64(text: Text) returns Bytes fails ConversionError
```

The bytes that a text in base 64 stands for. The text must be complete, with its `=` signs, and
have nothing else in it: no spaces and no line ends.

Examples:

```
(from_base64("SGk=") else []) == [72, 105]
(from_base64("SGkh") else []) == [72, 105, 33]
(from_base64("SGk") else [0]) == [0]
```

### `to_base64url`

```
function to_base64url(data: Bytes) returns Text
```

URL-safe Base64 without `=` padding (RFC 4648 §5, using `-` and `_`), as used by JWT, OAuth2, and PKCE.

Examples:

```
to_base64url([72, 105]) == "SGk"
to_base64url([251, 255, 191]) == "-_-_"
to_base64url([]) == ""
```

### `from_base64url`

```
function from_base64url(text: Text) returns Bytes fails ConversionError
```

Decodes URL-safe Base64 (RFC 4648 §5, using `-` and `_`), with or without `=` padding.

Examples:

```
(from_base64url("SGk") else []) == [72, 105]
(from_base64url("-_-_") else []) == [251, 255, 191]
(from_base64url("SGk=") else []) == [72, 105]
(from_base64url("A") else [0]) == [0]
```
