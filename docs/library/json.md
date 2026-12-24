# Module `json`

JSON: reading it into a value that can be taken apart, and writing such a value as text.

```
import primer.json

const order = try json.parse('{"id": 7, "items": ["tea", "milk"]}')
const id = order.get("id").as_integer() else 0
console.print(json.write(order))
```

Its functions use no effects.

Types: `Value`, `JsonError`

Functions: `merge`, `of_text`, `of_integer`, `of_float`, `of_boolean`, `of_list`, `of_object`, `write`, `write_lines`, `parse`

## Types

### variant `Value`

```
variant Value
    null
    boolean(value: Boolean)
    integer(value: Integer)  // a number written with no fraction, that fits an Integer
    float(value: Float)      // any other number
    text(value: Text)
    list(items: List<Value>)
    object(fields: Map<Text, Value>)
end
```

One value of JSON. An object keeps its fields in the order they were written.

#### `get`

```
function get(self: Value?, name: Text) returns Value?
```

The field of an object with this name. `nothing` if there is no such field, or this is not an object.
It can be asked of a value that may be absent, so `order.get("buyer").get("name")` needs no checks
in between.

Examples:

```
(parse('{"a": {"b": 2}}') else Value.null).get("a").get("b").as_integer() == 2
(parse('{"a": 1}') else Value.null).get("b").get("c").is_absent()
```

#### `item`

```
function item(self: Value?, index: Integer) returns Value?
```

The item of a list at this position, counting from 0. `nothing` if there is none, or this is not a list.

Examples:

```
(parse("[10, 20]") else Value.null).item(1).as_integer() == 20
(parse("[10, 20]") else Value.null).item(2).is_absent()
```

#### `is_absent`

```
function is_absent(self: Value?) returns Boolean
```

True if there is no value here: a field that an object does not have, or JSON's own `null`.

#### `as_text`

```
function as_text(self: Value?) returns Text?
```

The text that a value is, or `nothing` if it is absent or something else.

Examples:

```
(parse("\"tea\"") else Value.null).as_text() == "tea"
(parse("7") else Value.null).as_text() == nothing
```

#### `as_integer`

```
function as_integer(self: Value?) returns Integer?
```

The whole number that a value is, or `nothing`: 7.5 is not one.

Examples:

```
(parse("7") else Value.null).as_integer() == 7
(parse("7.5") else Value.null).as_integer() == nothing
```

#### `as_float`

```
function as_float(self: Value?) returns Float?
```

A number as a Float. A number that was written with no fraction is given as a Float too.

Examples:

```
(parse("7.5") else Value.null).as_float() == 7.5
(parse("7") else Value.null).as_float() == 7.0
```

#### `as_boolean`

```
function as_boolean(self: Value?) returns Boolean?
```

The `true` or `false` that a value is, or `nothing`.

Examples:

```
(parse("true") else Value.null).as_boolean() == true
(parse("1") else Value.null).as_boolean() == nothing
```

#### `items`

```
function items(self: Value?) returns List<Value>
```

The items of a list. An empty list if this is not a list.

Examples:

```
(parse("[1, 2, 3]") else Value.null).items().length() == 3
(parse("7") else Value.null).items().is_empty()
```

#### `fields`

```
function fields(self: Value?) returns Map<Text, Value>
```

The fields of an object. An empty map if this is not an object.

Examples:

```
(parse('{"a": 1, "b": 2}') else Value.null).fields().keys() == ["a", "b"]
```

#### `has_key`

```
function has_key(self: Value?, name: Text) returns Boolean
```

True if this value is a JSON object containing the key `name` (even if its value is `null`).

Examples:

```
(parse('{"a": null}') else Value.null).has_key("a")
not (parse('{"a": null}') else Value.null).has_key("b")
not (parse("[1]") else Value.null).has_key("0")
```

#### `at_path`

```
function at_path(self: Value?, path: Text) returns Value?
```

Navigates a dot-separated path of object keys and list indices, such as `"users.0.name"`.
Returns `nothing` if any step is missing or has the wrong kind.

Examples:

