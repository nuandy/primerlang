# Module `toml`

TOML 1.0 configuration parser and writer.

```
import primer.toml

const doc = try toml.parse('[server]\nhost = "127.0.0.1"\nport = 8080\n')
const host = doc.at_path("server.host").as_text() else ""
const port = doc.at_path("server.port").as_integer() else 0
console.print(toml.write(doc))
```

Nothing here touches the outside world.

Its functions use no effects.

Types: `Value`, `TomlError`

Functions: `parse`, `write`

## Types

### variant `Value`

```
variant Value
    boolean(value: Boolean)
    integer(value: Integer)
    float(value: Float)
    text(value: Text)
    list(items: List<Value>)
    table(fields: Map<Text, Value>)
end
```

#### `get`

```
function get(self: Value?, name: Text) returns Value?
```

#### `item`

```
function item(self: Value?, index: Integer) returns Value?
```

#### `at_path`

```
function at_path(self: Value?, path: Text) returns Value?
```

Navigates a dot-separated path of table keys and list indices, such as `"server.ports.0"`.

#### `as_text`

```
function as_text(self: Value?) returns Text?
```

#### `as_integer`

```
function as_integer(self: Value?) returns Integer?
```

#### `as_float`

```
function as_float(self: Value?) returns Float?
```

#### `as_boolean`

```
function as_boolean(self: Value?) returns Boolean?
```

#### `items`

```
function items(self: Value?) returns List<Value>
```

#### `fields`

```
function fields(self: Value?) returns Map<Text, Value>
```

### record `TomlError`

```
record TomlError
    message: Text
end
```

## Functions

### `parse`

```
function parse(text: Text) returns Value fails TomlError
```

Parses TOML text into a `Value.table`.

### `write`

```
function write(value: Value) returns Text
```

Formats a `Value.table` as TOML text.
