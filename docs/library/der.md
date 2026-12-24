# Module `der`

Reading DER (ITU-T X.690): the strict form of ASN.1 that certificates are written in.

```
import primer.der

const top = try der.read(data, at: 0)          // the element at 0: its tag, and where its content is
const items = try der.children(data, of: top)  // the elements inside a SEQUENCE or a SET
```

Strict: a length has to be written in its shortest form, and an element has to fit inside the one
around it. Anything else fails, rather than being read in some way that another reader would not.

Its functions use no effects.

Types: `DerError`, `Element`

Functions: `read_within`, `read`, `children`, `content`, `whole`, `expect`, `small_integer`, `positive_integer`, `whole_bits`, `boolean`

## Types

### record `DerError`

```
record DerError
    message: Text
end
```

What the functions of this module fail with: `message` says why.

### record `Element`

```
record Element
    tag: Integer
    at: Integer
    start: Integer
    length: Integer
    after: Integer
end
```

One element: its tag (one byte; tags of more than one byte are refused), where it begins, where its
content begins, how long the content is, and where the element ends.

## Functions

### `read_within`

```
function read_within(data: Bytes, at: Integer, limit: Integer) returns Element fails DerError
```

The element that begins at `at`, which has to end by `limit`.

### `read`

```
function read(data: Bytes, at: Integer) returns Element fails DerError
```

The element that begins at `at`, which has to end by the end of `data`.

### `children`

```
function children(data: Bytes, of: Element) returns List<Element> fails DerError
```

The elements inside `of`, one after another, which have to fill it exactly.

### `content`

```
function content(data: Bytes, of: Element) returns Bytes
```

The content of an element.

### `whole`

```
function whole(data: Bytes, of: Element) returns Bytes
```

The whole element, tag and length too.

### `expect`

```
function expect(data: Bytes, of: Element, tag: Integer, what: Text) returns List<Element> fails DerError
```

The elements inside `of` when it has `tag`, and fails when it has another.

### `small_integer`

```
function small_integer(data: Bytes, of: Element) returns Integer fails DerError
```

An INTEGER that is not negative and fits in an Integer, as BOOLEANs and small counts are.

### `positive_integer`

```
function positive_integer(data: Bytes, of: Element) returns Bytes fails DerError
```

The bytes of a positive INTEGER without the zero in front that keeps it positive.

### `whole_bits`

```
function whole_bits(data: Bytes, of: Element) returns Bytes fails DerError
```

The bits of a BIT STRING that has no unused bits, as bytes.

### `boolean`

```
function boolean(data: Bytes, of: Element) returns Boolean fails DerError
```

A BOOLEAN: in DER, 0xFF for true and 0 for false.
