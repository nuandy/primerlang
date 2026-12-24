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

What a TOML document can hold.

#### `get`

```
function get(self: Value?, name: Text) returns Value?
```

What a table has under this name, or `nothing` if it has no such name or this is not a table.

#### `item`

```
function item(self: Value?, index: Integer) returns Value?
```

The item at this place of a list, from 0, or `nothing` if there is none or this is not a list.

#### `at_path`

```
function at_path(self: Value?, path: Text) returns Value?
```

Navigates a dot-separated path of table keys and list indices, such as `"server.ports.0"`.

#### `as_text`

```
function as_text(self: Value?) returns Text?
```

The text that a value is, or `nothing` if it is absent or something else.

#### `as_integer`

```
function as_integer(self: Value?) returns Integer?
```

The whole number that a value is, or `nothing`.

#### `as_float`

```
function as_float(self: Value?) returns Float?
```

The number that a value is, a whole one too, or `nothing`.

#### `as_boolean`

```
function as_boolean(self: Value?) returns Boolean?
```

The `true` or `false` that a value is, or `nothing`.

#### `items`

```
function items(self: Value?) returns List<Value>
```

The items of a list, or an empty list if this is not one.

#### `fields`

```
function fields(self: Value?) returns Map<Text, Value>
```

The names and values of a table, or an empty map if this is not one.

### record `TomlError`

```
record TomlError
    message: Text
end
```

What `parse` fails with when a text is not TOML: `message` says where and why.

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
