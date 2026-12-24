# Module `csv`

Spreadsheet-style data: rows of fields with commas between them, as RFC 4180 has it and as
spreadsheets save it.

```
import primer.csv

const rows = try csv.parse("name,price\ntea,3.50\n\"milk, oat\",4\n")
rows[2][0]                          // "milk, oat"
const orders = try csv.records(text)  // each row a map from the names in the first row
orders[0].get("price")              // "3.50"
csv.write([["name", "note"], ["tea", "says \"hi\""]])  // "name,note\ntea,\"says \"\"hi\"\"\"\n"
```

A field is written in quotes when it holds the separator, a quote or a line end, and a quote inside
it is written twice. Lines may end with "\\n", "\\r\\n" or "\\r"; `write` ends each with "\\n". The mark that
some spreadsheets put at the start of UTF-8 (U+FEFF) is left out when a text is read. Every field is
text: `"3.50".to_decimal()` and the like make numbers of them.

`parse_separated`, `records_separated` and `write_separated` take another separator, such as ";",
which spreadsheets use where a comma is written in numbers, or "\\t".

Its functions use no effects.

Types: `CsvError`

Functions: `parse`, `parse_separated`, `records`, `records_separated`, `write`, `write_separated`

## Types

### record `CsvError`

```
record CsvError
    message: Text  // says where in the text the trouble is
end
```

What reading a text that is not CSV fails with.

## Functions

### `parse`

```
function parse(text: Text) returns List<List<Text>> fails CsvError
```

The rows of the text, each a list of its fields. A row may have as many fields as it likes; an empty
line is a row of one empty field. A line end after the last row does not make another.

Examples:

```
(parse("a,b\n1,2\n") else []) == [["a", "b"], ["1", "2"]]
(parse("\"x, y\",\"say \"\"hi\"\"\"\r\n") else []) == [["x, y", "say \"hi\""]]
(parse("\"two\nlines\",z") else []) == [["two\nlines", "z"]]
(parse("a,,\n\nb") else []) == [["a", "", ""], [""], ["b"]]
(parse("") else [["x"]]).is_empty()
```

### `parse_separated`

```
function parse_separated(text: Text, by: Text) returns List<List<Text>> fails CsvError
```

`parse` with another separator than a comma: one character, not a quote or a line end.

Examples:

```
(parse_separated("a;b\n1,5;2", by: ";") else []) == [["a", "b"], ["1,5", "2"]]
(parse_separated("a\tb", by: "\t") else []) == [["a", "b"]]
```

### `records`

```
function records(text: Text) returns List<Map<Text, Text>> fails CsvError
```

The rows after the first, each a map from the names in the first row to its fields, in the order of
the first row. Every row must have as many fields as the first, and no name may be there twice. Empty
lines are passed over.

Examples:

```
(records("name,price\ntea,3.50\n\nmilk,4\n") else []) == [["name": "tea", "price": "3.50"], ["name": "milk", "price": "4"]]
trouble_of_records("name,price\ntea\n") == "Line 2 has 1 field(s), but line 1, which names them, has 2."
trouble_of_records("name,name\n") == "The name `name` is in line 1 twice."
```

### `records_separated`

```
function records_separated(text: Text, by: Text) returns List<Map<Text, Text>> fails CsvError
```

`records` with another separator than a comma.

### `write`

```
function write(rows: List<List<Text>>) returns Text
```

The rows as text, a line for each, ended with "\\n".

Examples:

```
write([["a", "b"], ["1", "2"]]) == "a,b\n1,2\n"
write([["x, y", "say \"hi\"", "two\nlines", ""]]) == "\"x, y\",\"say \"\"hi\"\"\",\"two\nlines\",\n"
write([]) == ""
```

### `write_separated`

```
function write_separated(rows: List<List<Text>>, by: Text) returns Text fails CsvError
```

`write` with another separator than a comma.

Examples:

```
(write_separated([["a", "1;5"]], by: ";") else "") == "a;\"1;5\"\n"
```