```
(parse('{"users": [{"name": "Ada"}, {"name": "Grace"}]}') else Value.null).at_path("users.1.name").as_text() == "Grace"
(parse('{"a": {"b": 3}}') else Value.null).at_path("a.b").as_integer() == 3
(parse('{"a": 1}') else Value.null).at_path("a.b").is_absent()
```

### record `JsonError`

```
record JsonError
    message: Text  // says where in the text the trouble is
end
```

What reading a text that is not the JSON it should be fails with.

## Functions

### `merge`

```
function merge(base: Value, with: Value) returns Value
```

Deep-merges `with` into `base`: when both are JSON objects, keys from `with` override or
recursively merge into `base`; otherwise returns a copy of `with`.

Examples:

```
write(merge(parse('{"a": 1, "b": {"x": 1, "y": 2}}') else Value.null, with: parse('{"b": {"y": 9, "z": 3}, "c": 4}') else Value.null)) == '{"a":1,"b":{"x":1,"y":9,"z":3},"c":4}'
```

### `of_text`

```
function of_text(value: Text) returns Value
```

Convenience constructors for building JSON values concisely.

### `of_integer`

```
function of_integer(value: Integer) returns Value
```

A whole number as a JSON value.

### `of_float`

```
function of_float(value: Float) returns Value
```

A Float as a JSON value.

### `of_boolean`

```
function of_boolean(value: Boolean) returns Value
```

`true` or `false` as a JSON value.

### `of_list`

```
function of_list(move values: List<Value>) returns Value
```

A JSON list of these values.

### `of_object`

```
function of_object(move entries: Map<Text, Value>) returns Value
```

A JSON object with these names and values.

### `write`

```
function write(value: Value) returns Text
```

The value as JSON on one line.

Examples:

```
write(Value.object(fields: ["id": Value.integer(value: 7), "tags": Value.list(items: [Value.text(value: "a\"b"), Value.null, Value.boolean(value: true)])])) == '{"id":7,"tags":["a\"b",null,true]}'
write(Value.float(value: 0.5)) == "0.5"
write(Value.text(value: "line\nend\ttab é")) == "\"line\\nend\\ttab é\""
```

### `write_lines`

```
function write_lines(value: Value) returns Text
```

The value as JSON for a person to read: one field or item on each line, four spaces deeper each time.

Examples:

```
write_lines(Value.object(fields: ["id": Value.integer(value: 7), "tags": Value.list(items: [Value.text(value: "a")]), "none": Value.list(items: [])])) == "\{\n    \"id\": 7,\n    \"tags\": [\n        \"a\"\n    ],\n    \"none\": []\n\}"
```

### `parse`

```
function parse(text: Text) returns Value fails JsonError
```

Reads a text of JSON. Anything but spaces after the value is a failure.

Examples:

```
(parse(' [1, -2.5, "x", true, false, null, {}] ') else Value.null) == Value.list(items: [Value.integer(value: 1), Value.float(value: -2.5), Value.text(value: "x"), Value.boolean(value: true), Value.boolean(value: false), Value.null, Value.object(fields: [:])])
(parse("\"\\u00e9\\ud83d\\ude00\\n\"") else Value.null) == Value.text(value: "é😀\n")
(parse("1e3") else Value.null) == Value.float(value: 1000.0)
write(parse("123456789012345678901234567890") else Value.null) == "1.2345678901234568e29"
trouble("") == "line 1, column 1: the text ends where a value should begin"
trouble("[1, 2") == "line 1, column 6: the text ends inside a list: expected `,` or `]`"
trouble("\{\"a\": 1,\n \"b\" 2\}") == "line 2, column 6: expected `:` after the name of a field, but found `2`"
trouble("[1] x") == "line 1, column 5: expected the end of the text, but found `x`"
trouble("01") == "line 1, column 2: expected the end of the text, but found `1`"
trouble("\"a\tb\"") == "line 1, column 3: a tab or a line end inside text is written \\t or \\n"
trouble("nul") == "line 1, column 1: expected a value, but found `n`"
trouble("1e999") == "line 1, column 6: the number 1e999 is too large for a Float"
```
