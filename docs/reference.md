# The Primer reference

Every rule of the language, every built-in function and every standard module, with the tools that come
with Primer. New to Primer? Start with the [tutorial](tutorial.md).

## Contents

**[Part 1: The language](#part-1-the-language)**

- [Rules the checker enforces](#rules-the-checker-enforces)
- [Where a program starts](#where-a-program-starts)
- [Modules](#modules)
- [Types](#types)
- [Built-in functions](#built-in-functions)
- [Decimal](#decimal)
- [Low-level types](#low-level-types)
- [Variants and match](#variants-and-match)
- [Tuples](#tuples)
- [Sets and queues](#sets-and-queues)
- [Failures](#failures)
- [Ownership](#ownership)
- [Generics](#generics)
- [Interfaces](#interfaces)
- [Anonymous functions](#anonymous-functions)
- [Effects](#effects)
- [Scoped effects](#scoped-effects)
- [Secrets](#secrets)
- [Tasks](#tasks)
- [Channels](#channels)
- [Atomically](#atomically)
- [Record and replay](#record-and-replay)
- [Calling C](#calling-c)

**[Part 2: The standard library](#part-2-the-standard-library)**

- [Standard modules](#standard-modules)
- [The console](#the-console)
- [Folders and paths](#folders-and-paths)
- [Parts of a file](#parts-of-a-file)
- [A store that survives a crash](#a-store-that-survives-a-crash)
- [Dates and times](#dates-and-times)
- [Powers, logarithms and angles](#powers-logarithms-and-angles)
- [Tensors and neural networks](#tensors-and-neural-networks)
- [Patterns](#patterns)
- [JSON](#json)
- [CSV](#csv)
- [Logging](#logging)
- [Options](#options)
- [Running other programs](#running-other-programs)
- [The network](#the-network)
- [HTTP](#http)
- [Addresses](#addresses)
- [TLS and https](#tls-and-https)
- [A web server](#a-web-server)
- [Packed bytes and archives](#packed-bytes-and-archives)

**[Part 3: Tools](#part-3-tools)**

- [Compiling](#compiling)
- [The layout](#the-layout)
- [Fixing first lines](#fixing-first-lines)
- [Documentation](#documentation)
- [In an editor](#in-an-editor)
- [Packages](#packages)
- [Working on Primer](#working-on-primer)

**[Not built yet](#not-built-yet)**

## Part 1: The language

### Rules the checker enforces

| Rule | Detail |
|---|---|
| Effects | A function that touches the outside world lists how: `uses console, files`. Callers list the effects of what they call. A function with no `uses` line only computes from its arguments. See [Effects](#effects) and [Scoped effects](#scoped-effects). |
| Failures | `fails ErrorRecord` on the signature, `fail ErrorRecord(...)` to produce one. Every call that can fail is marked: `try` passes the failure on, `else` deals with it. See [Failures](#failures). |
| Loops | `for item in items` and `while condition`. `for position, item in items` also names the position of each item, from 0. `break` leaves the loop, and `continue` starts the next pass. |
| Text | In `"..."`, `{expression}` puts a value into the text, and `\n`, `\t`, `\r`, `\"`, `\\`, `\{` and `\}` stand for a line end, a tab and the characters that would otherwise mean something. In `'...'` every character stands for itself, which suits patterns and JSON: `'\d{3}'`, `'{"id": 7}'`. Two single quotes there stand for one: `'it''s'`. A text in `"..."` ends on the line it begins on; one in `'...'` may run over several lines, whose ends are part of it, as every space is, and `primer format` leaves those lines as they are. `+` joins two texts: `"tea" + "pot"`. |
| Comments | `//` begins one, and it goes on to the end of the line. There is no other kind. The comment lines just above a declaration are its description, which [`primer doc`](#documentation) and [editors](#in-an-editor) show. |
| Absent values | `Text?` may be `nothing`. It must be dealt with before use: `else` supplies a fallback or leaves, and `if const name = value` runs its branch, with `name` holding the value, only when there is one. |
| Constants | `const` never changes, including its contents. `var` can change. |
| Changing an item | `items[i] = value` puts another value in the place of an item of a `var` list or `Bytes`, and `entries[key] = value` does so for a key that the map has. Where there is no such item or key the program stops: `add` and `set` are what add one. A field is changed the same way: `item.count = 3`, `items[i].count = 3`. |
| Ownership | Every list, map, set, queue, tuple, text, record and variant value has one owner. Giving a named value away is written `move`, copying it is written `.copy()`, and letting a function change it is written `change`. See the section below. |
| Arguments | The first argument is written without a name, the rest are named: `copy(source, to: backup)`. Record creation names every field. |
| Variants | A value that is one of several named shapes: `variant Shape` with cases such as `circle(radius: Decimal)` or `empty`. Other languages call this an enum or a tagged union. The word is `variant` because a case can carry values and has no number behind it, which is not what `enum` means in most languages. Create one with `Shape.circle(radius: 2.0)` or `Shape.empty`. Its fields are read with `match`, which must handle every case or have an `else`. |
| Calling style | A function whose first parameter is `self` is called with a dot: `item.total()`. All other functions are called plainly: `parse_item(line)`. |
| Names | Every name has one definition. A name already in use cannot be reused. Keywords cannot be used as names, except for fields and named arguments: a field is only written after `.` or before `:`, so `signature.returns` is allowed. A name is made of letters, digits and `_`, and does not begin with a digit. The letters are those of any writing (`żółw`, `語`); a space of any kind, a sign, a picture or a character that cannot be seen is not one. |
| Keywords | The reserved keywords are `and`, `break`, `case`, `change`, `const`, `continue`, `else`, `end`, `error`, `example`, `fail`, `fails`, `false`, `for`, `function`, `if`, `import`, `in`, `match`, `module`, `move`, `not`, `nothing`, `or`, `record`, `return`, `returns`, `true`, `try`, `uses`, `var`, `variant` and `while`. Words such as `public`, `secret`, `interface`, `implements`, `where`, `together`, `start`, `select`, `atomically`, `foreign`, `is` and `as` are only recognised where they have a meaning, so they remain available as ordinary names elsewhere. |
| Operators | Boolean operators are written as words: `and`, `or` and `not` (there is no `&&`, `||` or standalone `!`). `and` and `or` short-circuit: the right side is only evaluated when the left side does not already decide the result. Comparisons are `==`, `!=`, `<`, `<=`, `>`, `>=` (they cannot be chained: write `a < b and b < c`), plus `is` and `as` for interface values. Precedence, from tightest to loosest: calls/fields/indexing; unary `-`, `move`, `try`; `*`, `/`, `%`; `+`, `-`; comparisons (`==`, `!=`, `<`, `<=`, `>`, `>=`, `is`, `as`); `not`; `and`; `or`; `else`. |
| What a file may hold | A file of a program is text in UTF-8, of at most 16 MiB. No file has a character that turns the direction of the text around (U+202A to U+202E, U+2066 to U+2069), not in a comment and not in a text either: an editor can show such a line differently from what is written. A text that needs one builds it from its bytes. |
| How deep | Brackets, blocks and types can be 250 deep inside one another, and one expression can have 2500 operators one after another, as can an `if` have `else if` parts. A type can be made of 1000 types. Beyond that the checker says so: give a part a name of its own. |
| Numbers | `Integer`, `Decimal` and `Float` never mix implicitly. `/` works on Decimals and Floats; Integers use `a.divided_by(b)` and `%`. An `Integer` is 64 bits, from -9223372036854775807 to 9223372036854775807. A whole number can also be written in base 16 or base 2, as in `0xFF` and `0b1010`, and `_` may separate its digits (`1_000_000`). Decimals are exact (`0.1 + 0.2 == 0.3`) and hold 34 digits: see [Decimal](#decimal). A `Float` is fast but not exact: see [Low-level types](#low-level-types). |
| Stopping | Some mistakes stop the program with a message and the line: reading `items[i]` or `entries[key]` where there is no such item, dividing by zero, an `Integer` result that does not fit in 64 bits, and a function that calls itself without end (``There is no room left to call `walk` ``), in a task as on its own. Where a position may not exist, `items.at(i)` gives `T?` instead, which is dealt with like any absent value: `items.at(i) else fallback`. |
| Examples | `example expression` lines at the top of a function are checked with the program and run by `primer test`. An example may use files, in a folder of its own, and the environment it is given: see [examples that use files and the environment](#examples-that-use-files-and-the-environment). An example that held is not tried again until the code it reaches changes; `primer test --all` tries every one. |

### Where a program starts

A program starts at the function `main` of the file that is run, and ends when `main` does.

```
module greet

import primer.console
import primer.environment

function main() returns Integer
    uses console, environment
    const names = environment.arguments()
    if names.is_empty()
        console.print_error("Say who to greet: primer run greet.primer Ada")
        return 1
    end
    for name in names
        console.print("Hello, {name}")
    end
    return 0
end
```

`primer run greet.primer Ada Grace` prints `Hello, Ada` and `Hello, Grace`.

| Rule | Detail |
|---|---|
| Its name | `main`. It is not a reserved word, but it is the only name a program can start from. |
| Parameters | None. The words after the program's name on the command line are `environment.arguments()`, a `List<Text>` without the program's own name, the same under `primer run` and in a program made with `primer build`. |
| What it returns | Nothing, or an `Integer`: the status the program ends with, from 0 to 255. See [The error output and the status](#the-error-output-and-the-status). |
| Failing | `main` may say `fails ...`. A failure that reaches its end ends the program with status 1, and is written on the error output: `The program failed: Failure(message: "...")`. |
| Effects | Declared like any function's. What `main` uses is what the program can touch, which `primer check --effects` lists. |
| Which files need one | Only the file that is run or built. `primer check`, `primer test` and `primer doc` work on a file without one, and a module that is imported needs none. |
| In an imported module | A function called `main` there is an ordinary function: only the `main` of the file that is run starts the program. |

### Modules

A program can be split across files in one folder. Each file is a module, named after the file.
Everything taken from another module is written with the module's name, so a reader always knows
where a name comes from.

```
// lexer.primer
module lexer

public variant Token
    number(value: Integer)
    plus
end

public function tokenize(source: Text) returns List<Token> fails SyntaxError

function skip_spaces(source: Text, from: Integer) returns Integer   // for lexer itself
```

```
// calculator.primer
module calculator

import primer.console
import lexer

function count(source: Text) returns Integer fails lexer.SyntaxError
    const tokens = try lexer.tokenize(source)
    return tokens.length()
end
```

Types are written `lexer.Token`, functions `lexer.tokenize(...)`, and variant cases `lexer.Token.plus`.
A `self` function from an imported module is called with a dot like any other: `shape.area()`.
Modules may import each other.

**A module keeps to itself what is not written `public`.** `public` goes before a function, record,
variant or interface that other modules may use; everything else is for the module's own code, and
another module that uses it is refused. Calling `lexer.skip_spaces(source, from: 0)` in `calculator`
gives:

```
calculator.primer:9:22: error: `lexer.skip_spaces` is private to module `lexer`. Only what is written `public` there can be used from another module: write `public` before its declaration, if it is meant to be.
```

So a module can change its helpers without breaking anyone, and a reader sees at once which names are
its offer. The fields and cases of a public record or variant are public with it. What a public
declaration shows must be public too, as Rust asks: the types in a public function's first line, and the
types of the fields of a public record or variant. A public `function make() returns Secret` with a
`Secret` that is not public is refused, since another module could call it but never name its result. A `self` function that
a type has for an interface it implements, such as `compare` for `Comparable`, goes wherever the type
goes, as the interface's functions do. Inside one module, `public` changes nothing. Private
unless written `public`, as in Rust and not as in Java, so that what a module offers is always a choice.

A module of a [package](#packages), which is code that someone else published, is imported with the
name of the package before it: `import colors.palette`. In the file it is `palette`, as
`primer.console` is `console`.

### Types

`Integer`, `Decimal`, `Boolean`, `Text`, `List<T>`, `Map<K, V>`, [`Set<T>`, `Queue<T>`](#sets-and-queues), [tuples](#tuples) such as `(Text, Integer)`, records, [secret records](#secrets), variants, `T?`,
the [low-level types](#low-level-types) `Float`, `Byte`, `Bytes` and the whole numbers of a fixed size
(`Int8`, `Int16`, `Int32`, `UInt16`, `UInt32`, `UInt64`, `Int128`, `UInt128`), [`Channel<T>`](#channels),
and function types such as `function(Item) returns Boolean`, whose values are named functions or
[anonymous functions](#anonymous-functions). A function type can say what its functions may use:
`function(Request) returns Response uses clock, files under "public/"`. Records, variants and functions can
take type parameters of their own: see [Generics](#generics). Map keys and the items of a set can be `Integer`, `Text`,
`Boolean`, `Byte`, a whole number of a fixed size, a record or variant that is `Hashable` (see [Interfaces](#interfaces)), or a tuple of these.

### Built-in functions

- **Text:** `length`, `is_empty`, `characters`, `slice(start, length:)`, `index_of`, `last_index_of`, `is_digit`,
  `is_letter`, `is_whitespace`, `split`, `lines`, `trim`, `trim_start`, `trim_end`, `trim_prefix`, `trim_suffix`,
  `repeat`, `contains`, `starts_with`, `ends_with`,
  `replace(target, with:)`, `to_upper`, `to_lower`, `to_integer`, `to_decimal`, `to_float`, `to_int128`, `to_uint128`,
  `to_bytes`, and `bytes`, its UTF-8 bytes as a `List<Integer>`, for a loop: see **Loops** below
- **Boolean:** `to_text`, which gives `"true"` or `"false"`
- **Integer:** `to_decimal`, `to_float`, `to_byte`, `to_int8`, `to_int16`, `to_int32`, `to_uint16`, `to_uint32`, `to_uint64`,
  `to_int128`, `to_uint128`, `to_text`,
  `divided_by`, `absolute`, `power(exponent)`, `gcd(other)`, `lcm(other)`, `minimum(other)`, `maximum(other)`, `bit_and`,
  `bit_or`, `bit_xor`, `bit_not`, `shifted_left`, `shifted_right`
- **A number as text:** `to_text()` is the number as it is written. `price.to_text(places: 2)` has exactly two
  digits after the point (a Decimal or a Float), `count.to_text(width: 5)` is at least five characters wide,
  with spaces in front, and `day.to_text(width: 2, fill: "0")` puts zeros there. They go together:
  `price.to_text(places: 2, width: 10)`
- **Decimal:** `to_integer`, `to_float`, `to_text`, `round(places)`, `round_with(places, mode:)`,
  `divided_by(divisor, places:)`, `absolute`, `power(exponent)`, `minimum(other)`,
  `maximum(other)`
- **Float:** `Float.from_bits(bits)`, and `to_bits`, `to_integer`, `to_decimal`, `to_text`, `round(places)`, `floor`, `ceiling`, `absolute`, `square_root`,
  `power(exponent)`, `exp`, `log`, `log2`, `log10`, `sin`, `cos`, `tan`, `asin`, `acos`, `atan`, `minimum(other)`,
  `maximum(other)`. See [Powers, logarithms and angles](#powers-logarithms-and-angles)
- **Byte, Int8, Int16, Int32, UInt16, UInt32:** `to_integer`, `to_text`, `divided_by`, `absolute` (on the three that
  can be negative), `bit_and`, `bit_or`, `bit_xor`, `bit_not`, `shifted_left`, `shifted_right`, `wrapping_add`,
  `wrapping_subtract`, `wrapping_multiply`, `wrapping_shifted_left`, and on the unsigned ones the conversions to a
  larger unsigned type (`to_uint32`, `to_uint64`, `to_uint128`) and `wrapping_to_` a smaller one. `to_byte`, `to_int8`,
  `to_uint16` and the like go from any of them to any other, and fail with a `ConversionError` where a value may not fit
  and does not
- **UInt64, Int128, UInt128:** the same, with `to_integer`, `to_uint64`, `to_int128` and `to_uint128` where a value
  may not fit, which fail with a `ConversionError`
- **Bytes:** `Bytes.zeros(count)`, and `length`, `is_empty`, `add`, `add_all`, `add_text`, `clear`, `slice(start, length:)`, `first`, `last`, `at(index)`, `contains`,
  `index_of`, `starts_with`, `ends_with`, `to_text`, and `data[index]`
- **List:** `length`, `is_empty`, `add`, `add_all`, `pop`, `clear`, `insert(item, at:)`, `remove_at`, `take_at`, `slice(start, length:)`, `first`, `last`, `at(index)`,
  `contains`, `index_of`, `filter`, `map`, `any`, `all`, `find`, `sort`, `sort_by`, `reverse`,
  `sort_in_place`, `reverse_in_place`, `sum`, `minimum`, `maximum`, `join`,
  `to_set`, `to_queue`, and `items[index]`. `any`, `all` and `find` take a function, as `filter` does: `scores.any(function(score) score > 90)`.
  `find` gives the first item the function accepts, and `minimum` and `maximum` the smallest and the largest: each
  may be absent. `sum` adds up a list of Integer, Decimal or Float. `remove_at(index)` drops an item, and
  `take_at(index)` gives it to whoever asked, without a copy. `sort` and `reverse` give a new list and leave this one as it
  is, and `sort_in_place` and `reverse_in_place` change the list itself, which must be a `var`. `sort_by` sorts by what a
  function gives for each item, `people.sort_by(function(person) person.age)`, and leaves equal ones in the order they had
- **Map:** `length`, `is_empty`, `get`, `has`, `set(key, value:)`, `get_or_set(key, default:)`, `add_to(key, amount:)`, `remove`, `take(key)`, `clear`, `keys`, `values`,
  `for key, value in map`, `for key in map`, and `entries[key]`
  for an entry that exists (the program stops if it does not). `counts.add_to(word, amount: 1)`, on a map of
  Integers, adds to the value of a key, or makes the entry when there is none: one lookup, and the key is
  copied only for a new entry. `take(key)` removes an entry and gives its value to whoever asked, without a copy, or
  `nothing` if there is no such key
- **Set:** `length`, `is_empty`, `add`, `remove`, `clear`, `contains`, `union`, `intersection`, `difference`, `is_subset_of`,
  `to_list`, `filter`, `map`, `sort`, `any`, `all`, `find`, and `for item in set`. See [Sets and queues](#sets-and-queues)
- **Queue:** `length`, `is_empty`, `add`, `take`, `first`, `clear`, `to_list`, `filter`, `map`, `sort`, `any`, `all`, `find`, and `for item in queue`
- **Channel:** `send`, `receive`, `close`, and `for value in channel`
- **Loops:** `for position, item in items` goes through a list, a set, a queue, `Bytes` or a channel and counts from 0.
  `for word in text.split(" ")` makes no list: each piece is lent to the body in turn, as an item of a list is,
  and `for byte in text.bytes()` reads the bytes where they are
- **Global:** `range(from, to:)` (inclusive at both ends) and `range(from, below:)` (half-open: `from` up to `below - 1`)

### Decimal

A `Decimal` is an exact number with a point in it: `2.50`, `0.1`, `-12.345`. It is the number for money
and for anything a person counts in tenths and hundredths, where `0.1 + 0.2` has to be `0.3`.

| | |
|---|---|
| What it holds | 34 digits and a sign, and where the point is among them: the `decimal128` of the IEEE 754 standard, in 16 bytes. `12.50` is the digits 1250 with 2 of them after the point. |
| Zeros are kept | `1.50 * 2.0` is `3.000`: a result has the places of what went into it. `1.5 == 1.50` is true. |
| No digit is lost silently | `+`, `-` and `*` give the exact result. If 34 digits cannot hold it, the program stops, as it does for an `Integer` that does not fit: a number for money must never quietly round. Zeros at the end are dropped to make a result fit. |
| Dividing | `/` gives the exact result when the division comes out: `1.0 / 4.0` is `0.25`. A division that never ends is rounded to 34 digits, a half going to the even digit: `1.0 / 3.0` is `0.3333333333333333333333333333333333`, and `2.0 / 3.0` ends in a 7. |
| `divided_by(divisor, places:)` | Divides and rounds in one step, a half away from zero: `(10.0).divided_by(3.0, places: 4)` is `3.3333`, and `(1.0).divided_by(8.0, places: 2)` is `0.13`. |
| Too large, too small | The largest Decimal is 34 nines followed by 6111 zeros, and the smallest has 6176 digits after the point. A result outside that stops the program. |
| Written in a program | A number that a Decimal cannot hold exactly is an error when the program is checked. Zeros at the end do not count: they are dropped to make it fit. |
| From text | `"12.50".to_decimal()` fails with a `ConversionError` if the text is not a number (`"1e5"`, `"1."`), and with another if a Decimal cannot hold it exactly (a number of 35 digits). It never rounds what it reads. |
| From other numbers | `count.to_decimal()` for an `Integer` always fits. For a `Float`, `x.to_decimal()` is the shortest number that reads back as the same Float. |
| To other numbers | `price.to_integer()` is what is before the point, and stops the program if an `Integer` cannot hold it. `price.to_float()` is the nearest `Float`. |
| `round(places)` | The number with exactly that many digits after the point. A half is rounded away from zero: `(2.5).round(0)` is `3.0`, and `(1.5).round(3)` is `1.500`. It stops the program if the result would need more than 34 digits. |
| `round_with(places, mode:)` | The same with a rule that is named: `"half_up"` (as `round`), `"half_even"` (a half goes to the even digit, as banks do), `"ceiling"` (up, towards the larger number), `"floor"` (down, towards the smaller) or `"truncate"` (towards zero: the digits after are dropped). `(2.5).round_with(0, mode: "half_even")` is `2.0`, and `(-2.5).round_with(0, mode: "floor")` is `-3.0`. Any other name stops the program. |
| In memory | 16 bytes. A Decimal is copied when it is used, like an `Integer`, and the programmer never frees one. A compiled program keeps each Decimal in memory of its own, and copies and frees it where the language says so. |

For scale: the whole world's yearly output, counted in cents, has 17 digits. Whole numbers of
256 bits are not built yet.

### Low-level types

Types for work close to the machine: fast arithmetic, binary data in files and, later, on the
network, and whole numbers of an exact size.

#### Float

A `Float` is a 64-bit floating-point number. It is faster than `Decimal`, and it holds numbers far
larger and far smaller. It is not exact:

```
const tenth: Float = 0.1
console.print("{tenth + 0.2}")          // 0.30000000000000004
```

| Rule | Detail |
|---|---|
| Writing one | A number written with a point is a `Float` where a `Float` is expected, and a `Decimal` everywhere else. `const x: Float = 1.5` and `x * 2.0` are Floats. `var total = 0.0` is a `Decimal`, so write `var total: Float = 0.0`. |
| No mixing | A `Float` does not mix with an `Integer` or a `Decimal`. Convert with `to_float`, `to_integer` (which drops the fraction) and `to_decimal`. |
| Always a number | There is no "infinity" and no "not a number". Dividing by zero, a result too large to hold, and the square root of a negative number stop the program, in the same way that `Integer` overflow does. |
| Comparing | `==`, `<` and `sort` work. Because of the rule above every Float compares with every other. A `Float` cannot be a map key. |
| As text | The shortest text that reads back as the same number: `0.1`, `1500.0`, `1.5e20`. |
| Rounding | `round(places)` takes 0 to 15 places and rounds halves away from zero. `floor` and `ceiling` give a whole `Float`. |
| Its bits | `x.to_bits()` is the 64 bits a `Float` is made of (IEEE 754), as a `UInt64`, for writing it to a file exactly as it is. `Float.from_bits(bits)` makes the same `Float` of them. It fails with a `ConversionError` for bits that stand for infinity or for "not a number", because a `Float` is neither. |

#### Byte and Bytes

A `Byte` is a whole number from 0 to 255. `Bytes` is a run of them, stored one byte each, where a
`List<Byte>` would use eight.

```
var data: Bytes = [72, 105]             // written like a list
data.add(33)
data[0] = 74
for byte in data
    console.print("{byte}")
end
const text = data.to_text() else "(not text)"
```

| Rule | Detail |
|---|---|
| Writing one | A whole number is a `Byte` where a `Byte` is expected, and it is checked to be 0 to 255: `const a: Byte = 65`. A list written out is `Bytes` where `Bytes` are expected. |
| Many zeros | `Bytes.zeros(count)` is `count` bytes, each 0, made at once: `var seen = Bytes.zeros(1000000)`. A count below 0 stops the program. |
| Converting | `number.to_byte()` fails with a `ConversionError` when the number is outside 0 to 255, so the call says what happens then: `n.to_byte() else 0`. `byte.to_integer()` always works. |
| Arithmetic | A `Byte` is calculated with like the whole numbers of a fixed size below: `+`, `-`, `*`, `%` and `divided_by` between two Bytes, and a result outside 0 to 255 stops the program. It can also be compared, sorted and used as a map key. |
| Text | `text.to_bytes()` gives the UTF-8 bytes of a text. `bytes.to_text()` fails with a `ConversionError` when the bytes are not UTF-8. |
| Files | `files.read_bytes(path)` and `files.write_bytes(path, contents:)` read and write a file exactly as it is. `files.read(path)` fails with a `FileError` when the file is not UTF-8. `files.read_part` and `files.write_part` do the same for a [part of a file](#parts-of-a-file). |
| Ownership | `Bytes` has one owner, like a list: it is lent, changed with `change`, given away with `move` and copied with `.copy()`. A `Byte` is copied automatically, like an `Integer`. |

`examples/primes.primer` finds primes with the sieve of Eratosthenes, a byte of `Bytes.zeros` for each number.

#### Whole numbers of a fixed size

`Int8`, `Int16`, `Int32` and `Int128` are whole numbers of 8, 16, 32 and 128 bits that can be negative. `UInt16`,
`UInt32`, `UInt64` and `UInt128` are whole numbers of 16, 32, 64 and 128 bits that cannot. The smaller ones are for
the fields of binary formats and network messages, where the size of a number is part of the format; the ones of
128 bits are for numbers larger than an `Integer` holds: identifiers, hashes, and sums that must not overflow. `Byte`
is the one of 8 bits that cannot be negative, and `Integer` is the one of 64 bits that can.

```
record Header
    port: UInt16
    length: UInt32
    offset: Int16
end

const header = Header(port: 443, length: 1500, offset: -20)
const size = 70000.to_uint16() else 65535       // fails with a ConversionError outside 0 to 65535
```

| Type | From | To |
|---|---|---|
| `Int8` | -128 | 127 |
| `Int16` | -32768 | 32767 |
| `Int32` | -2147483648 | 2147483647 |
| `UInt16` | 0 | 65535 |
| `UInt32` | 0 | 4294967295 |
| `UInt64` | 0 | 18446744073709551615 |
| `Int128` | -170141183460469231731687303715884105728 | 170141183460469231731687303715884105727 |
| `UInt128` | 0 | 340282366920938463463374607431768211455 |

| Rule | Detail |
|---|---|
| Writing one | A whole number is of one of these types where that type is expected, and it is checked to be in the range: `const port: UInt16 = 8080`, `Header(port: 443, ...)`, `[1, 2]` for a `List<Int32>`. |
| Converting | `number.to_int8()`, `to_int16()`, `to_int32()`, `to_uint16()`, `to_uint32()` and `to_uint64()` fail with a `ConversionError` when the `Integer` is outside the range. `value.to_integer()` always works, but for a `UInt64` above the largest `Integer`, where it fails. |
| Widening and narrowing | A type without a sign converts to one with more bits without a check, since every value fits: `byte.to_uint32()`, `word.to_uint64()`. `wrapping_to_byte()`, `wrapping_to_uint16()` and `wrapping_to_uint32()` keep the lowest bits of one with more. Neither can fail, and neither looks at the value, which is what code that handles secrets needs. |
| `Int128` and `UInt128` | Every number up to their largest can be written out: `const supply: UInt128 = 340282366920938463463374607431768211455`. `count.to_int128()` and `word.to_uint128()` cannot fail; `count.to_uint128()`, `big.to_integer()`, `big.to_uint64()`, `signed.to_uint128()` and `unsigned.to_int128()` fail with a `ConversionError` when the value does not fit, and `"12345678901234567890123".to_uint128()` reads one from text. Unlike a `UInt64`, either can be absent: `Int128?`. As fast as an `Integer` in a variable, a parameter or a result, where it is kept as it is; in a list, a record or a map it has 16 bytes of memory of its own. |
| `UInt64` | Its values do not all fit in an `Integer`, so it is not written out above 9223372036854775807: `top.bit_not()` is the largest. It cannot be absent: there is no `UInt64?`, and so no `items.first()` for a `List<UInt64>`. A function or a record with a type parameter that needs a `T?` cannot be used with UInt64 either: `primer build` and `primer run` refuse that copy, and name the function. |
| No mixing | Each is a type of its own. An `Int16` is not compared with an `Int32` or an `Integer`: convert one side. |
| Everything a value can do | They can be compared with `==` and `<`, sorted, used as map keys, held in records, lists and optional values, and are copied automatically, like an `Integer`. |
| Bits | `bit_and`, `bit_or`, `bit_xor` and `bit_not` take and give the same type, and cannot leave its range. |
| Arithmetic | `+`, `-`, `*`, `%` and `divided_by` work between two values of the same type and give that type. `-value` and `absolute` work on the three types that can be negative. A number written out next to one takes its type: `port + 1`. |
| Leaving the range | A result outside the type stops the program, as it does for an `Integer`: `UInt16 overflow.`, `Byte overflow.`. Nothing wraps around silently. |
| Wrapping on request | `a.wrapping_add(b)`, `a.wrapping_subtract(b)`, `a.wrapping_multiply(b)` and `a.wrapping_shifted_left(n)` drop the bits that do not fit and never stop the program. Hashes and checksums are written with them. |
| Shifts | `shifted_left(n)` multiplies by 2 to the power `n` and stops the program if the result does not fit. `shifted_right(n)` divides and rounds down. A shift is by 0 bits up to one less than the size of the type. |

```
// A hash that is kept in 16 bits by dropping what does not fit.
function checksum(data: Bytes) returns UInt16
    var sum: UInt16 = 0
    for byte in data
        sum = sum.wrapping_multiply(31).wrapping_add(byte.to_integer().to_uint16() else 0)
    end
    return sum
end
```

A compiled program still keeps each of the smaller ones in a full machine word, and one of 128 bits in
16 bytes. Only a list of `Byte` or of `Boolean` is packed, one byte to an item.

#### Bits

The bits of a whole number are worked on with functions that are named in words:

```
const flags = 0b1010
console.print("{flags.bit_and(0b0110)}")        // 2: the bits that are 1 in both
console.print("{flags.bit_or(0b0110)}")         // 14: the bits that are 1 in either
console.print("{flags.bit_xor(0b0110)}")        // 12: the bits that are 1 in exactly one
console.print("{flags.shifted_left(4)}")        // 160: every bit moved 4 places up
console.print("{flags.shifted_right(1)}")       // 5: every bit moved 1 place down
console.print("{flags.bit_not()}")              // -11: every bit turned over
```

| Rule | Detail |
|---|---|
| On an `Integer` | `bit_and`, `bit_or`, `bit_xor`, `bit_not`, `shifted_left` and `shifted_right`. A negative number has the bits of its 64-bit two's complement form, so `(-1).bit_and(0xFF)` is 255. |
| On a `Byte` or a whole number of a fixed size | The same six, which take and give that type. A shift is then by 0 bits up to one less than the size of the type: 0 to 7 for a `Byte`. |
| Shifting | `n.shifted_left(k)` is `n` times 2 to the power `k`, and stops the program with "Integer overflow." when that does not fit, as `*` does. `n.shifted_right(k)` divides by 2 to the power `k` and rounds down, so `(-9).shifted_right(1)` is -5. A shift is by 0 to 63 bits; any other number stops the program. |
| Always an Integer | One pattern of 64 bits is not an `Integer` (the 1 followed by 63 zeros). An operation that would give it stops the program with "Integer overflow.". |
| With a minus sign | A minus sign in front applies after the call: `-9.shifted_right(1)` is `-(9.shifted_right(1))`. Write `(-9).shifted_right(1)`. |

`examples/low_level.primer` packs temperatures into a binary file, reads it back and summarises it.

#### Records with a layout

A record can say how it is laid out as bytes, for the headers of network messages, the formats of
files, and what a device expects. Its fields are written one after the other, with no room between
them, each number in the order of bytes that the record names:

```
record UdpHeader layout big_endian
    source: UInt16
    target: UInt16
    length: UInt16
    checksum: UInt16
end

const header = UdpHeader(source: 53, target: 40000, length: 8, checksum: 0)
const bytes = header.to_bytes()                 // 0 53 156 64 0 8 0 0
const back = UdpHeader.read(packet, at: 14) else
    return
end
console.print("{UdpHeader.size}")              // 8
```

| Rule | Detail |
|---|---|
| The order of bytes | `layout big_endian` puts the highest byte of each number first, as networks do. `layout little_endian` puts the lowest first, as most processors keep numbers in memory. |
| Fields | A `Byte`, `Int8`, `Int16`, `Int32`, `UInt16`, `UInt32` or `UInt64`; `Bytes(n)`, exactly `n` bytes; or another record with a layout, whose bytes come where it is. An `Integer` is not one: 64 bits from outside can hold the one pattern that is not an `Integer`, so the field is a `UInt64`, or an `Int32` if it can be negative. |
| `T.size` | How many bytes the record is: the sum of its fields. |
| `value.to_bytes()` | The bytes of the record, `T.size` of them. A `Bytes(n)` field that holds another number of bytes stops the program: "The field `mac` of Ethernet is 6 bytes in its layout, and this one has 4." |
| `T.read(data, at:)` | A record made of `T.size` bytes of `data` from position `at`. It fails with a `ConversionError` when they are not all there: "UdpHeader is 8 bytes, and only 3 are left from 14". Every number that fits in the bytes is one of its type, so nothing else can fail. |
| Otherwise | A record like any other: it is made, read, changed, compared and copied the same way, and its own functions can be added. It has no type parameters and cannot be secret. |

A record with a layout inside another is laid out where it stands, so a frame of a network can be read
in one step:

```
record Ethernet layout big_endian
    destination: Bytes(6)
    source: Bytes(6)
    kind: UInt16
end

record Frame layout big_endian
    link: Ethernet
    udp: UdpHeader
end
```

### Variants and match

A variant is what other languages call an enum (Rust, Swift, Java), a tagged union or a sum type: a
type whose values are one of several named cases. A list of plain names, as an `enum` is in C or Go, is
a variant whose cases carry nothing. Writing `enum` gets a message that says so.

```
variant Shape
    circle(radius: Decimal)
    square(side: Decimal)
    empty
end

function area(self: Shape) returns Decimal
    match self
        case circle(radius)
            return 3.14159 * radius * radius
        case square(side)
            return side * side
        case empty
            return 0.0
    end
end
```

### Tuples

A tuple holds from two to eight values side by side, each of a type of its own, without a record to name them. It is
what a function gives back when it has two things to say:

```
function low_and_high(numbers: List<Integer>) returns (Integer, Integer)
    return (numbers.minimum() else 0, numbers.maximum() else 0)
end

const (low, high) = low_and_high([3, 9, 4])    // low is 3, high is 9
const pair = ("tea", 3)                        // a (Text, Integer)
console.print("{pair.0}: {pair.1}")            // tea: 3
```

| Rule | Detail |
|---|---|
| Written | The type is `(Text, Integer)` and a value is `("tea", 3)`. A tuple has at least two values and at most eight; what needs more is a record. |
| One value of it | By its place, from 0: `pair.0`, and `nested.0.1` for a tuple in a tuple. In a `var` it can be changed: `pair.1 = 5`. |
| Taken apart | `const (name, count) = pair` gives each value a name, and `var (x, y) = place` names that can change. There is a name for each value, and `_` for one that is not wanted. The names are of values in place, as with `const x = pair.0`; `const (name, count) = move pair` takes the values out, and `pair` is gone. |
| What it can do | It can be compared with `==`, placed in text (`("tea", 3)`), copied, kept in a list, a map or a record, be absent, and be a map key or in a set when each of its values can be. It cannot be compared with `<` or sorted, and is not `Json`. |
| Generics | A type parameter can stand in one: `function swap<A, B>(move pair: (A, B)) returns (B, A)`. |

When it is not plain what the values are, a record is better: `order.price` says more than `order.1`.

### Sets and queues

Two more collections are part of the language, beside `List` and `Map`.

A **`Set<T>`** holds each item once and finds it quickly, however many it holds. It is written as a
list is: `[1, 2, 3]` is a set wherever a set is expected.

```
var seen: Set<Text> = []
seen.add("pear")
seen.add("apple")
seen.add("pear")                              // already there: nothing changes
console.print("{seen.length()} {seen}")       // 2 ["pear", "apple"]

const morning: Set<Text> = ["ann", "ben", "cy"]
const evening = ["cy", "di", "ann"].to_set()
console.print("{morning.intersection(evening)}")   // ["ann", "cy"]
```

A **`Queue<T>`** gives its items back in the order they came. `add` puts one at the back and `take`
takes the one at the front, however long the queue is.

```
var waiting: Queue<Text> = ["ann", "ben"]
waiting.add("cy")
while true
    const next = waiting.take() else
        break
    end
    console.print(next)                       // ann, then ben, then cy
end
```

| Rule | Detail |
|---|---|
| Written as a list | `[...]` is a set or a queue where one is expected: a declared type, a parameter, a field, a returned value. Elsewhere it is a list, and `.to_set()` or `.to_queue()` makes the other of it. An empty one needs its type: `var seen: Set<Text> = []`. |
| Set items | What a map key can be: `Integer`, `Text`, `Boolean`, `Byte`, a whole number of a fixed size, a record or variant that is `Hashable` (see [Interfaces](#interfaces)), or a [tuple](#tuples) of these. An item that is added twice is held once. |
| Order | A set keeps its items in the order they were added, as a map keeps its keys, so a program prints the same thing every time. `union` gives the items of the first set, then what only the second has. |
| Keys from outside | A map and a set find a key through a hash that has a secret in it, drawn anew by every run. So whoever sends a program its keys cannot choose ones that make it slow. The order of the keys does not depend on the hash. |
| Set functions | `add(item)`, `remove(item)`, `contains(item)`, `length()`, `is_empty()`, `to_list()`. `union(other)`, `intersection(other)` and `difference(other)` give a new set and leave both alone. `a.is_subset_of(b)` is true if `b` has every item of `a`. |
| Queue functions | `add(item)` at the back. `take()` gives the item at the front and removes it, and `first()` gives a copy of it and leaves it. Both may be absent, because the queue may be empty. `length()`, `is_empty()`, `to_list()`. |
| `for` | `for item in seen` and `for item in waiting` go through all the items, a queue from the front, and take nothing. As with a list, the collection cannot be changed while the loop runs: a loop that adds to the queue it works through uses `take()`. |
| `==` | Two sets are equal when they hold the same items, in any order. Two queues are equal when they hold the same items in the same order. |
| No positions | `seen[0]` and `waiting[0]` are mistakes, and the message says what to write. |
| As on a list | Both have `filter`, `map`, `sort`, `any`, `all` and `find`. `filter` and `map` give a set for a set and a queue for a queue, and `sort` gives a list. For the other functions of a list, make one with `to_list()`. |
| Ownership | A set and a queue have one owner, as a list has: `.copy()`, `move` and `change` work the same way. |

`examples/collections.primer` uses both to find the fewest stops from one station to every other:
the set holds the stations already reached, and the queue the ones still to look at.

### Failures

A function that can fail says so on its first line, with one type: `fails ParseError`. `fail` hands
the caller a failure, and there are no exceptions: every call that can fail is marked where it is made.

```
function parse_age(text: Text) returns Integer fails ParseError
    const age = text.trim().to_integer() else fail ParseError(message: "`{text}` is not a number")
    if age < 0
        fail ParseError(message: "An age cannot be negative: {age}")
    end
    return age
end
```

| Written | What happens on a failure |
|---|---|
| `try parse_age(text)` | It is passed on to the caller. The function must declare the same type, or `Failure`. |
| `parse_age(text) else 0` | The value after `else` is used instead. |
| `parse_age(text) else fail Other(...)` | It is turned into another failure. |
| `parse_age(text) else return 0` | The function returns early. |
| `parse_age(text) else` at the end of a line | The lines that follow, up to `end`, run. They must leave: `return`, `fail`, `break` or `continue`. |

Inside the part after `else`, `error` is the failure, as in `error.message`.

| Rule | Detail |
|---|---|
| What a failure is | A record or a variant, which carries whatever the caller needs. A function declares at most one type, and a type that holds a secret cannot be one. |
| `Failure` | The built-in record `Failure` (a `message`) takes any failure: in a function that `fails Failure`, `try` passes any failure on as a `Failure` with the same `message`, or with its text form if it has no `message`. A function can be given a precise type later, and the checker points at each `try` that then needs converting. |
| Blocks | A [`together`](#tasks) or [`atomically`](#atomically) block that can fail is followed by `else`, or written `try together`, `try atomically`. |
| `main` | May fail too: the program then ends with status 1 and says what it failed with. See [Where a program starts](#where-a-program-starts). |
| Mistakes are not failures | An index past the end, dividing by zero, an `Integer` that overflows: these stop the program with a message and the line, and are not in any signature. See the rule for stopping [above](#rules-the-checker-enforces), and [When a task stops the program](#when-a-task-stops-the-program). |
| Writing the lines | [`primer fix`](#fixing-first-lines) adds `fails ...` where `try` passes on a failure that the function does not declare. |

#### Built-in records

These records are part of the language, so they are written without a module's name in front and
need no `import`: `fails FileError`, not `files.FileError`. They are what the built-in modules and
conversions fail with. A module written in Primer defines its own, which take its name:
`json.JsonError`, `http.HttpError`, `csv.CsvError`. A program cannot declare a type of its own with one
of these names.

| Record | Fields | What fails with it, or gives it |
|---|---|---|
| `FileError` | `message` | `primer.files`, also when a path is outside the function's [scope](#scoped-effects) |
| `ConversionError` | `message` | `to_integer`, `to_decimal` and `to_float` on a `Text`, `to_text` on `Bytes` that are not UTF-8, and conversions between whole numbers of fixed sizes |
| `NetError` | `message` | `primer.network` |
| `ProcessError` | `message` | `primer.process`, when a program cannot be run, or writes more than it may |
| `AcceleratorError` | `message` | `primer.accelerator`: see [its page](accelerator.md) |
| `HypervisorError` | `message` | `primer.hypervisor`: see [its page](hypervisor.md) |
| `Failure` | `message` | Any failure, in a function that says `fails Failure`: see the rule for failures [above](#rules-the-checker-enforces) |
| `Stopped` | `message`, `line` | Nothing fails with it: it is `error` in the [`stopped` clause](#when-a-task-stops-the-program) of a `together` block |
| `ProcessResult` | `exit_code`, `output`, `errors` | Not a failure: what `primer.process` gives back when a program has run |
| `Datagram` | `data`, `host`, `port` | Not a failure: what `receive_from` of a [UDP socket](#the-network) gives, a message and who sent it |
| `VmExit` | `kind`, `address`, `size`, `reg`, `value`, `pc` | Not a failure: why a virtual machine stopped running: see [`primer.hypervisor`](hypervisor.md) |

### Ownership

Primer follows Rust's memory model, without stored references or lifetimes. Every value has exactly
one owner, and a value can be lent only for the length of a call or a block. This is what lets
compiled Primer programs free memory at known points, with no garbage collector.

```
function describe(self: Item) returns Text             // reads the item; the caller keeps it
function restock(change item: Item, amount: Integer)   // may change the caller's item
function archive(move items: List<Item>) returns Integer   // takes the list for good

var widget = Item(name: "widget", quantity: 2)
restock(change widget, amount: 5)      // the call says the widget may change

const spare = widget.copy()            // a second, separate item
var shelf: List<Item> = []
shelf.add(move widget)                 // the shelf owns the widget now
console.print(widget.name)             // error: `widget` was given away on the line above
```

| Rule | Detail |
|---|---|
| Small values are copied | `Integer`, `Decimal`, `Boolean` and function values are copied whenever they are used. |
| Parameters are lent | By default a function only reads its arguments. `change` lets it modify the caller's value, and `move` hands the value over. |
| The call says what happens | `change x` is written at the call. `move x` is written wherever a named value is given away: stored in a `var`, a record, or a list, or passed to a `move` parameter. Newly made values need no marker. |
| Taking what may be absent | `const note = move maybe else return` hands over what is inside a named value that may be absent, and `maybe` is gone after it. |
| `return x` gives `x` away | No marker is needed, since the function ends there. |
| A given-away value is gone | Using it afterwards is an error, until a `var` is assigned a new value. Fields are tracked separately, so `move pair.left` leaves `pair.right` usable. |
| `const x = some.place` is a view | It reads the value in place without copying or taking it. Until the last statement that uses `x`, the value it looks at cannot be changed or given away. The fields named in a `match` case are views too, and a list cannot be changed while a loop is going through it. |
| One changer at a time | A value passed with `change` cannot also be passed in another argument of the same call. |
| Views cannot be kept | A view or a lent parameter cannot be stored, returned or given away. Write `.copy()`. |

These rules are what the compiler is built on: every value has one owner, so a program needs no
garbage collector. See [Compiling](#compiling).

### Generics

A record, variant or function can be written once for any type. The type parameters are listed
after its name.

```
record Pair<A, B>
    first: A
    second: B
end

variant Tree<T>
    leaf
    node(left: Tree<T>, value: T, right: Tree<T>)
end

function swap<A, B>(move pair: Pair<A, B>) returns Pair<B, A>
    return Pair(first: move pair.second, second: move pair.first)
end

function empty<T>() returns List<T>
    return []
end
```

The types are worked out from the values given, or from the type the result must have. When neither
says, the checker asks for them to be written after the name. It never looks further than the call
and where its result goes.

```
const pair = Pair(first: 1, second: "one")     // a Pair<Integer, Text>
const flipped = swap(pair.copy())              // a Pair<Text, Integer>
const names: List<Text> = empty()              // `T` is Text, from the declared type
var numbers = empty<Integer>()                 // nothing to work it out from, so it is written
const nobody = Tree<Text>.leaf
const keep = identity<Integer>                 // a generic function used as a value
```

| Rule | Detail |
|---|---|
| What a `T` allows | A value whose type is a type parameter can be moved, lent, stored, returned and copied with `.copy()`. `==`, `<`, placing it in text, using it as a map key and `contains` are rejected, because not every type has them, unless a `where` line asks for the interface that gives them (see [Interfaces](#interfaces)). |
| Ownership | A `T` is treated as a value with one owner, even when the function is called with an `Integer`. Generic code writes `move` and `.copy()` as it would for a list. |
| Checked once | A generic function is checked once, for every type it could be given. A call can only be wrong in its arguments, never somewhere inside the function. |
| Compiled per type | The compiler makes one copy of a generic function for each set of types it is used with, so generic code runs as fast as code written out by hand. |

`examples/generics.primer` has a stack, a sorted tree and `zip` written this way.

### Interfaces

An interface says what a type can do. It lists functions by their first line, with `self` standing
for a value of whichever type implements it.

```
interface Shape
    function area(self) returns Integer
    function name(self) returns Text
end

record Square implements Shape
    side: Integer
end

function area(self: Square) returns Integer
    return self.side * self.side
end

function name(self: Square) returns Text
    return "square"
end
```

A type lists its interfaces after `implements`, where it is declared, so a reader sees all of them in
one place. Nothing is matched silently by name. Functions that take `self` may share a name when they
are for different types, so `Square` and `Circle` can each have an `area`.

Generic code asks for an interface with a `where` line under its first line. That is what allows it to
call the interface's functions on a value of type `T`:

```
function total<T>(shapes: List<T>) returns Integer
    where T is Shape
    var sum = 0
    for shape in shapes
        sum = sum + shape.area()
    end
    return sum
end

function largest<T>(items: List<T>) returns T?
    where T is Comparable and Showable
    ...
end
```

| Rule | Detail |
|---|---|
| Matching | The checker confirms a type has every function its interfaces list, with the same parameters, `change` and `move`, and result. The message shows the exact first line to write. |
| Effects and failures only shrink | A function may use fewer effects than the interface lists and need not fail, but never the other way round. An interface function with no `uses` line is a promise that no implementation touches the outside world. |
| One `where` line per type parameter | Several interfaces are joined with `and`. Records and variants can have `where` lines too: `record Tally<K>`, then `where K is Hashable`. |
| Calls | `total<Text>` is rejected at the call: "`total<Text>` needs `Text` to be `Shape`." |
| Speed | The compiler makes one copy of the generic function per type, so a call through an interface is an ordinary call. |

An interface is also a type. A value of that type can be any type that implements the interface, so
one list can hold different types:

```
var shapes: List<Shape> = [Square(side: 2), Circle(radius: 1)]
shapes.add(Oblong(width: 2, height: 5))
shapes.add(move my_square)                  // a named value is given away, as for any list
for shape in shapes
    console.print("{shape.name()}: {shape.area()}")
end

function describe(shape: Shape) returns Text    // takes a Square, a Circle, or a value from the list
```

| Rule | Detail |
|---|---|
| Becoming an interface value | A value is accepted wherever its interface is wanted: an argument, a result, a field, a list item, a declared type. The type must list the interface after `implements`. |
| What can be done with one | Call the interface's functions, lend it, move it, and `.copy()` it. Its fields cannot be read, and it cannot be compared with `==`, placed in text or used as a map key, because the interface does not promise those. A function added to the interface is the way to get more. |
| `change` and `move` | An interface function with `change self` changes the value in place; one with `move self` takes it. |
| A list stays what it is | A `List<Square>` is not a `List<Shape>`. A list that should hold several types is declared as `List<Shape>` where it is made. |
| Two ways to use an interface | `function f<T>(x: T)` with `where T is Shape` is compiled once per type and calls directly. `function f(x: Shape)` is compiled once, and each call looks up the function for the value it is given. Generic code also accepts the interface itself: `total(shapes)` works for a `List<Shape>`. |
| Which type it is | `shape is Square` is true if the value is a `Square`. `shape as Square` gives it as a `Square?`, which is `nothing` if it is of another type: `if const square = shape as Square`, and `square.side` can be read. Both are only for a value of an interface, and a type that lists that interface. A function added to the interface is the better way when every type has an answer. |
| Built-in interfaces | `Equatable`, `Comparable`, `Hashable`, `Showable` and `Json` can only be asked for with `where`. They are not types. |

Five interfaces are built in:

| Interface | Gives | Which types have it |
|---|---|---|
| `Equatable` | `==`, `!=`, `contains` | Every type whose parts all have it: everything except functions. Records and variants have it without saying so. |
| `Showable` | `"{value}"` in text | The same. |
| `Comparable` | `<`, `<=`, `>`, `>=`, `sort` | `Integer`, `Decimal`, `Float`, `Text`, `Boolean`, `Byte`, the whole numbers of a fixed size, and any record or variant that lists it and has `function compare(self: Item, other: Item) returns Integer` (negative, zero or positive). |
| `Hashable` | use as a `Map` key | `Integer`, `Text`, `Boolean`, `Byte`, the whole numbers of a fixed size, and any record or variant that lists it, provided every field is `Hashable`. |
| `Json` | `json.encode` and `json.decode` | The numbers, `Text`, `Boolean`, a `List`, `Set` or `Queue` of them, a `Map` with `Text` keys, `T?`, and any record or variant that lists it, provided every field is `Json`. See [JSON](#json). |

A map or a set of more than eight keys hashes them with SipHash-1-3, keyed by a secret drawn anew for
each run, so whoever chooses the keys, as the headers of a request or the names in a JSON object, cannot
make them fall in one place of the map and make it slow. One of eight keys or fewer has no hashes: a key is
compared with each of them, which costs less than its hash, and which no choice of keys can slow either.

A record or variant can have its own `==`, text form or hash in place of the ones made from its fields.
It lists the interface and writes the function, as for
`Comparable`:

```
record Item implements Hashable, Showable
    name: Text
    seen: Integer    // not part of what an Item is
end

function equals(self: Item, other: Item) returns Boolean    // for `==`, `!=`, `contains`, map keys
    return self.name == other.name
end

function hash(self: Item) returns Integer                    // for map keys and sets
    return self.name.length()
end

function show(self: Item) returns Text                       // for "{item}"
    return "item {self.name}"
end
```

| Rule | Detail |
|---|---|
| Only when listed | `equals` is used if the type lists `Equatable` or `Hashable`, `show` if it lists `Showable`, `hash` if it lists `Hashable`. A function with that first line on a type that does not list the interface is an error, never silently used or passed over. A type that lists the interface without the function keeps the one made from its fields. |
| Everywhere | `==`, `!=`, `contains`, lists, sets and maps of the type, and text, all use it, also inside other types. |
| Pure | No `uses` and no `fails`: values are compared and shown everywhere, also in examples and inside `atomically`. |
| `equals` with `hash` | A `Hashable` type writes both or neither, so that equal values have the same hash. The checker cannot see that the two agree: that is the writer's part. |

`examples/interfaces.primer` puts three kinds of invoice line behind one interface, and keeps them
in one list.

An interface can have type parameters, as a record can:

```
interface Container<T>
    function first(self) returns T?
    function add(change self, item: T)
end

record Shelf implements Container<Book>        // its `first` gives back a Book?, its `add` takes a Book
    books: List<Book>
end

record Bag<T> implements Container<T>          // a Bag<Integer> is a Container<Integer>
    items: List<T>
end

function first_of<C, T>(thing: C) returns T?
    where C is Container<T>                    // `first_of(shelf)` makes T a Book
    return thing.first()
end

var stores: List<Container<Book>> = [Shelf(books: []), Bag<Book>(items: [])]
```

| Rule | Detail |
|---|---|
| Implementing | `implements Container<Book>` gives each type argument, and the type's functions are compared with the interface's with `Book` for `T`. A type implements an interface once. |
| `where` | `where C is Container<T>`: a call works `T` out from what `C` implements, and says so when a `T` that is written out does not fit. |
| As a type | `Container<Book>` holds any value whose type implements `Container<Book>`. A `Shelf` is not a `Container<Magazine>`, and `Container` without its type arguments is not a type. |

The words `interface`, `implements`, `where`, `is` and `as` only have a meaning in these positions. They are
not reserved, so they can still be used as names.

### Anonymous functions

A short function can be written at the place it is used, instead of being given a name elsewhere:

```
const limit = 1000
const large = orders.filter(function(order) order.pence >= limit)
const names = large.map(function(order) order.customer.copy())
```

After the parameters comes the value the function gives back. A longer body goes on the following
lines and is closed by `end`:

```
each(orders, do: function(order)
    if order.paid
        console.print("{order.customer}: paid")
    else
        console.print("{order.customer}: owes {order.pence}")
    end
end)
```

| Rule | Detail |
|---|---|
| Types | The parameters are written without types, and there is no `returns`. Both come from the function the anonymous function is passed to: `filter` on a `List<Order>` calls it with an `Order` and expects a `Boolean`. Generic functions work their type parameters out from what it gives back. |
| Where | Only as an argument, where a call takes a function. It cannot be stored in a `const`, a field or a list, and cannot be returned. Write a named function for those. |
| Values around it | It can read the constants, variables and parameters of the function it is written in. It cannot change them or give them away. Values it makes itself are its own. |
| Effects | It may use the effects on the `uses` line of the function it is written in. The function it is passed to does not need to list them. |
| Failures | It cannot fail. A call inside it that can fail is handled there with `else`. |
| `return` | Inside a body of several lines, `return` leaves the anonymous function, not the function around it. `break` and `continue` do not reach a loop outside it. |

Because an anonymous function reads values that only exist while the surrounding function runs, a
function that is **given** a function may call it or pass it on to another function, but may not
store or return it:

```
function keep(step: function(Integer) returns Integer) returns Rule
    return Rule(apply: step)      // error: `step` was given to this function to call
end
```

Named functions are still ordinary values. `Rule(apply: double)` stores one, and a stored function
can be passed anywhere a function is taken.

**A function that uses effects is a value too**, of a type that says what it uses. And a function
that runs one it is given, whatever that one uses, says `uses what job uses`:

```
// Runs `job` on every number, each in a task of its own.
function run_all(job: function(Integer) returns Integer, count: Integer) returns List<Integer>
    uses what job uses
    ...

run_all(double, count: 3)          // uses nothing
run_all(size_of_file, count: 2)    // uses what `size_of_file` uses: the caller declares `files`
```

In a function type, the effects come after `returns`, written as on a function's `uses` lines, scopes
and all:

```
function shout(text: Text) returns Text
    uses console
    console.print(text)
    return text.to_upper()
end

function apply(f: function(Text) returns Text uses console, text: Text) returns Text
    uses console                          // calling `f` uses what its type allows
    return f(text)
end

record Rule
    step: function(Text) returns Text uses console
end
```

The rules for both:

| Rule | Detail |
|---|---|
| What fits | A function fits a function type if it uses no more than the type allows. A function with no effects fits any type with the same parameters and result, and `files under "public/reports/"` fits `uses files under "public/"`. One that uses `files` anywhere does not fit `files under "public/"`: the message says so. |
| Calling one | Whoever calls a function value declares what its type allows, as for calling the function itself. When the type has no scope for an effect and the caller has one, the caller's scope holds for the call while the program runs. |
| Passing one on | Handing a function on does not use its effects: only a call does. `primer check --effects` still counts what such a function touches, for the function that hands it on. |
| `map`, `filter` and the like | They call the function they are given at once, as part of the call, so it may use any effects, and the function that calls `map` declares them, as it would for an anonymous function. |
| Where the effects end | In a list of parameters, the effects of a type end at a comma that is followed by anything other than the name of an effect: `f: function() uses clock, console, count: Integer`. |
| Whatever it is given | A function that runs a function it is given, without knowing what that one does, says so: `uses what job uses`. `job` then takes a function that uses anything, and a call of this function uses what the function given as `job` uses, which its caller declares, scopes and all. Inside, `job` can be called, given to a task, or given on to a function that says the same of its own parameter. It cannot be given where a type lists fixed effects. |
| Not yet | A function that can fail, or that changes or takes its argument (`change`, `move`), is still not a value. A function value with effects cannot be called inside `atomically`, and one with no scope cannot be given to `map` from a function that has one: give `map` an anonymous function that calls it. |

`examples/anonymous.primer` reads a list of orders and reports on them.

### Effects

A function that touches the world outside the program says how, on `uses` lines under its signature:
`uses console, files`. A function with no `uses` line only computes from its arguments, and so does
everything it calls. The checker holds every function to its lines.

| Effect | What it covers |
|---|---|
| `accelerator` | The GPU of a Mac, and its Neural Engine: `primer.accelerator`. What a program for the GPU does is not checked. |
| `clock` | The time and sleeping: `primer.clock`. A secure connection needs it too, to check the dates of certificates. |
| `console` | Printing, and reading what is typed: `primer.console`. |
| `environment` | Environment variables and the program's arguments: `primer.environment`. |
| `files` | Files and folders: `primer.files`. |
| `foreign "library"` | Functions of a C library, which the checker cannot see into: see [Calling C](#calling-c). |
| `hardware` | Reading and writing the machine's memory and its devices by their addresses: `primer.hardware`, as a kernel does. |
| `hypervisor` | Creating and running hardware-virtualized microVMs: `primer.hypervisor` (Apple `Hypervisor.framework` on macOS, `/dev/kvm` on Linux). |
| `log` | Writing to the log: `primer.log`. See [Logging](#logging). |
| `network` | Connections: `primer.network`, and `primer.http` and `primer.https` on top of it. |
| `process` | Running other programs: `primer.process`. |
| `random` | Random numbers and bytes: `primer.random`. A secure connection needs it too, for its keys. |

| Rule | Detail |
|---|---|
| Callers | A function lists the effects of everything it calls, and the call is refused otherwise: `` `console.print` uses `console`, but function `greet` does not declare it. Add `uses console` under its signature. `` |
| Never more | Listing an effect that the function never needs is an error, so a `uses` line never claims more than the function does. |
| What it may touch | A `uses` line can say which files, hosts or variables: `uses files under "reports/"`. See [Scoped effects](#scoped-effects). |
| Function values | A function type says what its functions may use, and a function that runs whatever it is given says `uses what job uses`. See [Anonymous functions](#anonymous-functions). |
| Tasks | A task uses the effects of the function it runs, and the function that starts it lists them. |
| Examples | An `example` line cannot call a function that uses an effect, other than `log`, `clock`, which is the virtual clock of `primer test`, `files`, in a folder of the example's own, and `environment`, which holds only what the example is given: see [examples that use files and the environment](#examples-that-use-files-and-the-environment). |
| The report | `primer check --effects` lists what the whole program can touch. |
| Writing the lines | [`primer fix`](#fixing-first-lines) adds the effects a function is missing and takes out the ones it never needs. |

### Scoped effects

A `uses` line can say not only that a function uses an effect, but what it may touch.

```
function read_note(name: Text) returns Text fails FileError
    uses files under "notes/"
    return try files.read("notes/{name}")
end

function main()
    uses console
    uses files under "notes/", "config/"
    uses environment only "HOME"
    ...
end
```

`read_note` can read and write inside the folder `notes` and nowhere else, whatever `name` holds. A
reader, or a reviewer of code written by an AI agent, learns that from the signature alone.

| Effect | Scope | Meaning |
|---|---|---|
| `files` | `under "notes/", "config/"` | Read and write only inside these folders. A folder is counted from the folder the program runs in. `"./"` is that folder itself. |
| `environment` | `only "HOME", "USER"` | Read only these variables. `environment.arguments()` is always allowed. A program that the function starts is given these variables and `PATH`, and no others. |
| `network` | `to "api.example.com"` | Connect only to these hosts. `"*.example.com"` stands for every name that ends in `.example.com`, and `"*"` for every name. A name that leads to an address inside the machine or its own network is refused unless the scope names that address: see below. |
| `process` | `running "git", "make"` | Start only these programs. A program is allowed by the name it is run under: `"git"` does not allow `"/usr/bin/git"`. What a started program does is not held to the function's other scopes: it is another program. |
| `foreign` | `"sqlite3", "m"` | Call only the C code of these libraries. The names are always there, with no word before them: see [Calling C](#calling-c). |
| `clock`, `console`, `log`, `random` | none | These take no scope. |

An effect with a scope has a `uses` line of its own, and a function can have several `uses` lines.
`uses files` alone still means any file. A scope is plain text with no `{...}` in it, so that it can be
checked before the program runs.

**Before the program runs,** the checker compares scopes:

| Rule | Detail |
|---|---|
| A call may touch less, never more | A function with `uses files under "reports/"` can call one with `under "reports/2026/"`, but not one with `under "config/"`. A function with `uses files` alone can call any of them. |
| A scope goes with a call | A function with a scope can call one with `uses files` alone, such as a function of a library. The caller's scope then holds for everything that call does, and is checked while the program runs. |
| Whole names | Folders are compared name by name: `"reports2/"` is not inside `"reports/"`. `"./reports"`, `"reports/"` and `"reports/x/.."` are the same folder. |
| Anonymous functions | An anonymous function has the scope of the function it is written in. |
| Tasks | A task has the scope of the function it starts, and is held to the scopes of the function that started it. |
| Interfaces | A function in an interface can have a scope, and each type's own function must fit inside it. |
| Nothing unused | Listing a folder that nothing in the function could need is an error, like `uses console` in a function that never prints. So is listing a folder that is inside another one in the same list. |
| Leaving the program's folder | A folder that starts with `/` or `..` is allowed, but `primer check` and `primer build` print a warning that names the function, since it is what a reader most needs to notice. |

**While the program runs,** each call of `files`, `environment.variable`, `network.connect` or
`network.listen` is checked against the scope of the function it is written in, because a path or a
host is often only known then.

| Call | Outside the scope |
|---|---|
| `files.read`, `files.write`, `files.read_bytes`, `files.write_bytes` | Fails with a `FileError`, such as ``Cannot read notes/../secret.txt: it is outside `files under "notes/"`, which is all this function may use``. The program goes on: a path often comes from input, and these calls can already fail, so the caller already handles it. |
| Every other function of `files` that can fail, such as `files.list` and `files.make_folder` | Fails with a `FileError` in the same way. |
| `files.exists`, `files.is_file`, `files.is_folder` | Gives `false`. |
| `environment.variable` | Gives `nothing`, as if the variable were not set. |
| `network.connect`, `network.listen` | Fails with a `NetError` that names the scope. |
| `network.connect` to a name that leads inside | Fails with a `NetError`: ``Cannot connect to api.example.com port 443: it leads to 10.0.0.5, inside this machine or its own network, and `network to "api.example.com"` names no such address (add "10.0.0.5" to the scope to allow it)``. |
| `process.run` | The program is given the variables of `environment only` and `PATH`, and no others. |

**A scope goes with a call.** A function with no scope can touch anything when `main` calls it
directly. Called from a function that has a scope, it is held to that scope, and so is everything it
calls in turn:

```
function save(path: Text, text: Text) fails FileError
    uses files                          // no scope: it goes wherever its caller may
    try files.write(path, contents: text)
end

function write_report(name: Text) fails FileError
    uses files under "reports/"
    try save("reports/{name}.txt", text: "...")     // fine
    try save("secret.txt", text: "...")             // fails: see below
end
```

```
Cannot write secret.txt: it is outside `files under "reports/"`, which is all that `write_report` and the functions it calls may use
```

So a library function does not have to know the scopes of the programs that use it, and a function's
scope is a promise about everything that happens during its calls, not only about its own lines.
Where several scopes are on the way to a call, every one of them holds.

This is how a program keeps a [package](#packages) to what it means it to touch. A package that says
`uses network` with no scope can connect to any host when nothing on the way to it gives a scope, so
`primer check` and `primer build` warn at each function of the program that lets it:

```
main.primer:11:10: warning: Function `main` lets the package `tool` use `network` with no scope, so `work.ping` may connect to any host. Give `uses network` a scope, as `uses network to "api.example.com"`, to keep the package to what the program needs.
```

The warning is for `files`, `network`, `process` and `environment`, and not for a package whose own
`uses` line has a scope, or one that is reached only through a function that has one.

The path that is checked is where the file really is. `..` is worked out, and so is every symbolic
link on the way, so a link inside `notes/` cannot lead out of it. And the file that is used is the one
that was checked: the path is worked out once, and reached from the folder of the scope part by part
without following a link. So a link that someone puts in the way after the check leads nowhere, and the
call fails.

**A name is not an address.** `uses network to "api.example.com"` allows a name, and whoever answers
for that name says where it leads. So a function with a `network` scope does not connect to an address
inside the machine or its own network, which is where a name from outside should never lead: the machine
itself (`127.0.0.1`, `::1`), the private networks (`10.…`, `172.16.…` to `172.31.…`, `192.168.…`,
`fc00::/7`, and `100.64.…` to `100.127.…`, which providers and VPNs share out), the addresses that are
good on one link only (`169.254.…`, where a cloud keeps what a machine may know about itself,
`fe80::/10` and `fec0::/10`), the networks kept for tests and for the protocols themselves (`192.0.0.…`,
`198.18.…` and `198.19.…`), the addresses of many machines at once and those not given out (`224.…` and
above, `ff00::/8`), and `0.0.0.0` and `::`. An IPv6 address that carries an IPv4 one is looked at as
that address: `::ffff:10.0.0.5`, `::10.0.0.5`, `64:ff9b::10.0.0.5` (of NAT64, whose own
`64:ff9b:1::/48` is inside too) and `2002:a00:5::` (of 6to4) are all `10.0.0.5`. The scope allows such
an address by naming it: `"localhost"` for the machine itself, or the address, as in
`uses network to "db.example.com", "10.0.0.5"`. The address is looked at where the connection is made,
so the name cannot lead elsewhere in between. `uses network` alone connects anywhere, and
`network.listen` is not held to this: a server listens on the machine's own addresses.

**Every name, and nothing inside.** `uses network to "*"` allows any name, for a program that connects
to hosts it is told about as it runs, such as a tester or a crawler, whose hosts strangers may choose.
What it does not allow is the list above: a name that leads inside is refused, however the address is
written, so that someone who chooses the host cannot make the program reach this machine or its
network. Inside addresses the scope names are allowed as always, as in `uses network to "*", "localhost"`.
A function with `"*"` cannot call one whose scope names a place inside (`"localhost"`, `"10.0.0.5"`):
that would allow more than `"*"` does.

**A started program is another program.** `uses process running "git"` says which programs may be
started. What `git` then reads, writes and connects to is not checked: no scope of the function holds
for it, except that it is given only the variables of `environment only`. The permissions report says
so.

**The permissions report.** `primer check --effects` lists what the whole program can touch: `main`
and every function that it can reach.

```
$ ./primer check --effects examples/scoped_effects.primer
console
environment only NOTES_AUTHOR
files under examples/notes/
```

A program that can start other programs has one more line, since nothing above holds for them:
`not checked: what the programs it starts do`.

An effect is listed without a scope if any function that can be reached uses it without one, and is
not held to a scope by every function that calls it. The
report shows what the program's functions really touch: in the example, `main` declares
`files under "examples/"` so that it can call the others, but every call of `files` is in a function
held to `examples/notes/`.

`examples/scoped_effects.primer` is a small program that reads notes and refuses to be led out of
their folder.

### Examples that use files and the environment

An example can try a function that reads and writes files. It runs in a folder of its own, made empty
for it, as the folder the program runs in. The files it needs are written after it with `with files`, and
what it must leave there with `leaves files`: each a map from a path in that folder to what the file holds.
An example can also read environment variables, and sees only those it is given with `with environment`; say what it
prints, with `prints`; and use random numbers, which are the same each time it is tried.

```
function read_note(name: Text) returns Text fails FileError
    uses files under "notes/"
    example try read_note("a.txt") == "hi" with files ["notes/a.txt": "hi"]
    example (read_note("b.txt") else "none") == "none"
    example (read_note("../secret.txt") else error.message).contains("outside")
    return try files.read("notes/{name}")
end

function save_note(name: Text, text: Text) fails FileError
    uses files under "notes/"
    example try save_note("a.txt", text: "hi") leaves files ["notes/a.txt": "hi"]
    example try save_note("a.txt", text: "new") with files ["notes/a.txt": "old"] leaves files ["notes/a.txt": "new"]
    if not files.is_folder("notes")
        try files.make_folder("notes")
    end
    try files.write("notes/{name}", contents: text)
end
```

| Rule | Detail |
|---|---|
| A folder of its own | Each example runs in a new, empty folder in the machine's temporary folder (`TMPDIR`), which is the folder the program runs in while it does, and which is removed when it ends. What one example writes, the next does not see. |
| Nothing outside it | Every call of an example carries a scope of its folder, as `files under "./"` would: a path that leads out of it, with `..`, from `/` or through a link, is refused with a `FileError`, as one outside a scope is. So an example cannot read or change another file of the machine, and whether it holds depends only on what it was given. The function's own scopes hold inside the folder too. |
| `with files` | A `Map<Text, Text>` after the example: each path, counted from the example's folder, and what the file holds. The folders on the way are made. A path that leaves the folder stops the example. |
| `leaves files` | A `Map<Text, Text>` after that: each file must hold just that when the example ends, or the example does not hold, and is said with the first that does not, such as ``(notes/a.txt holds "hi", and `leaves files` says "bye")``. Other files may be there too. The example is then a call that gives nothing back, or true or false, which must also be true. |
| `try` | An example can pass a failure on with `try`: then it does not hold, and is said with what it failed with, such as `(failed: Cannot read notes/b.txt: No such file or directory)`. This is for any example, also one that uses no files. |
| Every function of `files` | They are the real ones, on the files of the example's folder: `list`, `remove`, `rename`, `make_folder` and the others work as in a program. |
| `with environment` | A `Map<Text, Text>` of the variables the example sees: `example greeting() == "Hello, ada" with environment ["USER": "ada"]`. No other variable is set in an example, whatever the machine has, and a scope such as `environment only "USER"` still hides the others. It is written with `with files`, in either order, before `leaves files`. |
| `prints` | A `Text` after the example, with `leaves files` in either order: what it must print, with the line end after its last line left out, as `example greet("ada") prints "Hello, ada"`. What an example prints is kept and compared, and not written out, also when it has no `prints`; what it says on the error output is not written out either, and it has nothing typed to it, so `console.read_line` gives `nothing`. An example that prints something else is said with what it printed, such as ``(printed "Hello, ada", and `prints` says "Hello, bob")``. |
| Random numbers | An example can call a function that uses `random`. Its numbers, and the bytes of `random.secure_bytes`, are the same each time it is tried, from a start of their own, so that whether it holds does not change from one try to the next. They are not secure in an example. |
| The other effects | An example still cannot call a function that uses `network` or `process`. |
| Several steps | An example is one expression, and each runs in a folder of its own. Steps that build on each other go in a function of their own, whose example tries them all: see below. |

**Several steps.** A private function can do the steps one after the other, and its own example tries them
in its folder:

```
// Several steps: save two notes, change one, and read both back.
function notes_round_trip() returns Boolean fails FileError
    uses files under "notes/"
    example try notes_round_trip() leaves files ["notes/a.txt": "hi again", "notes/b.txt": "bye"]
    try save_note("a.txt", text: "hi")
    try save_note("b.txt", text: "bye")
    try save_note("a.txt", text: "hi again")
    return try read_note("a.txt") == "hi again" and try read_note("b.txt") == "bye"
end
```

It is checked as every function is, and `primer doc` does not show it, as it is not `public`. A built program
leaves it out, as nothing calls it.

### Secrets

A key, a password or a token is a value that must not end up in a log, be compared in a way that tells
how much of it was right, or be left in memory that is given back. A record that holds one is declared
`secret record`:

```
secret record ApiKey
    bytes: Bytes
    owner: Text
end

function send(request: Bytes, key: ApiKey) returns Bytes
    uses console
    console.print("signing for {key.owner}")       // a field is named, and then it is an ordinary value
    console.print("with {key}")                    // error: `ApiKey` is a secret record, so it cannot be placed in text
    return crypto.hmac_sha256(key.bytes, data: request)
end
```

| Rule | Detail |
|---|---|
| Not shown | A secret cannot be placed in text: `"{key}"` is an error, and so there is no way to print or log one whole. What may be shown is named: `key.owner`. |
| Not compared | `==` and `!=` are errors. They stop at the first difference, and the time that takes tells how much was the same. What is in a secret is compared with a function that takes the same time whatever the values are, such as `crypto.same(a.bytes, b: b.bytes)`. |
| Not copied | `.copy()` is an error: a secret is in one place. It is lent to the functions that use it, or given away with `move`. |
| What holds a secret | A record or a variant with a secret among its fields holds a secret, and so does a list of them, and the same three rules hold for it. Its other fields are read as usual. |
| Where it can be | In a variable, a parameter, a result, a field of a record or a variant, a `T?`, and a list. A list of secrets has the functions that neither copy nor compare: `add`, `insert`, `remove_at`, `take_at`, `any`, `all`, `length`, `is_empty`. An item is read where it is, with `keys[0]` or `for key in keys`, and leaves the list with `take_at`. |
| Where it cannot be | In a map, a set, a queue or a channel, or as the type a generic record or function is used with: those copy and compare their values without a word in the program saying so. A type that holds a secret cannot `implements` an interface, and a function cannot `fails` with one, since a failure that nothing handles is shown. A secret record has no type parameters. |
| Wiped | When a secret record is given back, the memory of everything in it is filled with zeros first: its bytes, its texts, its lists, and the record itself. So is a field that another value replaces. Memory that is given back otherwise keeps what was in it until something else is put there, and the next allocation, a core file or the swap can show it. |
| Wiped around it | While a function runs that takes a secret or returns one, every value that is given back is wiped, in that function and in the ones it calls: the working values of the arithmetic are made from the secret. So a function that is handed a password as a secret wipes all it computes with. |

`secret` is not a reserved word: it means this only before `record`.

What wiping does not reach: a copy of a field that the program makes itself (`key.bytes.copy()` is an
ordinary `Bytes`), values that a function works with when it neither takes nor returns a secret, the
stack and the registers of the processor, a program that is stopped by a mistake or killed, and a
task that a mistake stops, whose memory is not given back at all.
`primer.crypto`'s keys and a `tls.Session` are secret records. `examples/secrets.primer` keeps a ring
of keys and signs a request with one.

#### Secrets from outside the program

A secret record keeps a secret safe once the program has it. Where the secret comes from is as it was:
a variable of the environment, a file that the system puts there for the program, or a `.env` file
beside it. `primer.secrets` reads from each of them straight into a secret record, so that no part of
the program has the secret as ordinary text on the way:

```
import primer.secrets

function main()
    uses console, environment, files
    if const key = secrets.from_variable("API_KEY")             // a secrets.Secret?
        console.print("a key of {key.bytes.length()} bytes")
        console.print("{key}")                                  // error: it cannot be placed in text
    end
    const signing = secrets.from_file("/run/secrets/signing-key") else return
    const password = secrets.from_first_line("password.txt") else return
    const token = secrets.from_env_file(".env", name: "TOKEN") else return
end
```

| Function | What it reads |
|---|---|
| `secrets.from_variable(name)` | A variable of the environment. `nothing` if it is not set, or is set to nothing. It needs `uses environment`. |
| `secrets.from_file(path)` | The bytes of a file, as they are: for a key that is kept as bytes. It fails with a `secrets.SecretError` if the file cannot be read or is empty. It needs `uses files`, as the next two do. |
| `secrets.from_first_line(path)` | The first line of a file, without its line end: for a token or a password that is kept as text, which an editor puts a line end after. |
| `secrets.from_env_file(path, name:)` | The value of one name in a file of `NAME=value` lines, as a `.env` file is. `nothing` if the name is not in the file, or has nothing after its `=`. |
| `secret.reveal()` | The secret as ordinary text, to put in a header or hand to a command. It fails for a secret that is not text. This is where a secret leaves the care of the language, so it is the word to search a program for. `secret.bytes` are its bytes. |

| Detail | |
|---|---|
| A file of `NAME=value` lines | Spaces around the name and around the value are left out, and so is `export` before the name. A value between two `"` or two `'` is what is between them. Nothing else in a value means anything: a `#`, a `$` and a `\` are themselves. A line that is empty or begins with `#` is passed over. When a name is there more than once, the last one counts. Any other line fails. |
| What a message says | A `SecretError` names the variable, the file and the number of the line, and never what was in them. |
| A secret that holds nothing | Is not a secret: a variable that is set to nothing counts as not set, and an empty file fails. A program that went on with an empty key would look as if it had one. |
| Wiped on the way | The text and the bytes that are read on the way are wiped, and the file is read straight into the bytes of the secret, with no other memory in between. After `from_file` there is one copy of the secret in the program's memory: the secret. |
| What stays | The environment of a program is memory too, and a variable stays in it for as long as the program runs: `from_variable` cannot take it out. The file stays on the disk. A [recording](#record-and-replay) holds everything the program reads, secrets among them, which is why it is written for its owner alone. |

### Tasks

`together` opens a block, `start` runs a call as a task, and the block's `end` waits for every task
that was started in it. Tasks run at the same time, on several processor cores in a compiled program.

```
function fetch_all(urls: List<Text>) returns List<Page> fails NetError
    uses network
    var pages: List<Page> = []
    try together
        for url in urls
            start fetch(url)
        end
    end into pages
    return pages
end
```

A task is an ordinary function call: nothing about `fetch` says it will be run this way. Because the
block waits, no task outlives the function that started it, and whatever the block lends its tasks is
still there when they finish.

| Rule | Detail |
|---|---|
| `start` | Only inside a `together` block, including in its loops and `if`s. It takes a call of one of the program's own functions, with or without a dot. |
| Results | `end into results` adds what the tasks returned to a `var` list, in the order the tasks were **started**, whichever finished first. Every task must return what the list holds. Without `into`, what the tasks return is dropped. |
| Failures | If a task fails, the tasks that have not finished are stopped, the block fails with the first failure, and `into` stores nothing. A block that can fail says what happens then, like a call: `try together` passes the failure on, and `end else return`, `end else fail Other(...)` or `end else` with a block of statements handles it, with `error` as the failure. All tasks of one block fail with the same type. |
| Lending | A value that is only read can be lent to several tasks at once. Until the block ends, nothing may change it or give it away, and the checker enforces that. It must be made before the block: a value made inside could be gone before the task finishes, so pass a copy. |
| Moving | A `move` argument, or a value made in the call itself, belongs to the task. |
| Functions | A task can be given a function: a named one, `start serve(move connection, answer: notes_answer)`, one that was given to this function, or an anonymous one. What an anonymous one reads is lent to the task: it is made before the block and does not change until it ends. An `Integer` or the like is copied, so the variable of a loop inside the block will do. |
| No `change` | A task cannot be given a value to `change`, because two tasks could then change the same value at once. Have the task return the new value and collect it with `into`. |
| Leaving | A `together` block is only left at its `end`. `return`, `fail`, `try`, and a `break` or `continue` of a loop around it are not allowed inside, because its tasks would still be running. |
| Effects | A task uses the effects of the function it runs, and the function that starts it lists them, as for any call. |
| `at most` | `together at most 8` lets at most 8 of the block's tasks run at once. The others wait, and begin in the order they were started as tasks end. The limit is any Integer of 1 or more, worked out once. A task that is waiting for a channel still takes up a place. |
| `within` | `together within 5.0` gives the block 5.0 seconds, a `Float`. If the block has not ended by then, its tasks are stopped, `into` stores nothing, and the `timeout` clause runs. The function says `uses clock`. See [time limits](#time-limits). |
| A mistake in a task | A number that does not fit, a place outside a list, anything that stops the program, stops it from a task too, unless a block says otherwise with a `stopped` clause: `end stopped return`. Then the block ends and the program goes on. See [when a task stops the program](#when-a-task-stops-the-program). |
| Stopping | A task that is stopped stops at its next call that uses an effect, its next `start`, the end of its next `together`, or when it sleeps, or sends to or receives from a [channel](#channels). It leaves each function it is in as a failure would, and what it owns is freed: a value it was sending and had not sent, the results of its own blocks, and what is written in its `atomically` blocks, which is not kept. A task that only calculates runs to its end, and its result is dropped. |

**A `together` block is not a transaction.** Stopping a task does not undo what it has already done:
a file it wrote stays written, and a line it printed stays printed. Only the results are all or
nothing. A block whose tasks use no effects is all or nothing altogether.

Tasks need no locks, and a program with tasks cannot have a data race. That follows from ownership:
a value that a task can change has that task as its only user, and a value shared between tasks cannot
be changed by anyone until the block ends.

`primer run` and `primer test` run tasks one at a time and switch between them only at the points
where a task can be stopped, always in the same order. A test with tasks gives the same result every
time. A program made with `primer build` runs tasks on real threads, as many at once as the machine has
cores, so tasks that print may print in a different order on each run. Results collected with `into`
are in the same order either way.

A built program runs its tasks one at a time too when it is started with `PRIMER_TASKS=in-turn`. With
`PRIMER_TASKS=no-waiting` it also has a clock that starts at 0.0 and does not wait: when every task is
asleep or waiting for a time, the clock jumps to the earliest of those times. Sleeping and timeouts
then take no time, so a test of a program that waits an hour is over at once, and goes the same way
every time. `PRIMER_TASKS=no-waiting primer run program.primer` does the same for `primer run`.

`examples/tasks.primer` summarises documents in parallel.

#### Time limits

```
function fetch_all(urls: List<Text>) returns List<Page> fails NetError
    uses clock, network
    var pages: List<Page> = []
    try together within 5.0
        for url in urls
            start fetch(url)
        end
    end into pages timeout fail NetError(message: "took too long")
    return pages
end
```

A block with `within` ends with a `timeout` clause, which says what happens when the time is up. Like
`else`, it has to leave: `timeout return`, `timeout return value`, `timeout fail Problem(...)`, or
`timeout` with a block of statements on the following lines, closed by `end`. Running out of time is
not a failure of a task, so it has no `error`, and `try` does not pass it on.

| Rule | Detail |
|---|---|
| The limit | A `Float` number of seconds, worked out once, before the block. With 0.0 or less the block's tasks never begin. |
| Timing out | The block times out if the time is up before its `end` is done: every task ended, and the block's own code too. The tasks that are still running are stopped, as after a failure. |
| Failure or timeout | Whichever comes first. After a failure the `else` or `try` deals with it, and after a timeout the `timeout` clause does. With both, `else` is written first: `end else return timeout return`. |
| The block's own code | Only tasks are stopped. Code in the block itself runs on to the `end`, and then the `timeout` clause runs. |
| Blocks inside | A block that times out also stops the blocks its tasks are in. A block inside may have a shorter limit of its own. |
| With `at most` | `together at most 8 within 5.0`. |

`primer.clock` gives the time in seconds as a `Float`: `clock.now()` is the time since the start of
1970, and `clock.sleep(seconds)` waits. A task that sleeps lets the others run.

`examples/time_limits.primer` asks three shops for a price and gives up on the slow one.

#### Ctrl-C and signals to end

A program that runs until it is told to stop, such as a server, can stop tidily: a `together` block
says what happens when the program is interrupted, with Ctrl-C or with a signal to end (SIGTERM, which
is what a service manager or `kill` sends).

```
function main() fails NetError
    uses console, network
    const listener = try network.listen("localhost", port: 8080)
    try together
        start serve(listener)
    end interrupted
        console.print("stopped taking callers")
    end
end
```

| Rule | Detail |
|---|---|
| What stops | The block's tasks are stopped, as when a block runs out of time: each at its next call that uses an effect, its next `start`, the end of its next `together`, or when it sleeps or waits for a channel. A task waiting for a caller (`accept`) or for the network stops at once. |
| The block's own code | Is not stopped, as with `within`: it runs on to the `end`. So a loop that waits for callers belongs in a task, as `serve` is above, not in the block itself. |
| The clause | Runs after the block's own code has reached its `end`. Like `timeout`, it can `return`, `fail`, or be a block of lines, which may go on to the lines after the block when the block has no `into`. |
| Where it is written | After every other clause: `end else return stopped return timeout return interrupted return`. |
| Several blocks | Every block with an `interrupted` clause that is running is interrupted. |
| No such block | Ctrl-C ends the program as it always did, with the status of the signal (130 for Ctrl-C), after removing its [temporary files and folders](#temporary-files-and-folders) and writing out what it printed. |
| Twice | A Ctrl-C that comes while the blocks are already stopping, or while the clause runs, ends the program. |
| Programs it starts | Are not held to this: Ctrl-C reaches them as it always does. |
| In the background | A shell script that starts a program with `&` has Ctrl-C ignored for it, for every program. SIGTERM still reaches it. |
| Recording | A recording says where the program was interrupted, and a replay is interrupted at the same place. |

SIGHUP, which a terminal sends when it is closed, ends the program and removes its temporary files.
SIGKILL (`kill -9`) cannot be seen by any program. A program that has to know which signal it was asks for
them by [`process.watch_signals`](#signals).

#### When a task stops the program

A mistake stops the program: `The program stopped at line 12: Index 9 is outside the list, which has 3
item(s).` That is right for a program that one person runs. In a server, the mistake is found by one
caller, and stopping the program takes the answers of all the other callers with it. A `together`
block can say what happens when one of its tasks stops the program:

```
function answer(request: Request, notes: List<Text>) returns Response
    uses log
    var answers: List<Response> = []
    together
        start worked_out(request, notes: notes)
    end into answers stopped
        log.error("a request stopped the server's work", fields: ["why": error.message, "line": error.line])
        return Response(status: 500, body: "The server made a mistake with this request.")
    end
    return answers[0].copy()
end
```

| Rule | Detail |
|---|---|
| The clause | After the block's `end`, and after `into` and `else` if it has them: `stopped return`, `stopped return value`, `stopped fail Problem(...)`, or `stopped` with a block of statements on the following lines, closed by `end`. A `timeout` clause comes after it. |
| What happens | The task ends where it is. The block's other tasks are stopped, as after a failure, `into` stores nothing, and the clause runs. The program goes on. |
| `error` | In the clause, `error` is a `Stopped`: `error.message` is what the program would have said (`Division by zero.`), and `error.line` is the line it would have named. |
| Leaving | After `into`, a block of statements has to leave, as an `else` does: the lines after it expect results that never came. Without `into` it may end, and the program goes on after the block. |
| Which block | The nearest block with the clause, going outwards: the block that started the task, then the block that started the task that block is in, and so on. If none has the clause, the program stops as before. |
| Where to write it | On the block that does one caller's work, not on the block whose own lines take the callers. The block ends with the first task that stops, and a block that has ended starts nothing more: its own lines run on to the `end`, and every task they start is stopped at once. A server with the clause on its accepting loop would serve nobody after one mistake, and still be running. The [web server](#a-web-server) shows the shape: each caller's task has a small block of its own with the clause. |
| Only tasks | The clause is for the block's tasks. A mistake in the block's own lines, between `together` and `end`, is not a task of the block: it goes to the blocks further out, or stops the program. |
| What is left | A block it was in the middle of ([`atomically`](#atomically)) writes nothing, and one that stopped because it could not put a file in place leaves no file under another name. As with any stopped task, what it had already written or sent stays. The memory the task held is not given back: a mistake can happen in the middle of any calculation, so the task cannot leave its functions as a stopped task does, and what it held stays in use until the program ends. A server that keeps meeting the same mistake keeps losing memory: the clause is for going on while the mistake is fixed. |
| Every task waiting | `Every task is waiting, so the program cannot go on` is taken by the clause of a block that one of the waiting tasks is in: its tasks are stopped, and the block goes on from its `end`. When the block's own lines are waiting too, stopping its tasks cannot help, and the program stops. |
| Not taken | Running out of room for calls while a value with very many values inside one another is freed is for the whole program, whatever a clause says. A function that calls itself without end is taken like any other mistake. |
| Record and replay | A replay takes the same way: the mistake happens again at the same place, and the clause runs again. |

**A `stopped` clause is not a way to handle what can go wrong.** That is what `fails` and `else` are
for, and the checker makes a caller deal with them. A stop is a mistake in the program, and the clause
is for keeping one mistake from ending the work of everybody else: tell the caller, write down where
it was, and go on. The mistake still has to be mended.

`examples/web_server/notes.primer` answers each caller this way, and has one mistake left in on
purpose to show it: `GET /api/notes/9` with fewer than nine notes is answered with 500, and the server
goes on.

### Channels

A channel carries values from the tasks that send to the tasks that receive, while they run.

```
const orders = Channel<Order>(capacity: 2)
const parcels = Channel<Parcel>(capacity: 0)
var collected: List<List<Text>> = []
together
    start collect(parcels)                  // receives until `parcels` is closed
    together
        start pack(orders, parcels: parcels)
        start pack(orders, parcels: parcels)
        orders.send(Order(number: 1, items: ["tea", "cups"]))
        orders.send(Order(number: 2, items: ["nails"]))
        orders.close()
    end
    parcels.close()                         // both workers have finished
end into collected

function pack(orders: Channel<Order>, parcels: Channel<Parcel>)
    for order in orders                     // until `orders` is closed and empty
        parcels.send(Parcel(number: order.number, label: order.items.join(", ")))
    end
end
```

| Rule | Detail |
|---|---|
| Making one | `Channel<Order>(capacity: 10)` names what the channel carries and how many values can wait in it. With `capacity: 0`, `send` waits until the value has been received. |
| `send` | Gives the value away, like a `move` argument: `orders.send(move order)`, or a value made in the call. A value is never in two tasks at once. `send` waits while the channel is full. |
| `receive` | Gives the next value, waiting for one if need be. It gives `T?`: `nothing` once the channel is closed and everything sent has been received. `const next = orders.receive() else return`. |
| `for` | `for order in orders` receives until the channel is closed and empty. Each value belongs to the loop, so it can be given away. |
| `close` | Says that nothing more will be sent. Whoever sends closes. Sending to a closed channel stops the program, and so does closing twice. |
| Sharing | A channel can be lent to any number of tasks at once, and declared with `const`: sending and receiving do not count as changing it. Each value goes to exactly one receiver. |
| One owner | A channel has one owner like any value, and is freed with whatever still waits in it when the owner goes away. It can be given away with `move` and returned from a function. It cannot be copied, compared or placed in text. |
| Where it lives | A channel is held by a variable or a parameter. It cannot be put in a list, map, record or variant, or be a type argument of a generic function. A function can still be written for channels of any type: `function drain<T>(values: Channel<T>)`. A function type may take or give back a channel, `function(Channel<Integer>, Integer)`: a function of it is lent one for a call, or hands one over as it returns, and keeps none. The same holds for a connection. |
| What it carries | Any type except a `T?` (`receive` could not tell `nothing` from closed), a function, or another channel. |
| Order | Values are received in the order they were sent. |

**When every task is waiting.** If every task is waiting for a channel and none can go on, the
program stops and says where each one is waiting:

```
The program stopped at line 23: Every task is waiting, so the program cannot go on.
    line 23 is waiting to receive from a channel
    line 41 is waiting to send to a channel (2 tasks)
```

The usual cause is a channel that nobody closes. This is found when the whole program is stuck, not
when only some of its tasks are. A block with a [`stopped` clause](#when-a-task-stops-the-program) takes
it when its tasks are among those waiting, as it takes a mistake in one of them.

`into` collects one result from every task of its block, so a block that mixes workers that return
nothing with a task that returns a value is written as two blocks, as above, or does the last step
in the block's own code: `sums.add(total(numbers))`.

In a compiled program each task is a thread of its own, and the system runs as many at once as the
machine has cores. `examples/channels.primer` is the program above.

#### select

`select` waits for the first of several channels to have a value, and runs the case for that channel.

```
function kitchen(counter: Channel<Order>, phone: Channel<Order>) returns List<Text>
    uses clock
    var cooked: List<Text> = []
    while true
        select
            case order from counter
                cooked.add("{order.dish} for table {order.table}")
            case order from phone
                cooked.add("{order.dish} to take away")
            case timeout after 1.0
                cooked.add("(a quiet moment)")
            else
                return cooked           // both channels are closed
        end
    end
    return cooked
end
```

| Rule | Detail |
|---|---|
| `case name from channel` | Receives one value, which belongs to the case, like the value of a `for` over a channel. The channels may carry different types. |
| `case send value to channel` | Sends `value` to `channel` when it has room, without waiting for the other cases. |
| Which case | If several channels are ready, the **first one listed** is taken, so the order of the cases is an order of importance. Otherwise `select` waits for the first ready channel. |
| Closed channels | A receive case on a closed, empty channel and a send case on a closed channel are never chosen. |
| `else` | Runs when every channel in the `select` is closed (and empty for receive cases), so that nothing more can happen. Every `select` has one. |
| `case timeout after seconds` | Optional, and written last. Runs when no value has come after that many seconds, a `Float`. The function then says `uses clock`. With `after 0.0` the `select` does not wait: it takes a value only if one is already there. |
| One case runs | Exactly one branch runs each time, and a `select` whose branches all leave can end a function, like an `if` with an `else`. |
| Stopping | A task that waits in a `select` can be stopped there, like one that waits in `receive`. |

A `select` with a timeout case is also how the code of a `together within` block itself waits for a
channel without being left waiting when the block's time is up.

`examples/select.primer` is the kitchen above.

### Atomically

Everything an `atomically` block writes and prints happens together, or none of it does.

```
function transfer(amount: Integer, giver: Text, taker: Text) fails Refused
    uses console
    uses files under "examples/accounts/"
    try atomically
        const left = try balance(giver)
        try save(giver, amount: left - amount)
        console.print("  took {amount} from {giver}")
        const now = try balance(giver)
        if now < 0
            fail Refused(why: "{giver} has only {left}")
        end
        const there = try balance(taker)
        try save(taker, amount: there + amount)
        console.print("  gave {amount} to {taker}")
    end
end
```

Each account is a file. The function takes the money out of one file before it knows that the rest
will work, which would be dangerous anywhere else. Here, if the giver has too little, or the taker
has no account, the block fails and the first file was never changed:

```
$ ./primer run examples/atomically.primer
alice has 100, bob has 20
Moving 30 from alice to bob:
  took 30 from alice
  gave 30 to bob
alice has 70, bob has 50
Moving 500 from alice to bob:
  refused: alice has only 70
alice has 70, bob has 50
Moving 10 from alice to carol:
  refused: carol has no account
alice has 70, bob has 50
```

| | |
|---|---|
| What is held back | `console.print`, and everything that writes to a file: `files.write`, `write_bytes`, `append`, `append_bytes`, `write_part` and `shorten`. |
| Reading inside the block | `files.read`, `read_bytes`, `read_part`, `size` and `exists` see what the block has written, as `balance(giver)` does above. |
| Leaving the block at its `end`, or with `return`, `break` or `continue` | The files are put in place, and then the text is printed. |
| A failure inside the block | Nothing is written and nothing is printed. The failure goes to the block and not straight to the function: `try atomically` passes it on to the caller, and `end else ...` handles it, with `error` holding the failure, in the same forms as after a [`together`](#tasks) block. Everything that fails inside one block fails with the same type. A block in which nothing can fail takes neither `try` nor `else`. |
| The program stops inside the block | Nothing is written and nothing is printed. |
| Variables | A variable that the block changed keeps its new value when the block fails. Only what goes to the outside world is held back. |
| A block inside a block | The inner block adds to the outer one, also when it is in a function that the outer block calls. Nothing happens until the outermost block ends. An inner block that fails takes back only what it did itself. |
| Tasks | A `together` block inside `atomically` is allowed, and its tasks add to the block. A `start` inside the block needs its `together` inside the block too. A task that is stopped while it is inside a block of its own leaves nothing. |

**Nothing inside a block may wait.** `clock.sleep`, `console.read_line`, `console.read_bytes`, `together within` and a
`select` with a timeout cannot be held back, and neither can `network` and `process`. The same goes
for `files.sync`, `files.remove`, `files.rename`, `files.make_folder`, `files.remove_folder` and
`files.set_permissions`: a block holds back what is written to a file, and not these. `files.list` cannot be used there either,
because it would not show what the block has written. The checker follows calls to any depth:

```
Function `retry` cannot be called inside `atomically`: it leads to function `pause`, which uses
`clock.sleep` (line 14), and waiting cannot be held back.
```

The checker cannot see into a function that was passed in as a value. If one waits inside a block,
the program stops there.

**How it works.** Inside a block, a file is written at once, but under another name next to where it
belongs (`.name.txt.primer-` and sixteen characters nobody can guess). It is always a new file and never
a link, and when it replaces a file, only its owner can read it until it is whole. So a write that cannot work, because the folder is missing or the
disk is full, fails at the `files.write` with the same message as outside a block. When the block
ends, each file is renamed into place, which changes it in one step. A change to a part of a file
(`append`, `write_part`, `shorten`) writes the whole file under its other name with the change made,
so inside a block it costs as much as the file is long. A file that is replaced keeps
its permissions, and a write through a link goes to the file the link leads to. A
[scope](#scoped-effects) is checked at the write, as always.

What it does not promise:

- All or nothing holds against failures in the program. If the machine loses power, or the program is
  killed, while several files are being renamed, some may be new and others old. A program that is
  killed inside a block can also leave files with the other names behind. They can be deleted.
- Other programs that change the same files at the same time are not kept out, and a file that the
  block has not written is read as it is at that moment.
- Renaming hardly ever fails, since the file is already written in the same folder. If it does, the
  program stops and says which files are already in place.

`examples/atomically.primer` is the program above.

### Record and replay

A run can be recorded, and then run again exactly: the same input, the same random numbers, the same
time on the clock, and tasks in the same order.

```
$ ./primer run --record dice.trace examples/record_replay.primer
Recording to dice.trace. It will hold everything the program reads, which may include secrets.
Roll 1: 4
Roll 2: 10
A double six in roll 3. Game over.

$ ./primer replay dice.trace
Roll 1: 4
Roll 2: 10
A double six in roll 3. Game over.
The replay did what was recorded.
```

This works because every way a Primer program can reach the outside world is a call of a standard
module, named in a `uses` line. Recording writes down each of those calls: what went in, and what
came back or how it failed. A replay answers each call from the recording.

| | When recording | In a replay |
|---|---|---|
| `files.read`, `files.exists`, `files.list`, `console.read_line`, `console.read_bytes`, `random.integer`, `random.secure_bytes`, `clock.now`, `environment.variable`, `environment.arguments`, `network.addresses` | The call is made, and its result is written down. | The result comes from the recording. No file is opened and nothing is read from the keyboard. |
| `files.write`, `files.write_bytes` | The file is written, and the path and contents are written down. | Nothing is written. The path and contents are compared with the recording. |
| `console.print`, `console.write`, `console.write_bytes`, `console.print_error` | The text is printed and written down. | The text is compared with the recording, and printed so that you can watch. |
| `clock.sleep`, time limits and timeouts | The program waits. | No time is spent. Each sleep and time limit is over at the same point as in the recorded run. |
| `network.connect`, `network.listen`, `read`, `write`, `accept` | The call is made. What was sent and what arrived are written down, and so is each moment at which the other side was ready. | No connection is opened. What arrived comes from the recording, at the same point between the other tasks, and what the program sends is compared with it. |
| `process.run`, `process.run_with_input` | The program is run. Its exit code and what it wrote are written down. | No program is started. The exit code and what was written come from the recording. |
| A failure, such as a `FileError`, or a refusal by a [scope](#scoped-effects) | Written down. | Happens again, with the same message. |
| The end of an [`atomically`](#atomically) block | The files are put in place, and that this worked is written down. | Nothing is written. The text the block held back is printed at the same point. |

A replay needs the recording and the program's source, and nothing else: not the files the program
read, not the network, not the same machine.

A recording holds everything the program read, the bytes of `random.secure_bytes` among it. So the file
is made for its owner alone (`rw-------`), and a recording of that name that is already there is
replaced, not written into.

**When the program has changed.** A replay first says which source files differ from the ones that
were recorded, and then goes on. If the program then does anything else than was recorded, the replay
stops at the first difference and shows both:

```
Changed since the recording: record_replay.primer. The program may no longer do what was recorded.
The program no longer does what was recorded. The first difference:
    now:      console.print("Throw 1: 4")   (line 32 of record_replay)
    recorded: console.print("Roll 1: 4")   (line 32 of record_replay)
```

So a recording of a failure is also a test for its fix: replay it after the change, and see where
the program now goes another way.

| Detail | |
|---|---|
| Commands | `primer run --record TRACE FILE [ARGUMENTS...]` and `primer replay TRACE [FILE]`. Name `FILE` if the program is no longer where it was when it was recorded. |
| `primer replay --step TRACE [FILE]` | Goes through the recording one event at a time, with the lines of the program that made it. `n` or Enter goes on, `b` goes back, `g 12` goes to event 12, `l` lists the events around, `c` goes to the end, and `q` ends. |
| What `primer replay` returns | The same as the recorded run: 0, 1 if the program failed, 2 if it stopped. 3 if the program left the recording. |
| A run that was cut short | A recording is written as the program runs, so a program that is killed leaves a recording up to that point. Its replay runs that far and says that the recording ends there. |
| The file | Text, with one line of JSON for each call. A text of more than 200 characters is stored once and referred to by its hash after that. |
| Tasks | Nothing has to be said about tasks in the recording. A run that is recorded or replayed runs one task at a time and picks the next by fixed rules, so the order can only depend on which sleeps and time limits are over and which connections are ready, and those moments are recorded. |
| C code | A replay is built without the program's [C code](#calling-c): each call of a foreign function is answered from the recording. So a recording from someone else runs nothing but the program's own Primer code, with nothing outside it to touch. |
| The program | The file a recording names has to be a file. A number in a recording has to fit the type the program reads it as. |
| Compiled programs | A compiled program records itself when it is started with `PRIMER_RECORD` set to the name of a recording that has its first line, and replays one when `PRIMER_REPLAY` is set. It writes the same file as `primer run --record`. It then runs one task at a time, so it uses one core. |

**A recording holds everything the program read:** the contents of files, what was typed, what
arrived over the network and what was sent there, and the environment variables it asked for. Any of that may be a secret, so look before you share one.
There is no way to leave values out, because the replay needs them.

`primer run --record` and `primer replay` compile the program and set those two variables. The
first line of a recording, which names the program, its arguments and the hashes of its source
files, is written by `primer` before the program starts. `examples/record_replay.primer` is the dice game above.

### Calling C

A program can call a function that is written in C: one of a library on the machine, or one in a C file
of its own. The checker cannot see into C, so Primer makes sure that nobody runs C code without it being
written down. Code that is not checked is an effect, `foreign`, which names the library.

```
foreign function sqrt(value: Float) returns Float
    uses foreign "m"

function diagonal(side: Float) returns Float
    uses foreign "m"
    return sqrt(side * side * 2.0)
end
```

A `foreign function` is the C function of that name: here `sqrt` of C's math library, `"m"`. It has a
first line and `uses` lines, and no body. It is called like any other function. `diagonal` has to say
`uses foreign "m"` too, and so does every function that calls `diagonal`, up to `main`. A function that
names one library cannot call into another.

`primer check --effects` lists the libraries of the whole program. A C function has to declare what else
it does (`uses files` for one that reads a file), and since nothing can check that, the report says which
effects rest on the word of C code:

```
$ primer check --effects main.primer
console
files
foreign c, sqlite3
declared by C code, not checked: files
```

What can be given to a C function and returned by one:

| In Primer | In C |
|---|---|
| `Integer` | `int64_t` |
| `Int8`, `Int16`, `Int32`, `UInt16`, `UInt32`, `Byte` | `int8_t`, `int16_t`, `int32_t`, `uint16_t`, `uint32_t`, `uint8_t` |
| `Float`, `Boolean` | `double`, `bool` |
| `Text` | `const char *`, ending with a zero byte. A returned text is copied at once, and `NULL` is `nothing` when the function `returns Text?` |
| `Bytes`, given | two parameters: `const uint8_t *` and the count as `int64_t` |
| `Bytes`, returned | `struct primer_bytes`, whose bytes are made with `malloc` and freed by Primer |

There is no type for an address, so a Primer program never holds a pointer. C code that works with
pointers keeps them and gives Primer a number for each. That code goes in a C file beside the module:
`ring.primer` can have a `ring.c`, which is compiled and linked with the program. `examples/c_code` is a
ring of bytes built this way.

A C file is part of the program only when `main` reaches one of its module's foreign functions, so that
no C code runs unless a `uses foreign` line leads to it. `primer check --effects` names each one:
`C code that is part of the program, not checked: ring.c`. A test build has no C code in it.

| | |
|---|---|
| Libraries | Each named library is looked up with `pkg-config`. One it does not know is linked by its name: `"c"` is the C library and `"m"` its math library. |
| Failing | A foreign function has no `fails`. It returns a number or a text that says how it went, and the Primer function that calls it fails. |
| Record and replay | A call is recorded like every other effect, and a [replay](#record-and-replay) answers from the recording without calling C. |
| `atomically` | What C code does cannot be held back, so it cannot be called inside [`atomically`](#atomically). |
| Scopes | A function that may only use `files under "data/"` cannot call C code that declares `uses files`: nothing keeps C code to a folder. |
| Tasks | Only one [task](#tasks) at a time is inside the C code of one library. |
| What stops the program | A text with a zero byte in it that is given to C, a returned text that is `NULL` or not UTF-8, returned bytes with a length below zero. |

Not built: C code that calls a Primer function, C structs as values, a check that a declaration
matches the C function, and a C function given more than eight words, or on x86-64 more than six
arguments or eight Floats.

## Part 2: The standard library

### Standard modules

| Module | Functions |
|---|---|
| `primer.console` | `print(text)`, `read_line()`, `print_error(text)`, `is_terminal()`, and for a program that talks to another program `read_bytes(count)`, `write(text)`, `write_bytes(data)`. See [The console](#the-console) |
| `primer.files` | `read(path)`, `write(path, contents:)`, `exists(path)`, `read_bytes(path)`, `write_bytes(path, contents:)`, open streaming handles `open(path)`, `create(path)`, `open_append(path)`, `open_read_write(path)` returning `files.File` (with `read(count)`, `write(data)`, `write_text(text)`, `flush()`, `seek(to)`, `position()`, `size()`, `close()`, auto-closed on drop), `copy(from, to:)`, `modified_time(path)`, and for a part of a file `size(path)`, `read_part(path, from:, length:)`, `write_part(path, at:, contents:)`, `append(path, contents:)`, `append_bytes(path, contents:)`, `shorten(path, to:)`, `sync(path)`, `remove(path)`, `remove_all(path)`, `rename(path, to:)`, `replace(path, contents:)`, `lock(path)`, `lock_shared(path)`, `unlock(path)`. See [Parts of a file](#parts-of-a-file). For folders `list(path)`, `make_folder(path)`, `make_folder_all(path)`, `remove_folder(path)`, `is_file(path)`, `is_folder(path)`, `is_link(path)`, `absolute(path)`, `permissions(path)`, `set_permissions(path, to:)`, `temporary_folder()`, `temporary_file()`. See [Folders and paths](#folders-and-paths) |
| `primer.clock` | `now()` (seconds since the start of 1970, a `Float`), `monotonic()` (monotonic seconds that never jump backwards), `sleep(seconds)` |
| `primer.random` | `integer(from, to:)` and `float()` (`[0.0, 1.0)`) for games, simulations and shuffling: whoever sees enough of its numbers can work out the next. `secure_bytes(count)` for keys, tokens and passwords: every byte comes from the system. |
| `primer.environment` | `arguments()`, `variable(name)`, `all()`, `current_directory()` |
| `primer.network` | `connect(host, port:)`, `listen(host, port:)`: connections over TCP. `addresses(host)`: where a name leads. `bind_udp(host, port:)`: messages over UDP. `trusted_certificates()`. See [The network](#the-network) |
| `primer.process` | `run(program, arguments:)`, `run_with_input(program, arguments:, input:)`, `run_in(program, arguments:, folder:, environment:)`, `start(program, arguments:)`, `exit(code)`, `watch_signals(names)`, `take_signal()`, `wait_signal()`: runs another program (optionally in a chosen folder with custom environment overrides), exits with a status code, and handles OS signals (`INT`, `TERM`, `HUP`, `USR1`, `USR2`). See [Running other programs](#running-other-programs) |
| `primer.accelerator` | Tables that a Mac's GPU works on, known by their numbers (`table(size)`, `write`, `write_floats`, `read`, `read_floats`, `free`), programs for it in Metal's language (`build(source)`, `run`, `run_groups`, `finish`), and `answer`, which puts questions to a Core ML model on the Neural Engine: with no C. See [the GPU and the Neural Engine](accelerator.md) |
| `primer.hypervisor` | `create(memory_mb)`, or `create_cores(memory_mb, cores:)` for up to 16 cores that run at the same time, or `create_from(file, cores:)` with the memory that `save_memory` wrote to a file, returning an auto-closed `hypervisor.Vm` handle (`write_memory(address, data:)`, `read_memory(address, length:)`, `save_memory(file, length:)`, `set_reg(reg, value:)`, `get_reg(reg)`, `set_irq(pending)`, `unmask_vtimer()`, `run()` returning `VmExit`, `core()`, `mmio_reply(value)`, `set_timer(microseconds)`, `close()`): native zero-C hardware virtualization via Apple `Hypervisor.framework` on macOS (requires `com.apple.security.hypervisor` entitlement) and `/dev/kvm` on Linux, ARM64 and x86-64 |
| `primer.hardware` | `at(Record, address:)`, `read_word(address)`, `write_word(address, value:)`, `barrier()` and the rest: the memory, the devices and the registers of the machine, for a kernel. See [Kernels](kernel.md#primerhardware-reference) |
| `primer.log` | `debug(message)`, `info(message)`, `warning(message)`, `error(message)`, each also with `fields:` (either an inline map literal `["name": value, ...]` or any `Map<Text, Showable>` variable): a line of the log, on the error output. See [Logging](#logging) |
| `primer.encoding` | `to_hex(data)`, `from_hex(text)`, `to_base64(data)`, `from_base64(text)`, `to_base64url(data)`, `from_base64url(text)`: `Bytes` as text in base 16, base 64, and RFC 4648 URL-safe base 64. The `from_` functions fail with a `ConversionError` |
| `primer.crypto` | `sha256(data)`: the SHA-256 hash of some `Bytes`, as 32 bytes, and `sha384`, `sha512`, `sha3_256`, `sha3_512`, `shake128(data, length:)` and `shake256(data, length:)`. `hmac_sha256(key, data:)`, `hmac_sha384` and `hmac_sha512`, and `hmac(name, key:, data:)` and `hash_of(name, data:)` for a hash that is named (`sha256`, `sha384` or `sha512`: any other name fails). `hkdf_extract(salt, material:)` and `hkdf_expand(key, info:, length:)`. `same(a, b:)` compares secrets in constant time. `new_secret_key()`, `seal(message, key:)` and `open(sealed, key:)`: encryption with XChaCha20-Poly1305 and a random nonce of 24 bytes made inside, so one key can seal any number of messages. `new_exchange_keys()`, `exchange_with(public)` and `keys.receive(reply)`: a key exchange with X25519MLKEM768, post-quantum, that gives a `SecretKey` for `seal`. `new_signing_key()`, `signer.sign(message)` and `verify(message, signature:, key:)`: signatures with ML-DSA-65, post-quantum. `hash_password(password)` and `check_password(password, hash:)`: a password hashed with Argon2id, as text to store. A stored text that asks for more than 1 GiB or 4 GiB times passes is refused, and not believed. `new_token()`: 43 characters that cannot be guessed, for sessions and links that reset a password. `new_uuid()`: a random UUID. A `SecretKey`, the keys of an exchange and a signing key are [secret records](#secrets): they cannot be placed in text, compared or copied, and their memory is wiped when they are given back. |
| `primer.x509` | `parse(der)`, `from_pem(text)`, `system_roots()` and `check(chain, roots:, host:, now:)`: certificates (X.509), and whether a chain proves that a server is `host`. Used by TLS |
| `primer.der` | Reading DER, the strict form of ASN.1 that certificates are written in |
| `primer.rsa` | `verify_pkcs1(key, hash:, message:, signature:)` and `verify_pss(...)`: checking RSA signatures, for certificates. Only checking |
| `primer.ecdsa` | `verify(curve, key:, hash:, message:, signature:)` on P-256 and P-384, and `sign(curve, private:, hash:, message:, random:)`, in constant time, which a TLS server uses. `shared_secret(curve, private:, public:)`: the key exchange ECDH, also in constant time, which refuses a point that is not on the curve |
| `primer.modular` | Large whole numbers modulo an odd number, for `rsa` and `ecdsa`. Not constant time: for public numbers |
| `primer.argon2` | `argon2id(password, salt:, passes:, memory:, lanes:, length:, secret:, extra:)` (RFC 9106) and `blake2b(data, length:)` (RFC 7693). A program uses `crypto.hash_password` |
| `primer.mldsa` | `keys_from_seed(seed)`, `sign(private, message:, random:)` and `verify(public, message:, signature:)`: ML-DSA-65 (FIPS 204), which packages are signed with. `keys_from_seed_87`, `sign_87` and `verify_87` take the same arguments for ML-DSA-87, the strongest set, with larger keys and signatures. A program uses `crypto` |
| `primer.mlkem` | `keys_from_seed(seed)`, `encapsulate_with(public, message:)` and `decapsulate(private, ciphertext:)`: ML-KEM-768 (FIPS 203), the post-quantum half of the exchange. `keys_from_seed_1024`, `encapsulate_with_1024` and `decapsulate_1024` are the same for ML-KEM-1024, whose keys and ciphertexts are larger. A program uses `crypto` |
| `primer.curve25519` | `x25519(scalar, point:)` and `public_key(scalar)`: the key exchange of RFC 7748, the classical half of the post-quantum hybrid. A program uses `crypto` |
| `primer.aead` | `chacha20_poly1305_seal(key, nonce:, data:, extra:)`, `chacha20_poly1305_open(...)`, `xchacha20_poly1305_seal(...)` and `xchacha20_poly1305_open(...)` (a nonce of 24 bytes), `aes_gcm_seal(...)` and `aes_gcm_open(...)` (AES-128 or AES-256): the building blocks of protocols such as TLS, where the protocol chooses the nonce. A program uses `crypto.seal` |
| `primer.https` | `get(url)`, `post(url, body:, content_type:)`, `send(method, to:, headers:, body:)`, `send_trusting(..., certificates:)`, persistent TLS `Client` (`start`, `start_trusting`, `exchange`, `fetch`, `send_post`, `is_open`, `close`), `serve_session`, and `write_streaming_request`: the same as `primer.http` for `https://` addresses. See [TLS and https](#tls-and-https) |
| `primer.tls` | `start(connection, host:)`, `start_trusting(connection, host:, certificates:)`, `accept(connection, certificate:, key:)`, the same three with a time limit (`start_within` and the like), and `read`, `write`, `agreed` and `close` on a session: TLS 1.3, written in Primer, with a post-quantum key exchange, and TLS 1.2 for a server that has nothing newer |
| `primer.gzip` | `pack(data)`, `unpack(data, limit:)`, `crc32(data)`: bytes packed as in a `.gz` file, and unpacked again. See [Packed bytes and archives](#packed-bytes-and-archives) |
| `primer.tar` | `read(data)`, `write(entries)`, `file(path, contents:)`, `folder(path)`, `stays_inside(path)`: many files as one run of bytes, as in a `.tar` file |
| `primer.http` | `get(url)`, `post(url, body:, content_type:)`, `send(method, to:, headers:, body:)` (these three follow redirects), `send_once(...)`, persistent `Client` (`connect`, `exchange`, `fetch`, `send_post`, `is_open`), `read_request`, `read_request_head`, `stream_request_body`, `write_streaming_request`, `serve_connection`, `write_response`, `write_response_keep_alive`, `write_file_response`, `write_chunked_response`, `reply`, `json_reply`, `html_reply`, `redirect`, `with_header`, `with_cookie`, `cookies`, `matches`, `wants_keep_alive`, and `Router` (`router()`, `handle_get`, `handle_post`, `handle_put`, `handle_delete`, `add`, `dispatch`): HTTP as a client and as a server. See [HTTP](#http) |
| `primer.collections` | `Deque<T>` (`deque()`, `push_front`, `push_back`, `pop_front`, `pop_back`, `first`, `last`, `at`, `length`, `is_empty`, `clear`, `to_list`), `Heap<T>` (`heap()`, `heap_from`, `push`, `pop`, `peek`, `length`, `is_empty`, `clear`, `to_sorted_list`), and `OrderedMap<K, V>` (`ordered_map()`, `get`, `set`, `remove`, `has`, `keys`, `values`, `first_key`, `last_key`, `range_keys`, `length`, `is_empty`, `clear`): double-ended queue, binary min-heap, and sorted-key map |
| `primer.io` | `Reader` and `Writer` interfaces, `ByteReader`, `ByteWriter`, `BufferedWriter`, `LineReader`, `copy_stream`, `copy_chunked`, `copy_limit`, `read_all`, `read_exact`, `stream_copy`, `copy_file`, `read_all_file`, `read_lines`, `copy_file_to_connection`, `copy_connection_to_file`, `walk`, `walk_each`, `glob`: streaming I/O and recursive folder walking/globbing |
| `primer.rng` | `from_seed(seed)`, `next_uint64()`, `integer(from, to:)`, `float()`, `boolean()`, `bytes(count)`, `shuffle(change items)`: deterministic pure-Primer PRNG (xoshiro256**) requiring no effects |
| `primer.json` | `parse(text)`, `write(value)`, `write_lines(value)`, `merge(base, with:)`, constructors `of_text`/`of_integer`/`of_float`/`of_boolean`/`of_list`/`of_object`, and `get`, `item`, `at_path`, `has_key`, `as_text` and the like on `json.Value`. See [JSON](#json) |
| `primer.toml` | `parse(text)`, `write(value)`, and `get`, `item`, `at_path`, `as_text`, `as_integer`, `as_float`, `as_boolean`, `items`, `fields` on `toml.Value`: TOML 1.0 configuration parser and writer |
| `primer.semver` | `parse(text)`, `Version` (`Comparable`: `to_text`, `compare`, `is_prerelease`, `next_major`, `next_minor`, `next_patch`, `satisfies` for `^`, `~`, `>=`, `<`, wildcards): Semantic Versioning 2.0.0 |
| `primer.csv` | `parse(text)`, `records(text)`, `write(rows)`, and `parse_separated`, `records_separated` and `write_separated` for a separator such as `;`: spreadsheet-style data, quoted as RFC 4180 has it. See [CSV](#csv) |
| `primer.options` | `declare(program, about:)`, `add`, `add_required`, `add_default`, `takes`, `read`, `suggest`, `help`, `usage`, subcommand dispatch (`commands`, `add_command`, `help_for`), and `has`, `value`, `values`, `integer`, `float` and `arguments` on what was read. See [Options](#options) |
| `primer.paths` | `join`, `name`, `extension`, `without_extension`, `with_extension`, `folder`, `clean`, `relative`, `matches` (glob `*`, `?`, `**`, `[abc]`), `is_absolute`: path manipulation and glob matching. See [Folders and paths](#folders-and-paths) |
| `primer.pattern` | `read(written)` (including `\p{L}`/`\p{Lu}`/`\p{Ll}`/`\p{N}`/`\p{Z}`/`\p{W}`/`\p{ASCII}` and `\P{...}` Unicode property classes), and `matches`, `is_in`, `first_in`, `all_in`, `replace_in`, `replace_each` and `split` on a `pattern.Pattern`: regular expressions. See [Patterns](#patterns) |
| `primer.postgres` | `parse_url(address)`, `start(connection, user:, password:, database:)`, `start_tls(connection, host:, user:, password:, database:)`, `start_tls_trusting(...)`, `start_with(connection, config:)` (the URL's `sslmode`), `param_text`, `param_integer`, `param_decimal`, `param_float`, `param_boolean`, `param_null`, and on `postgres.Session`: `query(connection, sql:, params:)`, `execute(connection, sql:, params:)`, `simple_query(connection, sql:)`, `simple_query_all(connection, sql:)`, `begin`, `commit`, `rollback`, `listen`, `take_notifications`, `wait_notification`, `wait_notification_within(connection, seconds:)`, `close`: pure-Primer PostgreSQL v3 client with TLS and SCRAM-SHA-256. A server has to prove it knows the password, and a password goes in cleartext only over TLS |
| `primer.url` | `parse(text)`, `encode(text)`, `decode(text)`, `query(values)`, `from_path(path)`, `to_path(address)`, and `write`, `join`, `segments`, `value`, `values`, `pairs` and `port_asked` on a `url.Url`: addresses taken apart and put together. See [Addresses](#addresses) |
| `primer.store` | `open(path)`, `get`, `get_verified`, `get_bytes_verified`, `verify`, `put`, `remove`, `apply`, `keys`, `compact`, and multi-task `SharedStore` (`shared()`, `serve(move db, handle:)`, `stop`) on `primer.store`: keys and values in a crash-safe file. See [A store that survives a crash](#a-store-that-survives-a-crash) |
| `primer.secrets` | `from_variable(name)`, `from_file(path)`, `from_first_line(path)`, `from_env_file(path, name:)`, and `reveal()` on a `secrets.Secret`: a key, a token or a password read from outside the program straight into a secret record. See [Secrets from outside the program](#secrets-from-outside-the-program) |
| `primer.math` | `sum_of_products`, `add_matrix_product`, `pi()`, `tau()`, `e()`, `angle(y, x:)` (atan2), `distance(x, y:)` (hypot), `clamp`, `clamp_integer`, `lerp`, `to_radians`, `to_degrees`, `sign`, `sign_integer`, `sinh`, `cosh`, `tanh`, `is_nan`, `is_infinite`, `is_finite`. See [Powers, logarithms and angles](#powers-logarithms-and-angles) |
| `primer.undercoat` | `tensor(numbers, shape:)`, `zeros`, `filled`, `random` and arithmetic on an `undercoat.Tensor`; `tape()`, whose steps have gradients (`backward`); `network(sizes, generator:)` with `learn` and `scores`; and the learners `plain_steps`, `momentum`, `adagrad`, `rmsprop`, `adam` and `adamw`: tensors and neural networks. See [Tensors and neural networks](#tensors-and-neural-networks) |
| `primer.undercoat_gpu` | `ready()`, `network(from, learner:, brief:)` with `learn`, `to_network`, `to_core_ml` and `free`, and tables of numbers with what the GPU does to them: networks of `primer.undercoat` on the GPU and the Neural Engine of a Mac |
| `primer.time` | `from_seconds(seconds)`, `parse(text)`, and `to_text`, `format(pattern)`, `weekday`, `plus_seconds`, `at_offset` and the like on a `time.Moment`. See [Dates and times](#dates-and-times) |

The first eleven, `primer.console` to `primer.log`, are built into Primer, because they ask the operating system or the machine for something.
`primer.collections`, `primer.encoding`, `primer.crypto`, `primer.aead`, `primer.argon2`, `primer.curve25519`, `primer.mldsa`, `primer.mlkem`, `primer.x509`, `primer.der`, `primer.rsa`, `primer.ecdsa`, `primer.modular`, `primer.http`, `primer.https`, `primer.tls`, `primer.url`, `primer.gzip`, `primer.tar`, `primer.math`, `primer.io`, `primer.rng`, `primer.csv`, `primer.json`, `primer.toml`, `primer.semver`, `primer.options`, `primer.paths`, `primer.pattern`, `primer.postgres`, `primer.secrets`, `primer.store`, `primer.time`, `primer.undercoat` and `primer.undercoat_gpu` are written in Primer: `import primer.encoding` reads
`library/encoding.primer`, which is checked and compiled with the program's own modules. The rest of the standard library will
be written the same way, on top of a small built-in core. A program may have a module of its own
with the name of a library module (`encoding.primer`), but one file cannot import both.

### The console

`primer.console` is what a program reads from the keyboard and prints on the screen, or, when another
program started it, what that program sends and gets back.

| | |
|---|---|
| `console.print(text)` | The text and a line end. |
| `console.read_line()` | The next line that is typed, without its line end, as `Text?`: `nothing` when the input has ended. |
| `console.read_bytes(count)` | The next `count` bytes of the input as they are, as `Bytes?`. It waits until that many have come. It gives fewer if the input ends first, and `nothing` once it has ended with none left. |
| `console.write(text)` | The text with no line end after it, and at once. |
| `console.write_bytes(data)` | The same for bytes that are not text. |
| `console.print_error(text)` | The text and a line end on the error output, at once. |
| `console.is_terminal()` | Whether what the program prints goes to a screen, and not to a file or another program: colours are for a screen. |

`read_bytes`, `write` and `write_bytes` are for a program that another program talks to through its input and output, as an
editor talks to a language server: each message says how many bytes it is, and then comes as exactly
that many, with no line end to look for.

```
// One message: a line `Content-Length: 42`, an empty line, and 42 bytes.
function next_message() returns Text?
    uses console
    var length = -1
    while true
        const line = (console.read_line() else return nothing).trim()
        if line.is_empty()
            break
        else if line.starts_with("Content-Length:")
            length = line.slice(15, length: line.length() - 15).trim().to_integer() else -1
        end
    end
    if length < 0
        return nothing
    end
    const body = console.read_bytes(length) else return nothing
    const text = body.to_text() else return nothing
    return text
end

function answer(text: Text)
    uses console
    console.write("Content-Length: {text.to_bytes().length()}\r\n\r\n{text}")
end
```

| Detail | |
|---|---|
| `read_bytes` and `read_line` together | They read the same input, each from where the other stopped. |
| A count below zero | Is a mistake in the program and stops it. A count of zero gives no bytes. |
| At once | What `print` prints may wait in memory for more when it goes to another program and not to a screen. What `write` and `write_bytes` write is sent on before they return, with what was printed before. |
| Inside [`atomically`](#atomically) | What is written is held back with what the block prints, and comes out when the block ends. Reading cannot be used there. |
| [Recorded and replayed](#record-and-replay) | Like `read_line` and `print`: a replay reads from the recording, and writes again so that it can be watched. |
| Bytes that are not UTF-8 | A `Text` is always UTF-8. In a line that `read_line` reads, each piece that is not is replaced by `�` (U+FFFD), as it is in `environment.arguments()`, `environment.variable(name)` and the names `files.list` gives. `read_bytes` gives the bytes as they came. `files.read` fails instead: a file is often written back, and a file with `�` in it would no longer be the file it was. |

#### The error output and the status

A program that is used from a shell or a script says what went wrong on the error output, and says
whether it worked with the status it ends with: 0 when it did, anything else from 1 to 255 when it did
not. [`main`](#where-a-program-starts) gives back that status when it is declared to return an `Integer`:

```
function main() returns Integer
    uses console, files

    const text = files.read("notes.txt") else
        console.print_error("Cannot read the notes: {error.message}.")
        return 1
    end
    console.print(text)
    return 0
end
```

| Detail | |
|---|---|
| A `main` that returns nothing | Ends with 0. A `main` that fails ends with 1, and says what it failed with on the error output. A program that stops ends with 2. |
| A status outside 0 to 255 | Is a mistake in the program and stops it: that is all a system passes on. |
| `print_error` and `print` | `print_error` sends what was printed before it first, so the two stay in order where they go to the same place. A line of it is never mixed with a line of the [log](#logging) or of another task. |
| Inside [`atomically`](#atomically) | Not held back, as the log is not: it says what went wrong, which matters most when the block fails. |
| [Recorded and replayed](#record-and-replay) | `print_error` like `print`. The recording holds the status, and a replay that ends with another status is a difference. |

### Folders and paths

`primer.files` lists, makes and removes folders, and `primer.paths` works with the names.

```
import primer.files
import primer.paths

// Every Primer file in a folder and in the folders inside it.
function sources(folder: Text, change found: List<Text>) fails FileError
    uses files
    for name in try files.list(folder)
        const path = paths.join(folder, with: name)
        if files.is_folder(path)
            try sources(path, found: change found)
        else if paths.extension(name) == "primer"
            found.add(move path)
        end
    end
end
```

| Function of `primer.files` | What it does |
|---|---|
| `list(path)` | The names of what is in the folder: files and folders, also the ones whose name begins with `.`, without the folder's own `.` and `..`. They come in the order of their bytes (capital letters before small ones), the same on every run and every machine. |
| `make_folder(path)` | Makes the folder, and the folders above it that are missing. A folder that is already there is left as it is. |
| `make_folder_all(path)` | The same as `make_folder`. |
| `remove_folder(path)` | Removes a folder that has nothing in it. |
| `remove_all(path)` | Removes a file, or a folder with everything in it. A link is removed, and not what it leads to. If nothing is there, nothing happens. |
| `copy(from, to:)` | Copies the contents of a file, in place of what `to` held. |
| `modified_time(path)` | When the file was last changed, in seconds since the start of 1970, a `Float`, as `clock.now()` gives. |
| `is_file(path)`, `is_folder(path)` | `true` or `false`. A link counts as what it leads to. A few things are neither a file nor a folder, such as a device or a named pipe: `exists` is true for them and these two are not. |
| `is_link(path)` | `true` if the name itself is a link, wherever it leads and whether or not anything is there. |
| `absolute(path)` | The path from the top folder: the folder the program runs in is put before a path that does not begin with `/`, and the result is cleaned as `paths.clean` does. |
| `set_permissions(path, to: "755")` | Who may read, write and run a file or a folder, written as `chmod` writes it in numbers: three or four digits from 0 to 7, such as `"755"` (the owner may do everything, the others read and run) or `"600"` (the owner alone reads and writes). Anything else is a mistake in the program and stops it. A link counts as what it leads to. |
| `permissions(path)` | Reads the permission bits of a file or folder as three or four octal digits, such as `"644"`, `"755"`, or `"1777"`. Fails with `FileError` if the path cannot be read. |

#### Temporary files and folders

```
const work = try files.temporary_folder()       // such as /tmp/primer-x8Kq2a
try files.write("{work}/part.txt", contents: text)
```

| Function of `primer.files` | What it does |
|---|---|
| `temporary_folder()` | Makes a new, empty folder in the system's folder for them (`TMPDIR`, or `/tmp`), and gives its path. |
| `temporary_file()` | Makes a new, empty file there, and gives its path. |

- **Private:** the name cannot be guessed, and only the program's user can read or write it (`700` for
  a folder, `600` for a file).
- **Removed when the program ends,** with everything in it: when `main` returns or fails, when the
  program stops on a mistake, and on Ctrl-C or a signal to end. Not on `kill -9`, which no program
  can see.
- **Inside every scope:** a function with `uses files under "data/"` can use them
  too. They are new, the program's own, and gone at the end, so nobody else's files are in them. A path
  that leads out of one, such as `{folder}/../other`, is held to the scope as always.
- They fail with a `FileError` when the folder cannot be made, and cannot be used inside
  [`atomically`](#atomically). A recording holds the path, and a replay gives it back without making
  anything.

`list`, `make_folder`, `remove_folder`, `absolute` and `set_permissions` fail with a `FileError`, such as
`Cannot list notes: No such file or directory`. A [scope](#scoped-effects) holds for all of them, and
they are recorded and replayed like every other call. `list`, `make_folder`, `remove_folder` and
`set_permissions` cannot be used inside [`atomically`](#atomically).

The functions of `primer.paths` only look at the text of a path. None of them asks whether there is
such a file, so none of them needs `uses files`, and none of them can fail. The parts of a path are
separated by `/`.

| Function of `primer.paths` | | |
|---|---|---|
| `join(path, with:)` | The two with one `/` between them. If one is empty, the other is the answer. | `join("notes/", with: "may.txt")` is `"notes/may.txt"` |
| `name(path)` | The last part. | `name("notes/2026/may.txt")` is `"may.txt"` |
| `extension(path)` | What follows the last `.` of the name, or `""`. A name that only begins with a `.` has none. | `"txt"`, and `""` for `.profile` |
| `without_extension(path)` | The path without it. | `"notes/2026/may"` |
| `folder(path)` | The folder the last part is in. `"."` is the folder the program runs in. | `"notes/2026"`, and `"."` for `may.txt` |
| `clean(path)` | The shortest way to write the path: no `.` parts, no `/` that is doubled or at the end, and each `..` taken together with the part before it. | `clean("notes/./old/../may.txt")` is `"notes/may.txt"` |
| `is_absolute(path)` | Whether it begins at the top folder, with a `/`. | |

`clean` and `files.absolute` work on the text alone: if `old` is a link to a folder somewhere else,
`old/..` is not where the cleaned path leads. A [scope](#scoped-effects) does follow links, so a
cleaned path cannot be used to get out of one. `examples/tree.primer` shows what is in a folder.

### Parts of a file

`files.read` and `files.write` take a file as a whole. These work on a part of one, or on the file as
a thing in its folder. They are what a program needs to keep data safe by itself, and
[`primer.store`](#a-store-that-survives-a-crash) is written with them.

```
try files.append("visits.log", contents: "one more\n")       // makes the file if it is not there
const size = try files.size("visits.log")
const last = try files.read_part("visits.log", from: size - 9, length: 9)
try files.sync("visits.log")                                  // from here on it outlasts a loss of power
```

| Function | What it does |
|---|---|
| `size(path)` | How many bytes the file holds. |
| `read_part(path, from:, length:)` | Up to `length` bytes, starting at byte `from`. Fewer, or none, where the file ends first. |
| `write_part(path, at:, contents:)` | Writes the bytes over what is there from byte `at` on. The file must exist. It grows if it has to, and a gap is filled with zeros. |
| `append(path, contents:)`, `append_bytes(path, contents:)` | Adds text or bytes to the end. Makes the file if it is not there. |
| `shorten(path, to:)` | Cuts the file down to its first `to` bytes. A file that is no longer than that stays as it is. |
| `sync(path)` | Returns once the file is on the disk, and with it the folder's note that the file is there. Until then, what was written may only be in the memory of the operating system, and a loss of power loses it. |
| `remove(path)` | Removes the file. |
| `rename(path, to:)` | Gives the file another name, in one step. A file that already has that name is replaced. |
| `replace(path, contents:)` | Puts these bytes in the place of the file, in one step: whoever reads the file finds the old contents whole or the new ones whole, also after a loss of power. The bytes are written beside the file under a name nobody can guess, put on the disk, and renamed. The new file has the permissions of the old one, and is for its owner alone if there was none. |
| `lock(path)` | Takes the file for this program, and makes it if it is not there. It fails when another program has it. Taking it again is no failure. The file is given back by `unlock`, and when the program ends, however it ends. |
| `lock_shared(path)` | The same for a file that is only read: any number of programs can have it at once by `lock_shared`, and none while another has it by `lock`. A program that already has the file keeps it as it has it: give it back by `unlock` before asking for the other kind. |
| `unlock(path)` | Gives the file back. Nothing happens if the program did not have it. |

All of them fail with a `FileError`, so each call says what happens then. A place or a length below
zero is a mistake in the program and stops it. A [scope](#scoped-effects) holds for them as for
`read` and `write`: `rename` needs both names to be inside it. Inside
[`atomically`](#atomically), the ones that write are held back and the ones that read see what the
block wrote. `sync`, `remove`, `rename`, `replace`, `lock` and `unlock` cannot be used there. They are
recorded and replayed like every other call.

A lock keeps apart the programs that ask for it. It is the lock of the operating system that programs
agree on, so a program that writes to the file without asking is not stopped. A path with a zero byte
in it names no file, and every call with one fails.

#### Open files

A file that is read or written piece by piece, because it is long or because it comes bit by bit, is opened. It is
closed when its owner goes away, as a [connection](#the-network) is.

```
const from = try files.open("photos.tar")
var to = try files.create("copy.tar")
while true
    if const piece = try from.read(65536)
        try to.write(piece)
    else
        break                   // the end of the file
    end
end
```

| | |
|---|---|
| `files.open(path)` | Opens a file to read. |
| `files.create(path)` | Opens a file to write, and makes it. What it held is gone. |
| `files.open_append(path)` | Opens a file to write at its end, and makes it if it is not there. |
| `files.open_read_write(path)` | Opens a file for both, with what it holds, and makes it if it is not there. |
| `file.read(count)` | The next bytes, at most `count` of them, as `Bytes?`: `nothing` at the end of the file. |
| `file.write(data)`, `file.write_text(text)` | Writes `Bytes` or a `Text` at the position. |
| `file.position()`, `file.seek(to)` | Where the next byte is read or written, counted from 0, and going to another place. |
| `file.size()` | How many bytes the file has. |
| `file.flush()` | Returns once what was written is on the disk. |
| `file.close()` | Closes it at once, before its owner goes away. |

Each gives a `files.File`, and all but `close` can fail with a `FileError`: reading a file that was opened to write is
one such failure. [`primer.io`](library/io.md) reads lines and copies from one to another on top of these.

### A store that survives a crash

`primer.store` keeps keys and values in one file. A change that has returned is still there after
the program is killed or the machine loses power, and a change that was cut short never happened.
It is written in Primer, on top of the functions above, and it is the first step of the roadmap's
database.

```
import primer.store

function remember(visitor: Text) fails store.StoreError
    uses files under "data/"
    var visits = try store.open("data/visits.store")        // makes the file if it is not there
    try visits.put("last", value: visitor)                  // on the disk when this returns
    const first = try visits.get("first")                   // a Text?: nothing if there is no such key
    if first == nothing
        try visits.put("first", value: visitor)
    end
end
```

| Function | What it does |
|---|---|
| `store.open(path)` | Opens the store in a file, or makes the file, for its owner alone. The file is taken for this program: another program that opens it is refused until this one closes it or ends. |
| `close()` | Gives the file back, so that another program can open it. |
| `cut_off()` | How many bytes were cut off the end of the file when it was opened: 0 for a file that was whole. |
| `get(key)`, `get_bytes(key)` | The value of a key as `Text` or as `Bytes`, or nothing. |
| `put(key, value:)`, `put_bytes(key, value:)` | Sets a key. |
| `remove(key)` | Removes a key. Nothing happens if it is not there. |
| `has(key)`, `count()`, `keys()` | What the store holds. The keys come in the order of the alphabet. |
| `apply(changes)` | Makes several changes together: all of them, or none. |
| `compact()` | Writes the file anew with only what the store still has. |
| `file_size()`, `wasted()` | How long the file is, and how much of it `compact` would give back. |

Changes that belong together are gathered first and made in one step:

```
var changes = store.changes()
changes.put("count", value: "{count}")
changes.put("visit {count}", value: "the {ordinal(count)} time this program ran")
changes.remove("visit {count - 3}")
try visits.apply(changes)
```

If the machine stops in the middle of `apply`, the file holds all three changes when it is next
opened, or none of them.

**How it works.** The file is a log that is only added to. Each call that changes the store adds
one group to its end, with a checksum, and calls `files.sync` before it returns. The store keeps in
memory where each key's value is in the file, and reads the value from there when it is asked for.
`open` reads the log from the start. A group at the very end that is cut short, or whose checksum is
wrong, is what a crash leaves: it is cut off. Damage anywhere else is not something a crash does, so
the file is refused and left exactly as it is. Since nothing is ever written over, the file also
holds every value that was replaced: `compact` writes a new file with only the latest ones and
puts it in the place of the old one with `files.replace`, which is one step, so a crash leaves one of
the two whole. A store cannot tell a last change that a crash cut short from one that was damaged
later: both are cut off, and `cut_off()` says how many bytes that was.

| What to know | |
|---|---|
| One store for a file | A store belongs to one task, and one store may be open for a file at a time. A second one in the same program is stopped at its first change, before it writes, and told to open the file again. A second program is refused by `open`: "another program has it". A value is read back with its key and its length, so a file that something else wrote over gives a failure, and never another key's value. |
| `atomically` | A store cannot be changed inside an [`atomically`](#atomically) block: the checker refuses it, because `atomically` does not promise to outlast a loss of power and a store does. `apply` is the store's own all or nothing. Reading a store inside a block is fine. |
| Scopes | A function that says `uses files under "data/"` and opens a store is held to that folder in everything the store does. `compact` writes the new file next to the old one, so the folder is what the scope should name. |
| Speed | Each change waits for the disk, which is what makes it safe and takes a few milliseconds on most machines. `apply` makes many changes for the price of one. Opening reads the whole file, a megabyte at a time: it takes memory for the keys, not for the values. |
| Record and replay | A run that uses a store is recorded like any other, and replays without the file. |

`examples/store.primer` counts its own runs. `tests/cases/store.cases` cuts the file short at every
byte, damages every byte in turn, fills its end with zeros, fills the disk, and kills the program
while it writes, and each time opens the store again.

### Dates and times

`primer.time` turns the seconds that `clock.now()` gives into a date and a time of day, and reads
and writes moments as text. It is written in Primer.

```
import primer.clock
import primer.time

function stamp() returns Text
    uses clock
    return time.from_seconds(clock.now()).to_text()         // 2026-12-03T21:30:00Z
end

function is_late(due: Text, now: time.Moment) returns Boolean fails time.TimeError
    const moment = try time.parse(due)
    return now.seconds_since(moment) > 0
end
```

Only reading the clock needs `uses clock`. Everything in `primer.time` is calculation, so a function
that is given the time, like `is_late`, has no `uses` line and can be tried out with examples.

A `time.Moment` is a record:

```
record Moment
    year: Integer
    month: Integer          // 1 for January, to 12
    day: Integer            // 1 to 31
    hour: Integer           // 0 to 23
    minute: Integer         // 0 to 59
    second: Integer         // 0 to 59
    offset: Integer         // how many minutes this clock is ahead of UTC: 0 for UTC, 120 for +02:00
end
```

| Making a moment | |
|---|---|
| `time.from_seconds(clock.now())` | The moment so many seconds after the start of 1970, on a clock set to UTC. Parts of a second are dropped. |
| `time.parse("2026-12-03T21:30:00+01:00")` | Reads a moment as RFC 3339 and ISO 8601 write it. `Z` at the end is UTC. A date alone is the start of that day in UTC. Fails with a `time.TimeError`, whose `message` says what is wrong: `"2023-02-29" is not a moment: February 2023 has no day 29`. |
| `time.Moment(year: 2026, month: 12, ...)` | A record like any other. `moment.is_real()` says whether a calendar has it. |

| Asking a moment | |
|---|---|
| `moment.to_text()` | `2026-12-03T21:30:00Z`, or with `+01:00` at the end. |
| `moment.date_text()` | `2026-12-03` |
| `moment.to_http_text()` | `Thu, 03 Dec 2026 21:30:00 GMT`, as HTTP writes a date. Always in UTC. |
| `moment.weekday()`, `moment.weekday_name()` | 1 for Monday to 7 for Sunday, and `Thursday`. |
| `moment.month_name()` | `December` |
| `moment.whole_seconds()`, `moment.to_seconds()` | Seconds since the start of 1970, as an `Integer` and as a `Float` like `clock.now()`. |

| Calculating | |
|---|---|
| `moment.plus_seconds(86400)` | The moment so many seconds later, or earlier for a number below zero. |
| `moment.seconds_since(earlier)` | How many seconds lie between two moments, on whichever clocks they are shown. |
| `moment.at_offset(120)` | The same moment on a clock that is 120 minutes ahead of UTC. |
| `time.days_in_month(2024, month: 2)`, `time.is_leap_year(2024)` | 29, and true. |
| `time.duration_text(7500.0)` | `2 h 5 min`: a number of seconds as a person says it. |

| Detail | |
|---|---|
| The calendar | The one in use today, counted backwards and forwards without end. Text is written with four digits for the year, so `parse` reads the years 0 to 9999. |
| Clocks around the world | A moment knows how far its clock is from UTC, and no more. Zones by name, such as `Europe/Warsaw`, and the change to summer time are not built. |
| Seconds | Every day has 86400 seconds, as for `clock.now()`. The second that is sometimes added at the end of a year is not counted. |
| Equality | `==` compares the fields. Two moments on different clocks are the same moment when their `whole_seconds()` are equal. |

`examples/time.primer` works out a few dates.

### Powers, logarithms and angles

What is done to one number is a function of that number, as `square_root` and `round` are; `primer.math`
has the constants and the functions of two numbers:

```
import primer.math

const kilobyte = 2.power(10)                     // 1024: an Integer stays exact
const area = radius.power(2.0) * math.pi()       // a Float
const doubled = price.power(2)                   // a Decimal to a whole power: exact digits
const digits = count.to_float().log10().floor()
const heading = math.angle(dy, x: dx)            // radians, from -π to π (atan2)
const far = math.distance(dx, y: dy)              // √(dx² + dy²) (hypot)
```

| Type | Functions |
|---|---|
| Integer | `power(exponent)` with an exponent of 0 or more; `gcd(other)` and `lcm(other)`, never negative; `minimum(other)`, `maximum(other)` |
| Decimal | `power(exponent)` with a whole exponent, negative too (`2.0.power(-2)` is `0.25`); `minimum(other)`, `maximum(other)` |
| Float | `power(exponent)`; `exp`, `log` (base e), `log2`, `log10`; `sin`, `cos`, `tan` and `asin`, `acos`, `atan`, in radians; `minimum(other)`, `maximum(other)` |
| `primer.math` | `pi()`, `e()`, `angle(y, x:)`, `distance(x, y:)`; `sum_of_products(first, start:, other:, other_start:, count:)` and `add_matrix_product(change into, first:, second:, start:, across:, down:, rows:, columns:)`, for tables of Floats, faster than a loop and the same to the last bit on every machine |

- **What stops the program**, as division by zero does: an Integer or Decimal power that does not fit,
  `power` of an Integer with a negative exponent, `power` of a negative Float with an exponent that is
  not whole, `log` of a number that is not above zero, `asin` or `acos` outside -1 to 1, and a Float
  result too large to hold.
- **Only Float has logarithms and angles.** Their results are rarely exact, which a Decimal promises to be.
  `price.to_float().log()` says where exactness is given up; the checker suggests it.
- **`power`, `exp`, the logarithms and the angles are worked out by Primer itself**, the same on every
  machine, and give the nearest Float, but in very rare cases of a result almost exactly halfway between
  two. `square_root`, `floor`, `ceiling`, `absolute` and `round` are exact or correctly rounded everywhere. A test compares such results with
  `round(places)`, or within a margin.

### Tensors and neural networks

`primer.undercoat` has tensors, which are blocks of Floats with any number of dimensions; gradients, which say
how much each number that went into a calculation changes what came out; and networks that learn by them:

```
import primer.rng
import primer.undercoat

// Learns "one or the other, but not both".
function main() fails undercoat.ShapeError
    uses console
    const questions = try undercoat.tensor([0.0, 0.0, 0.0, 1.0, 1.0, 0.0, 1.0, 1.0], shape: [4, 2])
    const answers = [0, 1, 1, 0]
    var generator = rng.from_seed(1)
    var network = undercoat.network([2, 16, 2], generator: change generator)
    var learner = undercoat.adam()
    for step in range(0, below: 200)
        const wrong = try network.learn(questions.copy(), labels: answers, learner: change learner, rate: 0.02)
    end
    console.print("{undercoat.answers(try network.scores(questions))}")  // [0, 1, 1, 0]
end
```

A calculation of any other kind is written on a tape, which remembers its steps:

```
var tape = undercoat.tape()
const x = tape.variable(undercoat.single(3.0))
const y = try tape.add(try tape.multiply(x, by: x), with: x)  // x * x + x
const slopes = try tape.backward(y)
console.print("{tape.result(y)} {slopes.for_value(x)}")       // 12.0 7.0
```

| Detail | |
|---|---|
| Shapes | Those that do not go together are a `ShapeError`, which the caller has to deal with. A side of 1, or one that is missing in front, is repeated, as NumPy and PyTorch do it. |
| On every machine | The same program gives the same numbers, to the last bit, on any number of cores. |
| Learners | A learner remembers something for each number that it changes, so each network needs its own. `learner.improve` changes the variables of any tape, for a network that is not made of layers. |
| On the GPU | `primer.undercoat_gpu` takes a network over: a Mac with Apple's processors and macOS 26 or later. The GPU has numbers of 32 bits and rounds in its own way, so its results are not the same to the last digit. It uses the effect `accelerator`. |
| What is missing | There is one way to say how wrong a network is, for choosing among answers (`cross_entropy`). Only a network of layers can be given to the GPU as it is; one of another kind is put together from its tables. |

[examples/undercoat](../examples/undercoat/README.md) has networks that read handwritten digits, and a language
model that learns from Shakespeare's plays.

### Patterns

`primer.pattern` finds the parts of a text that have a certain shape. A pattern is written the way
regular expressions are written nearly everywhere, and the library is written in Primer.

```
import primer.pattern

function year_of(text: Text) returns Integer
    const date = pattern.read('(?<year>\d{4})-\d\d-\d\d') else return 0
    const found = date.first_in(text) else return 0
    return (found.group_named("year") else "").to_integer() else 0
end
```

A pattern is best written in single quotes, where `\` and `{` stand for themselves. `pattern.read`
reads it once and gives a `pattern.Pattern`, which can then be used on any number of texts. It fails
with a `pattern.PatternError` if the pattern is not written properly, and the message says where:
`character 1 of the pattern: this `(` is never closed`.

| Call | What it gives |
|---|---|
| `shape.matches(text)` | True if the whole text fits the pattern. |
| `shape.is_in(text)` | True if some part of the text fits. |
| `shape.first_in(text)` | The first part that fits, as a `pattern.Match`, or `nothing`. |
| `shape.all_in(text)` | Every part that fits, from first to last. They do not overlap. |
| `shape.replace_in(text, with: "-")` | The text with every part that fits replaced. The replacement is put in as it is. |
| `shape.replace_each(text, using: function(found) found.text.to_upper())` | The same, with the replacement worked out from each match. |
| `shape.split(text)` | The pieces of the text between the parts that fit. |
| `pattern.escaped(text)` | A pattern that fits exactly this text, for looking for text that comes from outside. |

A `pattern.Match` is a record: `text` is the part that fits, `start` is where it begins, counting
characters from 0, `groups` holds what each `(...)` took, and `named` the same for the groups that
have a name. `found.group(1)` and `found.group_named("year")` give one group, or `nothing` if it took
no part.

| Written | Fits |
|---|---|
| `a`, `é`, `\.` | That character. A `\` goes before a character that would otherwise mean something. |
| `.` | Any character but a line end. |
| `\d`, `\w`, `\s` | A digit, a character of a word (a letter, a digit or `_`), a space of any kind. `\D`, `\W` and `\S` fit any character that is not one. |
| `[abc]`, `[a-z0-9]`, `[^abc]` | One of these characters, one in these ranges, any character but these. |
| `\n`, `\t`, `\r`, `\x41`, `\u00E9`, `\U0001F600` | A character by its name or its number. |
| `ab`, `a\|b` | One after the other, one or the other. |
| `a*`, `a+`, `a?` | Any number of times, at least once, once or not at all. |
| `a{3}`, `a{2,}`, `a{2,5}` | This many times. |
| `a*?`, `a+?`, `a??`, `a{2,5}?` | The same, taking as few as it can. |
| `(ab)`, `(?:ab)`, `(?<name>ab)` | A group that the match remembers, one that it does not, and one with a name. |
| `^`, `$` | The start and the end of the text. |
| `\b`, `\B` | The edge of a word, and anywhere that is not one. |
| `(?i)`, `(?m)`, `(?s)` | At the very start of the pattern: capitals and small letters are the same, `^` and `$` also fit at the start and end of every line, `.` also fits a line end. They can be put together: `(?im)`. |

| Detail | |
|---|---|
| No text makes it slow | Looking for a pattern takes time in step with the length of the text times the size of the pattern, and never more. Many regular expression libraries try one way of fitting after another, and a pattern such as `(a+)+b` then takes them longer than anyone can wait on a text of fifty `a`s. Here every way is followed at once. |
| What is left out | For that reason a pattern cannot look ahead or behind (`(?=...)`, `(?<=...)`) or refer back to a group (`\1`). They are refused when the pattern is read, with a message that says why. |
| Which match | The one that begins earliest. Of those, the one the pattern itself prefers: `a\|ab` takes `a`, `a*` takes as many as it can and `a*?` as few. |
| Letters and digits | `\d`, `\w`, `\s`, `\b` and `(?i)` know the letters a to z, the digits 0 to 9 and the plain spaces. Any other character, such as `é`, fits itself, `.`, a range such as `[à-ÿ]`, `\W` and `\D`. |
| `$` | Only the very end of the text. In some libraries it also fits before a line end that is the last character. |
| Size | A pattern may come to 10000 steps. A count writes its piece out that many times, so `(a{100}){101}` is refused. A count is at most 1000, and groups can be 100 deep. |
| Repeating what can be empty | In `(a*)*`, a turn of the outer repeat that takes nothing ends the repeat, and the groups keep what they held before that turn: on `aab` the group holds `aa`. Other libraries differ from each other here, in what the groups hold afterwards. |
| Effects | None. A function that uses patterns needs no `uses` line and can have examples. |

`examples/pattern.primer` takes the lines of a web server's log apart.

### JSON

`primer.json` reads and writes JSON. It is written in Primer.

```
import primer.json

function buyer_of(text: Text) returns Text fails json.JsonError
    const order = try json.parse(text)
    return order.get("buyer").get("name").as_text() else "nobody"
end
```

A text of JSON becomes a `json.Value`, which is a variant with one case for each kind of value that
JSON has:

```
variant Value
    null
    boolean(value: Boolean)
    integer(value: Integer)
    float(value: Float)
    text(value: Text)
    list(items: List<Value>)
    object(fields: Map<Text, Value>)
end
```

Taking a value apart never stops the program. What is not there is absent, and `else` says what to
use in its place. `get` and `item` can be asked of a value that is itself absent, so a field inside
a field needs no checks in between:

```
function total_of(order: json.Value) returns Integer
    var total = 0
    for line in order.get("items").items()
        total = total + (line.get("count").as_integer() else 0)
    end
    return total
end
```

| Reading | |
|---|---|
| `json.parse(text)` | Gives a `json.Value`. Fails with a `json.JsonError`, whose `message` says where the text goes wrong: ``line 2, column 6: expected `:` after the name of a field, but found `2` ``. |
| `value.get("name")` | The field of an object with that name, as a `json.Value?`. `nothing` if there is no such field, or the value is not an object. |
| `value.item(0)` | The item of a list at that position. `nothing` if there is none, or the value is not a list. |
| `value.as_text()`, `as_integer()`, `as_float()`, `as_boolean()` | What the value holds if it is of that kind, and `nothing` if it is not. `as_float` also takes a whole number. |
| `value.items()`, `value.fields()` | The items of a list as a `List<json.Value>`, and the fields of an object as a `Map<Text, json.Value>`. Empty if the value is of another kind. `for item in value.items()` and `for name, one in value.fields()` go through what the value holds, lent, with no copy made of it, when nothing in the loop could change the value. |
| `value.is_absent()` | True for a field that is not there, and for JSON's own `null`. |
| `match value` | A value is an ordinary variant, so `match` takes it apart too, with a case for each kind. |

A value is made like any other variant, and written as text with `json.write`:

```
function as_answer(total: Integer, buyer: Text) returns http.Response
    const reply = json.Value.object(fields: [
        "buyer": json.Value.text(value: buyer.copy()),
        "total": json.Value.integer(value: total),
        "paid": json.Value.boolean(value: false),
    ])
    return http.Response(status: 200, headers: ["content-type": "application/json"], body: json.write(reply).to_bytes())
end
```

| Writing | |
|---|---|
| `json.write(value)` | The value as JSON on one line: `{"buyer":"Ada","total":3,"paid":false}`. |
| `json.write_lines(value)` | For a person to read: one field or item on each line, four spaces deeper each time. |

| Detail | |
|---|---|
| Numbers | A number written with no fraction and no power of ten is an `integer`, if it fits an `Integer`. Every other number is a `float`. A number too large for a `Float` is a failure. |
| Objects | The fields keep the order they were written in. A name that comes twice keeps its last value. |
| Text | `\n`, `\u00e9` and the like are worked out when reading, also the pairs that make one character such as 😀. When writing, only `"`, `\` and the characters below a space are written with a `\`. |
| Only JSON | No comments, no comma after the last item, no single quotes, no `NaN`. Anything after the value but spaces is a failure. |
| Depth | Lists and objects may be 200 deep inside one another. Deeper text is refused, so text from outside cannot use up the program's memory. |
| Copies | `get`, `item`, `items` and `fields` give a copy of what they find. `match` looks inside a value without copying it. |
| Effects | None. Reading and writing JSON touch nothing outside the program, so they can be used in an `example` and inside `atomically`. |

`examples/json.primer` reads an order, takes it apart and writes an answer.

#### Into a record, and out of one

A record or variant that lists `Json` is read from JSON and written as JSON whole, with no taking
apart by hand:

```
record Line implements Json
    item: Text
    count: Integer
    price: Decimal
end

variant Payment implements Json
    card(last_four: Text)
    cash
end

record Order implements Json
    buyer: Text
    lines: List<Line>
    payment: Payment
    note: Text?
end

const order = try json.decode<Order>(text)
const written = json.encode(order)
// {"buyer":"Ada","lines":[{"item":"tea","count":2,"price":19.99}],"payment":{"type":"cash"},"note":null}
```

| Rule | Detail |
|---|---|
| Only a type that says so | `implements Json`, as for `Hashable`. Its field names become a format that others read, so that is a choice made where the type is declared. Every field must be `Json`, and a secret record cannot be. |
| Names | A field is written with its own name: `created_at` is `"created_at"`. |
| Variants | An object with `"type"` naming the case, beside the case's fields: `{"type": "card", "last_four": "4242"}`. A case cannot have a field called `type`. |
| What the record does not have | A field in the JSON that the record does not have is passed over, so a service that adds a field does not break the program. |
| What is not there | A `T?` that is missing or `null` is `nothing`, and `nothing` is written as `null`. A field that is not `T?` and is missing, or `null`, is a failure. |
| Failures | `json.decode` fails with a `json.JsonError` that says where and why: `lines[0].count: a whole number was expected, but this has a fraction`, `payment: "cheque" is not a case of Payment, which has: card, cash`. |
| Numbers | A `Decimal` is read from the digits as they are written, so `19.99` stays exact. An `Integer` must be written without a fraction, and a whole number of a fixed size must fit it. |
| In generic code | `function round_trip<T>(text: Text) returns Text fails json.JsonError` with `where T is Json` can call `json.decode<List<T>>(text)`. |
| Not yet | `Bytes`, maps with keys other than `Text`, another name for a field in the JSON, and a reason for a failure other than the first. |

### CSV

`primer.csv` reads and writes spreadsheet-style data: rows of fields with commas between them. It is
written in Primer.

```
import primer.csv

function total(text: Text) returns Decimal fails csv.CsvError
    var sum = 0.00
    for order in try csv.records(text)          // name,price\ntea,3.50\n"milk, oat",4
        sum = sum + ((order.get("price") else "0").to_decimal() else 0.00)
    end
    return sum
end
```

| | |
|---|---|
| `csv.parse(text)` | The rows, each a list of its fields: `[["name", "price"], ["tea", "3.50"]]`. |
| `csv.records(text)` | The rows after the first, each a map from the names in the first row to its fields. Every row must have as many fields as the first. |
| `csv.write(rows)` | The rows as text, a line for each, ended with `"\n"`. |
| `parse_separated(text, by:)`, `records_separated(text, by:)`, `write_separated(rows, by:)` | The same with another separator, such as `";"` or `"\t"`. |

A field that holds the separator, a quote or a line end is written in quotes, with a quote inside it
written twice, as RFC 4180 has it. Lines may end with `\n`, `\r\n` or `\r`, and the mark that some
spreadsheets put at the start of a file (U+FEFF) is left out. A mistake, such as a quote that is never
closed, fails with a `csv.CsvError` that says the line and the column. Every field is text, so
`to_decimal()` and the like make numbers of it.

### Logging

`primer.log` is for saying what a program does, to whoever runs it. A line of the log has a level, a
message and fields:

```
import primer.log

function save(path: Text, text: Text) fails FileError
    uses files, log
    log.debug("saving", fields: ["path": path])
    try files.write(path, contents: text)
    log.info("saved", fields: ["path": path, "bytes": text.to_bytes().length()])
end
```

```
2026-12-04T10:15:02.123Z INFO    saved path=notes.txt bytes=120
```

| | |
|---|---|
| Levels | `log.debug`, `log.info`, `log.warning` and `log.error`, from the least important to the most. |
| Fields | `fields: ["name": value, ...]`, written where the line is logged. The values need not be of one type: each can be anything that can be placed in a text. A line without fields is `log.info("started")`. |
| Where it goes | To the error output by default, one line for each call, so it is apart from what the program prints. Set `PRIMER_LOG_FILE=path` to append structured log lines to a file instead. A line is written whole: the lines of several tasks are never mixed. |
| An effect of its own | A function that logs says `uses log`, and so do its callers. It is not part of `console`: `primer check --effects` shows whether a program logs, and a function that only computes and logs can still have `example` lines. |
| What is shown | Chosen by whoever runs the program, not by the program. `PRIMER_LOG_LEVEL` is the lowest level that is shown: `debug`, `info` (when it is not set), `warning`, `error`, or `off`. |
| For programs | With `PRIMER_LOG_FORMAT=json` each line is a JSON object, with numbers and truth values as JSON has them: `{"time":"2026-12-04T10:15:02.123Z","level":"info","message":"saved","fields":{"path":"notes.txt","bytes":120}}` |
| One line each | A line end or anything else that cannot be seen is written `\n` or `\u001b`, in the message and in the fields. So text that came from outside cannot make up a line of the log. |
| A message is not a field | A message is written as it is, and between quotes when it could be taken for something else: one with a `=`, a quote or a `\` in it, one with something that cannot be seen, an empty one, one with a space at either end. `log.info("signed in as {name}")` with the name `guest role=admin` is written `"signed in as guest role=admin"`, and not as a line with a field `role`. |
| Time | Each line begins with the time it was written, in UTC, to the thousandth of a second. |
| Record and replay | A recording holds every line with its time, shown or not. A replay shows the times of the recorded run, and it can show more than that run did: record with `info`, replay with `PRIMER_LOG_LEVEL=debug`. |
| `atomically` | A line is written at once, also inside an [`atomically`](#atomically) block that fails later: the log says what the program tried. |

`examples/log.primer` is a small shop that logs its day.

### Options

`primer.options` reads what a program was started with: `--verbose`, `-o out.txt`, and the arguments
after them. The options are declared the way the help shows them, and the help is made from the
declaration.

```
import primer.console
import primer.environment
import primer.options

function main()
    uses console, environment
    var wanted = options.declare("copy", about: "Copies a file.")
    wanted.add("-v, --verbose", about: "say what is done")
    wanted.add("-o, --output FILE", about: "where the copy goes")
    wanted.takes("FILE", about: "the file to copy")

    const given = wanted.read(environment.arguments()) else
        console.print(error.message)        // Unknown option `--verbos`.
        console.print(wanted.usage())       // Usage: copy [OPTIONS] FILE
        return
    end
    if given.has("help")
        console.print(wanted.help())
        return
    end
    const output = given.value("output") else "copy.txt"
    ...
end
```

`copy --help` then prints

```
Usage: copy [OPTIONS] FILE

Copies a file.

  FILE               the file to copy

Options:
  -v, --verbose      say what is done
  -o, --output FILE  where the copy goes
  -h, --help         show this help
```

| | |
|---|---|
| Declaring | `add("--check", about: ...)` is an option that is given or not. A word after the names says that it takes a value: `add("-o, --output FILE", about: ...)`. An option can have a long name, a letter, or both. A name is made of the letters a to z and A to Z, digits, `-` and `_`, as on a command line, and does not begin with `-`. |
| Arguments | `takes("FILE", about: ...)` says what comes besides the options, as the help shows it: `FILE...` is one or more, `[FILE]` may be left out, `[FILE...]` is any number, and `FROM TO` is two. Without `takes`, the program takes none. |
| How they are typed | `--output out.txt` or `--output=out.txt`, `-o out.txt` or `-oout.txt`. Letters go together: `-vq` is `-v -q`. Options and arguments come in any order. After `--`, everything is an argument, and `-` alone is one. |
| Reading | `wanted.read(environment.arguments())` gives what was typed, or fails with an `OptionsError` whose `message` is for the person who typed it: ``Unknown option `--verbos`.``, ``` `--output` needs a value: `--output FILE`. ```, `Missing FILE.` |
| Asking | `given.has("verbose")` is `true` or `false`. `given.value("output")` is the text, or `nothing`. An option is asked for by its long name, or by its letter if it has no long name. `given.values("include")` is every value of an option that was given more than once, and `value` is then the last. `given.arguments` is the list of what is not an option. |
| `--help` | `-h` and `--help` are always understood, unless the program declares those names itself. `given.has("help")` says that it was asked for, and the program prints `wanted.help()`. The arguments are not counted then, so `copy --help` is not `Missing FILE.` |
| A program that starts another | `wanted.options_first()`: after the first argument nothing is an option, so `run --record t main.primer --verbose` hands `--verbose` on. |

The module needs no effect: the arguments are handed to it, and it prints nothing itself. A value is a
text, and `to_integer()` makes a number of it. `examples/options.primer` is a program with options, and
`primer format` reads its own with this module.

### Running other programs

`primer.process` runs another program, waits until it is over, and gives back what it said.

```
import primer.process

function current_branch() returns Text fails ProcessError
    uses process running "git"
    const done = try process.run("git", arguments: ["branch", "--show-current"])
    if done.exit_code != 0
        fail ProcessError(message: "git said: {(done.errors.to_text() else "").trim()}")
    end
    return (done.output.to_text() else "").trim()
end
```

`current_branch` can run `git` and no other program, whatever happens inside it. A function with
`uses process` alone can run any program. Called from `current_branch`, it can still only run `git`:
[the scope goes with the call](#scoped-effects).

| | |
|---|---|
| `process.run("git", arguments: ["status", "--short"])` | Runs the program with these arguments and waits for it. The program finds nothing to read. |
| `process.run_with_input("sort", arguments: [], input: data)` | The same, and the program is given `data`, which is `Bytes`, to read. |
| `process.run_in(program, arguments:, folder:, environment:)` | Runs the program in `folder` with extra/overridden environment variables and waits for it. |
| `process.start(program, arguments:)` | Starts a program running in the background with streaming stdin/stdout/stderr pipes. Gives a `process.Child` handle (one owner; automatically killed and reaped if dropped before `wait`). |
| `child.write_input(data)` / `child.close_input()` | Writes `Bytes` to the child's stdin pipe, or closes stdin to signal EOF. |
| `child.read_output(count)` / `child.read_errors(count)` | Reads up to `count` bytes as `Bytes?` from stdout or stderr (`nothing` at EOF). |
| `child.wait()` / `child.kill()` | Waits for the child to exit and returns its exit code (failing with `ProcessError` if killed by a signal), or sends `SIGKILL`. |
| `process.exit(code)` | Ends the program at once with that status, from any function. What was printed is written out and its [temporary files](#temporary-files-and-folders) are removed. A `main` that returns an `Integer` is the plainer way. |
| `process.watch_signals(names)`, `process.take_signal()`, `process.wait_signal()` | Being told of a signal and going on: see [below](#signals). |
| `ProcessResult` | What `run`, `run_with_input`, and `run_in` give: a record with `exit_code` (an `Integer`), `output` and `errors` (both `Bytes`). |
| `ProcessError` | What all of them fail with. It has a `message`: ``Cannot run gti: No such file or directory``. |

| Rule | Detail |
|---|---|
| An exit code is not a failure | A program that ends with 1 or 3 ran, and that is what it said. `grep` says 1 for "no such line". The call fails when the program cannot be started, when a scope does not allow it, or when the program was stopped by a signal. |
| Arguments are not put together into a line | Each argument reaches the program exactly as it is, with its spaces and quotes. No shell reads them, so a file called `; rm -rf ~` is a file with an odd name. To use a shell, run one: `process.run("sh", arguments: ["-c", script])`. |
| Finding the program | A name with no `/` is looked for in the folders of `PATH`. A name with a `/` is a path. |
| What the program has | The environment variables and the folder of the program that runs it. From a function that may read only some variables (`uses environment only "HOME"`), or one that such a function calls, it is given those and `PATH`, and no others. |
| What the program may do | Anything the user who runs it may. The scopes of the function that starts it (`files under`, `network to`) do not hold for another program, and `primer check --effects` says so. |
| How much it may write | 256 MiB, and as much again as errors. A program that writes more is stopped, and the call fails with a `ProcessError`. Whoever runs the program can set another number of bytes with the variable `PRIMER_PROCESS_OUTPUT`. |
| Tasks | A task that runs a program lets the other tasks go on. Several programs can run at the same time, each started by a task. |
| Time limits | Written with [`together within`](#time-limits). A program that is still running when the time is up is stopped with the task that started it. |
| Not inside `atomically` | A program that has run cannot be taken back. The checker says so. |
| Recording | A run that started programs can be [recorded and replayed](#record-and-replay) on a machine that does not have them. |

`examples/process.primer` runs a few programs, and is refused one.

#### Signals

A signal ends a program, unless the program asked to be told of it. A server that reads its settings again on `HUP`:

```
try process.watch_signals(["HUP", "TERM"])
while true
    const signal = process.wait_signal()        // waits, and other tasks go on
    if signal == "TERM"
        return
    end
    read_settings()
end
```

| | |
|---|---|
| `process.watch_signals(names)` | From here on these signals do not end the program. The names are `INT` (Ctrl-C), `TERM`, `HUP`, `USR1` and `USR2`, also written `SIGINT` and so on. Any other fails with a `ProcessError`. |
| `process.take_signal()` | The name of a signal that has come and was not taken yet, as `Text?`, without waiting. |
| `process.wait_signal()` | Waits for the next one and gives its name. |

To stop tidily on Ctrl-C or `TERM`, the [`interrupted` clause](#ctrl-c-and-signals-to-end) of a `together` block is simpler.

### The network

`primer.network` opens connections over TCP. A connection is closed when its owner goes away, the
same way memory is freed, so nothing closes one by hand and no path through the code can forget to.

```
import primer.network

function ask(question: Text) returns Text fails NetError
    uses network to "localhost"
    const connection = try network.connect("localhost", port: 8080)
    try connection.write(question.to_bytes())
    var answer = "".to_bytes()
    while true
        if const more = try connection.read()
            answer.add_all(more)
        else
            break                   // the other side has closed the connection
        end
    end
    return answer.to_text() else "?"
end                                 // `connection` is closed here
```

| | |
|---|---|
| `network.connect(host, port: 8080)` | Opens a connection to a host, by name or by address. Gives a `network.Connection`. |
| `network.addresses(host)` | The addresses a name leads to, as text such as `"104.16.132.229"` and `"2606:4700::6810:84e5"`, each once, in the order the name gives them: those a connection could be made to under the scope, so one inside the machine or its network that the scope does not name is left out. A name that leads only inside fails. A recording holds what it gave. |
| `network.listen(host, port: 8080)` | Starts to listen on an address of this machine, such as `"localhost"`. Gives a `network.Listener`. With `port: 0` the system chooses a free port. |
| `network.bind_udp(host, port: 0)` | Binds a UDP socket on `host` and `port` (`0` picks an ephemeral port). Gives a `network.UdpSocket`. |
| `network.trusted_certificates()` | The certificates this machine trusts, as text in PEM, for [TLS](#tls-and-https): from where the system keeps them, or, when the variable `SSL_CERT_FILE` names a file, from that file and no other. Empty text when there are none. |
| `connection.read()` | Waits until the other side has sent something, and gives it as `Bytes?`: at most 65536 bytes at a time, and `nothing` once the other side has closed the connection. |
| `connection.write(data)` | Sends all of the `Bytes`. |
| `connection.close_write()` | Half-closes the write side (`shutdown(SHUT_WR)`), signaling EOF while still allowing reads. |
| `listener.accept()` | Waits for the next connection that is made to the listener, and gives it. |
| `listener.port()` | The port it listens on. |
| `udp.send_to(data, host:, port:)` | Sends one UDP datagram (`Bytes`) to `host`:`port`. |
| `udp.receive_from(limit)` | Waits for one UDP datagram (up to `limit` bytes) and returns a `Datagram` record (`data: Bytes`, `host: Text`, `port: Integer`). |
| `udp.port()` / `udp.close()` | The bound local port, or closes the UDP socket immediately. |

All of them except `port` can fail with a `NetError`, a built-in record with a `message`, such as
`Cannot connect to localhost port 8080: Connection refused`.

| | |
|---|---|
| One owner | A connection or a listener is held by a `const`, a `var` or a parameter. It is closed at the end of the block its variable was declared in, when another one is assigned to the `var`, or at the end of the function it was given to with `move`. A function that returns one gives it to its caller. It cannot be copied, put in a list, a map or a record, or be absent (`network.Connection?`). |
| Lending | A function that takes a `network.Connection` borrows it, and can read and write. `move connection` gives it away: `start answer(move connection)` hands a connection to a task of its own. |
| `uses network` | Opening needs it: `connect` and `listen`. Reading, writing and accepting need no `uses` line, because a function can only reach the connections it was given, and its parameters say so. |
| Scope | In a function with `uses network to "api.example.com"`, the host of `connect` and `listen` is checked while the program runs, and a host outside the scope fails with a `NetError` that names the scope. Capital letters do not matter. |
| Waiting | `connect`, `read`, `write` and `accept` wait for the other side, and while one task waits the others run. A task that waits is stopped when its block is cancelled or its `within` time is up, and its connections are closed. So a time limit is written with [`together within`](#time-limits). |
| `atomically` | None of this is allowed inside an [`atomically`](#atomically) block, because what was sent cannot be taken back. |
| Recording | A run that uses the network can be [recorded and replayed](#record-and-replay). The replay opens no connection, so it works when the server is gone. |

`examples/network.primer` is a small server and its callers in one program.

### HTTP

`primer.http` is HTTP written in Primer, on top of `primer.network`. It asks servers for pages, and
it reads requests and writes answers for a program that is a server itself.

```
import primer.http

function weather(city: Text) returns Text fails http.HttpError
    uses network to "localhost"
    const page = try http.get("http://localhost:8080/weather?city={http.percent_encode(city)}")
    if page.status != 200
        fail http.HttpError(message: "The server said {page.status}")
    end
    return page.body.to_text() else "?"
end
```

`http.get` itself has no scope, since a library cannot know which hosts a program talks to. Called
from `weather`, it can only reach `localhost`: [the scope goes with the call](#scoped-effects).

| Asking a server | |
|---|---|
| `http.get(url)` | Asks for what is at an address. Gives an `http.Response`. |
| `http.post(url, body: data, content_type: "application/json")` | Sends `Bytes` to an address. |
| `http.send("PUT", to: url, headers: ["accept": "text/plain"], body: data)` | Any method and any headers. |
| `http.send_once("GET", to: url, headers: [:], body: [])` | The same, but an answer that sends the request on to another address is given back as it is, with its `location` header, and not followed. |
| `http.Response` | A record: `status` (200, 404), `headers` (a `Map<Text, Text>` with every name in lower case) and `body` (`Bytes`). |
| `http.percent_encode(text)`, `http.percent_decode(text)` | A text as it is written inside an address, with `%20` for a space, and back. |

A server accepts connections with `primer.network` and gives each one to a task:

```
function answer(move connection: network.Connection) fails http.HttpError
    const asked = try http.read_request(connection, limit: 1000000)
    const request = move asked else return          // the caller left without asking
    if request.path() == "/hello"
        const name = request.query().get("name") else "you"
        try http.write_response(connection, response: http.reply(200, text: "Hello, {name}!"))
    else
        try http.write_response(connection, response: http.reply(404, text: "No such page."))
    end
end                                                 // the connection is closed here
```

| Answering as a server | |
|---|---|
| `http.read_request(connection, limit: n)` | Reads one request. Gives an `http.Request?`: `nothing` if the caller closed the connection without asking. A body of more than `n` bytes is a failure. |
| `http.Request` | A record: `method` ("GET"), `target` ("/notes/3?full=yes"), `headers` and `body`. |
| `request.path()`, `request.query()` | The path without what follows the `?`, and what follows it as a `Map<Text, Text>`, both with `%20` and the like worked out. |
| `request.matches("GET", pattern: "/notes/:id")` | The parts of the path that the pattern names, `["id": "7"]` for `/notes/7`, or `nothing` if this request asks for something else: `if const found = request.matches(...)`. `:id` stands for one part, `*rest` at the end for all that follow, and a method of `"*"` for any. An `http.Router` compares in the same way and calls the function that it was given for the pattern, but such a function may have no effects. After `matches` the program calls its own functions, which may read files or use the network. |
| `http.write_response(connection, response: answer)` | Sends an `http.Response`. It adds the length of the body. |
| `http.reply(404, text: "No such page.")` | An answer that is plain text. Any other answer is made as a record: `http.Response(status: 200, headers: ["content-type": "application/json"], body: data)`. |

Every function that talks to the other side can fail with `http.HttpError`, which has a `message`.
A failure of the network underneath becomes one too, with the same message.

| Detail | |
|---|---|
| Only `http://` | What `primer.http` sends can be read on the way. An `https://` address fails here with a message that names [`primer.https`](#tls-and-https), which asks it over TLS. |
| One request on each connection | Every request and every answer says `connection: close`. A server gives each caller a task, and a client opens a new connection for each request. |
| Effects | Asking needs `uses network`, because it opens a connection. Reading a request and writing an answer need no `uses` line: they only use the connection they are given. |
| Answers that send the request on | `get`, `post` and `send` follow 301, 302, 303, 307 and 308, up to 10 in a row, and give back the last answer; `send_once` does not. After 303, and after 301 or 302 to a POST, the new address is asked with GET and no body; 307 and 308 send the same request again. A `location` such as `/login` is read from the address that was asked. When it leads to another host or port, `authorization`, `cookie` and `proxy-authorization` are not sent on. A function with `uses network to "..."` cannot be led outside that scope: connecting there fails. An answer that leads to an `https://` address fails, and names `primer.https`. |
| Limits | The lines before a body may be 65536 bytes long, and an answer 64 MiB. A server says how long a request may be with `limit`. |
| How long a body is | A message has to say it in one way. One with both `content-length` and `transfer-encoding`, with a `transfer-encoding` other than `chunked`, or with a `content-length` that is not digits alone (`+5`, `5, 5`) is refused, so that a proxy in front and the server behind cannot read one message as two different ones. What follows the last piece of a body in pieces counts towards the limit. |
| Time limits | Written with [`together within`](#time-limits), like any other. `read_request` waits as long as the caller takes, so a server that strangers can reach should put it in a `together within` block: without one, callers that connect and send a byte now and then each hold a task and a connection until the server has none left for anyone else. [`examples/web_server`](../examples/web_server/web_server.primer) gives a caller five seconds and then answers 408. |
| Recording | A run that asks servers for pages can be [recorded and replayed](#record-and-replay) when the servers are gone. |

`examples/http.primer` is a small web server and the programs that ask it for pages, in one program.

### Addresses

`primer.url` takes an address apart and puts one together.

```
import primer.url

const address = try url.parse("https://example.com:8443/search/green%20tea?q=milk+%26+honey&page=2#results")
address.scheme         // "https"
address.host           // "example.com"
address.port           // 8443, an Integer?: nothing if the address has none
address.path           // "/search/green%20tea", as it is written
try address.segments() // ["search", "green tea"]
address.value("q")     // "milk & honey"
address.write()        // the address as text again
```

| | |
|---|---|
| `url.parse(text)` | The parts of an address, as a `url.Url`: `scheme`, `user`, `host`, `port`, `path`, `query` and `fragment`. It has to begin with a scheme, such as `https:`. Fails with a `url.UrlError`. |
| `address.write()` | The address as text. The parts can be changed first: they are fields. |
| `address.join(reference)` | Where a link leads that is found at this address: `"june"`, `"../about"`, `"/login"`, `"?page=3"`, `"#top"`, or a whole address. |
| `address.port_asked()` | The port of the address, or the usual one of its scheme: 80 for `http`, 443 for `https`. |
| `address.segments()` | The parts of the path, decoded. Fails, as `decode` does, if a part cannot be decoded; so does `pairs`. |
| `address.value(name)`, `address.values(name)`, `address.pairs()` | What the query says, decoded: the first value of a name, all of them, or every name and value in order. |
| `url.encode(text)` | The text made safe as one part of an address: `"a/b c"` becomes `"a%2Fb%20c"`. |
| `url.decode(text)` | What an encoded part stands for. Fails if a `%` is not followed by two digits of base 16, or if the result is not text. |
| `url.query(values)` | A query from a map of names and values, each encoded: `q=tea%20%26%20milk&sort=name`. |
| `url.from_path(path)`, `url.to_path(address)` | A file on this machine as an address, `file:///home/ada/my%20notes.txt`, and back. |

| Detail | |
|---|---|
| As written | The parts of a `Url` are kept as the address has them, with their `%`, so that `write` gives the same address back. Only the scheme and the host are put in small letters. What a part means is asked with `segments`, `value` and the others, or with `decode`. |
| Building one | Encode what comes from outside before it goes into a part: `address.path = "/find/{url.encode(name)}"`. Then a `/` or `?` in the name cannot change which page is asked. |
| `+` in a query | Is read as a space by `value`, `values` and `pairs`, as forms on web pages write one. `decode` leaves it. |
| No effect | Nothing here asks the network: an address is text. [`primer.http`](#http) reads the addresses it is given with this module. |

Not built: names with letters outside ASCII written as a browser sends them (punycode), and checking
a host name beyond its form.

### TLS and https

`primer.https` asks a server at an `https://` address. Nobody on the way can read or change what is
sent, and the server has to prove that it is the one the address names.

```
import primer.https

function latest() returns Text fails http.HttpError
    uses clock, random
    uses network to "example.com"
    const page = try https.get("https://example.com/notes")
    return page.body.to_text() else "?"
end
```

| | |
|---|---|
| `https.get(url)`, `https.post(url, body:, content_type:)`, `https.send(method, to:, headers:, body:)` | As in [`primer.http`](#http), with the same `http.Response` and `http.HttpError`. An `http://` address is refused, so that nothing is sent in the open by mistake. |
| `https.send_trusting(method, to:, headers:, body:, certificates:)` | The same for a server of one's own: it is believed if one of these certificates, as text in PEM, vouches for it, and not if one that the machine trusts does. They are trusted for each address the request is sent on to. |
| `https.send_once(method, to:, headers:, body:)` | One request, and its answer as it is: an answer that sends the request on is not followed. |
| Answers that send the request on | Followed as in `primer.http`, to `https://` addresses only: one that leads to `http://` fails, so that what was asked over TLS is not sent in the open. |

TLS is written in Primer, with the cryptography of the standard library: there
is nothing to install. Making a connection secure needs fresh random keys and the time, to check the
dates of certificates, so a function that asks says `uses clock, random` as well as `uses network`, and
`primer check --effects` shows all three. That is why `https://` has a module of its own: a program that
only asks `http://` addresses says only `uses network`.

Underneath is `primer.tls`, which makes any connection of [`primer.network`](#the-network) secure, from
either side:

```
const connection = try network.connect("example.com", port: 443)
var secure = try tls.start(connection, host: "example.com")       // a tls.Session
try secure.write("hello".to_bytes(), over: connection)
const answer = try secure.read(connection)                        // Bytes?, nothing at the end
secure.close(connection)
```

| | |
|---|---|
| `tls.start(connection, host:)` | As the side that connected. `host` is who the other side has to prove to be, with a certificate that this machine trusts. It gives up when the other side has not finished the handshake after 60 seconds. |
| `tls.start_trusting(connection, host:, certificates:)` | The same, trusting these certificates in place of the machine's. |
| `tls.start_within(connection, host:, seconds:)`, `tls.start_trusting_within(connection, host:, certificates:, seconds:)` | The same two, with a time limit of the caller's own for the handshake, in seconds. |
| `tls.accept(connection, certificate:, key:)` | As the side that was connected to. It proves itself with its certificate and private key, both as text in PEM. The key is an ECDSA key on P-256 or P-384. A caller that has not finished the handshake after 60 seconds is given up on, so the function says `uses clock, random`. |
| `tls.accept_within(connection, certificate:, key:, seconds:)` | The same, with a time limit of the server's own for the handshake, in seconds. |
| `secure.write(data, over: connection)`, `secure.read(connection)` | As on a connection. `read` gives `nothing` once the other side has said that it is done. A connection that is closed without that fails: something may have been cut off. A session is a value that changes as it is used, so it is held in a `var`. |
| `secure.agreed()` | What the two sides agreed on: `version` (`"TLSv1.3"` or `"TLSv1.2"`), `key_exchange` and `cipher`. |
| `secure.close(connection)` | Says to the other side that this side is done. A session that is closed can do nothing more. |

All of them except `agreed` and `close` can fail with a `tls.TlsError`, which has a `message`.

| Detail | |
|---|---|
| Safe from a quantum computer | The two sides agree on their keys with X25519MLKEM768 when the other side has it: X25519 and ML-KEM-768 together, so what is recorded today cannot be read by a quantum computer later. With a server that does not have it, they agree with X25519, and with P-256 or P-384 with a side that has only the curves of NIST: it asks for a share of one with a HelloRetryRequest, and the handshake starts again. `agreed().key_exchange` says which. |
| Who the other side is | Is still proved with classical signatures, ECDSA or RSA: the authorities that sign certificates do not issue post-quantum ones yet. How a chain of certificates is checked is in `primer.x509`. |
| TLS 1.3 first | Ciphers: ChaCha20-Poly1305 first, then AES-256-GCM and AES-128-GCM. `accept` speaks TLS 1.3 alone. |
| TLS 1.2 for a server that has nothing newer | `start` also offers TLS 1.2, kept strict: keys agreed with X25519, P-256 or P-384 alone, the same three ciphers, the Extended Master Secret (RFC 7627), and no renegotiation. A server that has TLS 1.3 and answers in TLS 1.2 is refused, since someone on the way may have taken TLS 1.3 out of what was sent: such a server marks its answer, and the mark is checked (RFC 8446, section 4.1.3). TLS 1.2 has no post-quantum key exchange, so `agreed().version` is then `"TLSv1.2"`, and a program that must have TLS 1.3 closes a session that is not. Versions before 1.2 are refused. |
| One session, one connection | A session cannot be kept in a record with its connection, since a connection has one owner. So the connection is given to each call. |
| A session is a secret | `tls.Session` is a [secret record](#secrets): it holds the keys of the conversation, so it cannot be placed in text, compared or copied, and its memory is wiped when it is given back. So is all that `start`, `accept`, `read` and `write` work with. |
| A time limit of its own | `start`, `start_trusting` and `accept` give the handshake 60 seconds (`tls.patience()`), so a side that connects and says nothing does not hold a task for as long as it likes. `start_within`, `start_trusting_within` and `accept_within` take the limit as `seconds:`, less than a minute or more, and a limit that is not more than nothing is refused with a `TlsError`. `read` waits as long as the other side takes: how long a conversation may be quiet is for the program to say. |
| The network | What is sent and received goes through the connection, so a [scope](#scoped-effects) such as `uses network to "example.com"` holds for `https.get` as for `http.get`. |
| Recording | A run can be [recorded and replayed](#record-and-replay). The random keys are recorded with the rest, so the replay makes the same handshake, and opens no connection. |
| The certificates a machine trusts | `network.trusted_certificates()` reads them from where the system keeps them. When the variable `SSL_CERT_FILE` names a file, only that file is read, also when it is not there: then no certificate is trusted. That is counted as `uses network`, not `uses files`: it is how the machine is set up to trust the network, and a program whose files are kept to one folder can still ask `https://` addresses. |

A server that asks for a certificate of the caller, as some databases do, is answered with none, as
TLS allows: one that only asked goes on, and one that requires a certificate ends the connection, which
`read` or `start` reports.

Not built: resuming a session, TLS 1.2 for `accept`, proving who the caller is with a certificate, RSA keys for a server, several names with
a certificate each on one server, checking whether a certificate was revoked, and HTTP/2.

### A web server

`examples/web_server/` is a web server in two modules. `server.primer` serves an app: `server.run`
takes callers, each in a task of its own, reads what each asks within a time limit, and gives it what
the app's `answer` says. Run on its own, it serves a page that says it works. `notes.primer` is an app
on it: the pages in a folder and a small API that remembers notes. Together they are built from `primer.network`, `primer.http`, `primer.json`,
`primer.pattern`, `primer.time`, tasks, a channel and a time limit, and they are the roadmap's test of
whether those are enough for a real program.

```
./primer run examples/web_server/server.primer 8080     # the page that says it works
./primer run examples/web_server/notes.primer 8080      # the notes app
```

| Request | Answer |
|---|---|
| `GET /`, `GET /style.css` | A file from `examples/web_server/public/`. |
| `GET /api/notes` | The notes, as a list in JSON. |
| `POST /api/notes` with `{"text": "buy tea"}` | Adds a note. |
| `GET /api/time` | The time, as `{"now": "2026-12-03T21:30:00Z"}`. |

The app gives the server two functions and what it keeps at first:

```
function answer_to(request: http.Request, notes: List<Text>) returns server.Reply<Text>
    uses clock
    uses files under "examples/web_server/public/"
    ...

function main()
    uses clock, console, environment
    uses files under "examples/web_server/public/"
    uses network to "localhost"
    const none: List<Text> = []
    const served = server.run(none, answer: answer_to, apply: with_note, mistake: refuse(500, message: "..."))
        else return
    console.print("Served {served.callers} callers, and has {served.state.length()} notes.")
end
```

`server.run` takes `answer: function(http.Request, S) returns Reply<M>` and says `uses what answer uses`. Every
caller gets a task of its own, which calls the answer with a copy of what the app keeps, `S`, as it was
when the caller connected. A `Reply` has the response and, for a request that changes something, the
change, `M`: a new note. It goes back to the server's loop through a channel, and `apply` puts it into
what the app keeps.

| What to notice | |
|---|---|
| One caller's trouble is its own | A task that fails stops the other tasks of its block. So the server's `serve` has no `fails` on its first line, and the checker then insists that every call in it that can fail is dealt with there: a request that is not HTTP, a caller that leaves before its answer. A mistake in the app, such as a number outside a list, ends only that caller's answer: the answer is worked out in a `together` block with a `stopped` clause, and the caller is told 500. |
| Many callers at once | `together at most 200` serves that many at the same moment, and the others wait their turn. A program may have only so many connections open, and when it has them all, `accept` fails. The server says so once, waits a moment, and its loop goes on: a server that left its loop there could be ended by anyone who opens a few hundred connections and says nothing. |
| A caller that says nothing | The server reads the request inside `together within patience`. When the time is up the caller is told `408` and the connection is closed. Meanwhile the other callers are answered: a task that waits for the network does not hold the others up. |
| Files | `page` says `uses files under "examples/web_server/public/"`. A caller that asks for `/../notes.primer` is turned down by a pattern, and if that check were wrong the read would fail, because the file is outside the folder. `./primer check --effects` lists that folder and `network to localhost` as all the program can touch. |
| The notes | They belong to the server's loop. Each task is given a copy of them as they were when its caller connected, and a new note comes back through a channel. No two tasks ever have the same list, so nothing needs a lock. |
| What the answer may use | Anything: the server says `uses what answer uses`, so the app's `main`, which calls `server.run`, declares what `answer_to` uses, `clock` and `files under "examples/web_server/public/"`. The server itself touches no files. |

The folder is counted from where the program is run, so the example is run from the top of this
repository. `tests/cases/web_server.cases` asks it for pages as a browser would and as a browser never
would, with forty callers at once and with callers that say nothing.

### Packed bytes and archives

`primer.gzip` packs bytes so that they take less room, and `primer.tar` puts many files into one run of
bytes. Together they are a `.tar.gz` file, which is how most source code travels:

```
import primer.files
import primer.gzip
import primer.tar

record Problem
    message: Text
end

function unpack_into(folder: Text, archive: Text) fails Problem
    uses files
    const packed = files.read_bytes(archive) else fail Problem(message: error.message.copy())
    const data = gzip.unpack(packed, limit: 100000000) else fail Problem(message: error.message.copy())
    const entries = tar.read(data) else fail Problem(message: error.message.copy())
    for entry in entries
        if not tar.stays_inside(entry.path)
            fail Problem(message: "{entry.path} would be written outside {folder}")
        else if entry.kind == "folder"
            files.make_folder("{folder}/{entry.path}") else fail Problem(message: error.message.copy())
        else if entry.kind == "file"
            files.write_bytes("{folder}/{entry.path}", contents: entry.contents) else fail Problem(message: error.message.copy())
        end
    end
end
```

Both are written in Primer. Neither has an effect: they work on `Bytes`, and reading and writing the
file is the program's own `uses files`.

| | |
|---|---|
| `gzip.unpack(data, limit:)` | The bytes that were packed, whoever packed them: the format of `.gz` files and of the `gzip` program. It fails with a `gzip.GzipError` if the bytes are damaged (the sum at their end is checked), cut off, or not gzip at all, and if they would unpack to more than `limit` bytes. |
| `gzip.pack(data)` | The bytes, packed. Every program that reads gzip can unpack them. |
| `gzip.crc32(data)` | The sum that gzip writes at the end: a number that changes when any byte does. |
| `tar.read(data)` | Every entry of an archive, in its order, as a list of `tar.Entry`. It fails with a `tar.TarError` if the bytes are not an archive or are cut off. |
| `tar.write(entries)` | An archive of these entries. It fails for an entry the format has no place for: a path longer than 255 bytes, or a name of more than 100 bytes with no `/` to split it at. |
| `tar.file(path, contents:)`, `tar.folder(path)` | An entry for `write`. |
| `tar.stays_inside(path)` | Whether a path stays inside the folder an archive is unpacked into: it does not begin with `/`, and no part of it is `..`. |

A `tar.Entry` has a `path`, a `kind` (`"file"`, `"folder"`, `"link"` or `"other"`), the `contents` of a
file, the `target` of a link, and a `mode` (who may read, write and run it: 420 is `rw-r--r--`).

| Detail | |
|---|---|
| `limit` | Has no default. A few thousand packed bytes can unpack to many millions, so a program that unpacks what a stranger sent has to say where to stop. |
| Paths from a stranger | `read` gives the paths as the archive has them, and an archive can name `/etc/passwd` or `../../home`. Ask `stays_inside` before writing an entry to a file, and do not follow a link out of the folder. A program with `uses files under "unpacked/"` is [kept to that folder](#scoped-effects) whatever the archive says. |
| The same bytes every time | `pack` and `write` put in no time, no owner and no file name, so the same data always gives the same bytes, and a hash of them means something. |
| How tightly `pack` packs | Less tightly than the `gzip` program: it looks for repeats but uses the format's fixed codes. Source code comes out at about a third of its size. |
| What `read` reads | Archives as `tar` programs write them: the ustar format, the long names of GNU tar, the extended headers of pax, and the format from before them. |
| Whole in memory | Both work on all the bytes at once, not a piece at a time. |

Not built: zip files, reading or writing a piece at a time, and the other ways bytes are packed (zstd,
xz, bzip2).

## Part 3: Tools

### Compiling

`primer build` compiles a program to a native executable, which runs on its own: the compiler writes
the machine's instructions itself, for Linux and macOS, on ARM64 and on x86-64, with no C compiler,
assembler or linker. `primer run` and `primer test` do the same and run the result at once. The
ownership rules are what make this simple: every value has one owner, so the compiler frees it where
that owner goes away. Compiled programs have no garbage collector and no reference counts.

The tests run every program and compare what it prints, what it says on the error output and the
status it ends with. `sh tests/run.sh --check-memory` makes each one with the memory checker (below),
so that a block used after it was given back, a write past a block's end, or a block never given back
fails the test: each would be a mistake of the compiler, since the ownership rules leave a program no
way to make one.

Primer began with an interpreter. The compiler took its place, and what the
interpreter printed for each program of the tests is what the tests still expect. For a sense of the
difference: `fib(27)` and the primes below 30,000 took the interpreter 3.4 seconds, and take a built
program 0.004.

The compiler covers the whole language: every type, every statement, tasks, channels, effects with
their scopes, `atomically`, every standard module, and the `example` lines that `primer test` tries.
What it refuses, each with a message that names it: passing one byte of a `Bytes` value with `change`,
using a generic function as a value when its type parameter is a function type, calling a function value
with more than seven arguments, and `start` of a function with more than eight.

`to_upper` and `to_lower` only change the unaccented Latin letters, and `is_letter` counts every character
outside ASCII as a letter.

### The layout

A Primer program has one layout, and `primer format` puts a file in it:

```
./primer format main.primer shapes.primer    # writes the files again, and names the ones it changed
./primer format --check *.primer             # changes nothing: names the files that are not in the layout
./primer format --check .                    # a folder stands for every Primer file in it and in the folders inside it
./primer format --help                       # how it is used
```

So this

```
function   area ( width:Integer,height :Integer )returns Integer
return - width*( height+1 ) //in squares
end
```

becomes

```
function area(width: Integer, height: Integer) returns Integer
    return -width * (height + 1)  // in squares
end
```

The formatter decides how far each line is indented (four spaces a step), the spaces between the words
and symbols of a line, where a comment at the end of a line begins, and the empty lines. It leaves alone
everything that is written: every word, number, text and comment stays as it is and on its line, so a
long line stays long and no line gets another number. There is nothing to configure.

Before it returns, the formatter reads its own result again, and refuses if that has other words or
symbols than the program had. So it cannot change what a program means. A file that is not well formed
is left as it is, with its problem shown as `primer check` shows it. `--check` ends with status 1 if a
file is not in the layout, so it can be a step of a build.

Every Primer file in this repository is in the layout, and a test keeps it so: `primer format --check .`

### Fixing first lines

The checker says exactly what a function's first lines are missing: "Add `fails FileError` to its
signature", "Add `uses files` under its signature". `primer fix` writes those lines itself:

```
./primer fix stock.primer           # writes the files, and says what changed
./primer fix --check stock.primer   # changes nothing, and says what would change
```

```
stock.primer:7: count_lines: added `uses files`
stock.primer:7: count_lines: added `fails FileError`
stock.primer:14: number_in: added `fails Failure`: FileError and ConversionError pass through it, and `Failure` takes them all
stock.primer:21: greeting: took out `uses console`, which it never needs
stock.primer:31: main: added `uses files`
```

| Rule | Detail |
|---|---|
| What it changes | Only the first lines of functions. It adds `fails ...` where `try` passes on a failure that the function does not declare, adds the effects a function uses and does not declare, and takes out the ones it never needs. The body is never changed. |
| Several failures | A function declares one failure type. When `try` passes on failures of several types, it declares `fails Failure`, which takes them all: see the rule for failures [above](#rules-the-checker-enforces). |
| What it leaves to the writer | Everything that needs a choice: a call that can fail with neither `try` nor `else` (handle it, or pass it on?), a failure of another type than the one declared (convert it how?), and every other problem. They are shown at the end, as `primer check` shows them. |
| Which files | The program's file and the files of the modules it imports, but not the library and not [packages](#packages). A file that is not well formed is not changed. |
| Again and again | A function that now says `uses files` makes its callers need it too, so the program is checked again after each round of changes, in memory, and the files are written once, at the end. |
| The status | 0 when nothing is left to do, 1 when problems are left, or, with `--check`, when something would change. |

The code on the disk still has every `fails` and `uses` line written out, so whoever reads it sees what
each function may touch and how it can fail. Only the typing is saved.

### Documentation

`primer doc` prints what a module offers, as a page of Markdown. Everything on the page comes from the
program: what the comment above each declaration says, each type as it is declared, each function's
signature with its `where` and `uses` lines, and its `example` lines.

```
./primer doc library/paths.primer            # prints the page of one module
./primer doc library -o docs/library         # writes a page for each module in a folder, and an index.md
./primer doc library --html -o site          # the same as pages of HTML that link to each other, and an index.html
```

With `--html` the pages are HTML, each with a list of every page beside it. Without `-o`, the HTML
page of each module is printed.

So for this function

```
// Writes the order down.
function saved(self: Order) fails FileError
    uses files under "orders/"
    ...
end
```

the page shows the signature with what the function may touch and how it can fail, and under it
"Writes the order down." Nobody writes the effects and the failure a second time for the page, and the
examples on a page are the ones `primer test` checks, so a page cannot fall behind the program. A function
that is called on a type with a dot stands under that type.

A comment is put on the page as the words it is, with code between `backticks`: a link, a tag or a
heading written in a comment is shown as it was written and does nothing, so the page of a package
from someone else can be opened in a browser. Lines of a comment that are indented by four spaces are
a sample, and become a block of code. Given a folder, `primer doc` and `primer format` take the Primer
files in it and follow no link.

The pages of the standard modules that are written in Primer are in [`docs/library`](library/index.md),
and a test keeps them the pages of the library as it is. A page shows what the module offers: only what
is written [`public`](#modules), without the word.

### In an editor

`primer language-server` answers an editor about the programs that are open in it. It speaks the
Language Server Protocol, which most editors do, so one program serves them all.

| What the editor shows | |
|---|---|
| Problems as you write | What `primer check` would say about the file as it is in the editor, saved or not, a moment after the last key. Warnings too. |
| Go to definition | Where the name under the cursor is declared: a variable, a parameter, a function, a field, a type, a case of a variant, a module. Also into the standard modules that are written in Primer. |
| Hover | What the name is: the declaration as it is written, with its `uses` and `where` lines, and what the comment above it says. For a variable, its type, also where none is written. |
| Completion | What can be written at the cursor. After a dot: the fields of a record and the functions that are called on the value, the functions and types of a module, the cases of a variant. Elsewhere: the names that are in reach there, the functions and types of the file, the modules it imports, and the words of the language. After `import`: the modules there are. |
| Signature help | While a call is written, after its `(` or a `,`: the signature of the function, with the parameter being written marked, and what the comment above it says. |
| Find every use | Every place where the name under the cursor is used, in the file and in the modules it imports, and where it is declared if the editor asks for that. |
| Rename | Every use of the name under the cursor, and its declaration, changed to the new name, in every file it is in. The new name must be made of letters, digits and `_`, and not begin with a digit. It is not checked against the keywords or the names already in use: `primer check` says so afterwards. |
| Format | The file in the layout of [`primer format`](#the-layout). |
| Outline | The functions, records, variants and interfaces of the file, each from its first line to its `end`, as the editor's outline shows them. |
| Folding | Every block, from its first line to its last before its `end`, and every run of two or more comment lines. |
| Find a declaration by name | The functions, records, variants and interfaces of the open programs, and of the modules they import, whose name has what is typed, whatever the case of its letters: at most 200. |

The editor has to be told once that files ending in `.primer` are Primer, and to start
`primer language-server` for them. In Neovim that is these lines in `init.lua`:

```lua
vim.filetype.add({ extension = { primer = "primer" } })
vim.api.nvim_create_autocmd("FileType", {
    pattern = "primer",
    callback = function()
        vim.lsp.start({ name = "primer", cmd = { "primer", "language-server" } })
    end,
})
```

In Helix it is this in `languages.toml`:

```toml
[language-server.primer]
command = "primer"
args = ["language-server"]

[[language]]
name = "primer"
scope = "source.primer"
file-types = ["primer"]
comment-token = "//"
indent = { tab-width = 4, unit = "    " }
language-servers = ["primer"]
```

In Visual Studio Code it is the extension in `editors/vscode`, which also colours the text: download
`primer.vsix` from the release, and install it with `code --install-extension primer.vsix` (or
**Extensions → ⋯ → Install from VSIX…**). Its setting `primer.path` says where `primer` is, if not in the
`PATH`; `editors/vscode/README.md` says how to build it from the repository.

All of them expect `primer` to be found in the `PATH`. The Neovim lines and the VS Code extension have
been tried, with Neovim 0.9 and VS Code 1.149; the Helix ones are written from its documentation and
have not been.

| Detail | |
|---|---|
| Which program | Each open file is checked as `primer check FILE` checks it: as a program of its own, with the modules it imports. A module that is open in the editor is read as it is there, the others from their files. |
| Another file's problem | A problem in a module that the file imports is shown on the `import` line, with the file and line it is in, since the program does not build until it is gone. |
| When | The problems are looked for when the editor has been quiet for a fifth of a second, or asks a question. A file that cannot be read as a program still gets completion, from the last time it could be. |
| Nothing is written | The server reads files and writes none. `Format` and `Rename` give the editor the new text, and the editor changes the files. |

`primer language-server` is written in Primer, like the rest of the compiler: one task reads what the
editor says and another answers, with a [channel](#channels) between them. Not built: colours from the meaning of a name.

### Packages

A package is a folder of modules that someone published, for other programs to use. A program says
which packages it needs in `primer.toml`, beside its main file:

```
[dependencies]
colors = "1.2.0"
```

```
primer add colors          # choose a version, show what its code can use, and fetch it
primer get                 # fetch what primer.toml names, on another machine or after a change
primer remove colors       # take it out again
primer publish --to SHELF  # put the package in this folder on a shelf, signed
primer key                 # make the key that publish signs with, once
```

**What a package can touch is shown before it is in the program.** `primer add` fetches the package
and every package it needs, checks their code, and prints for each the report that
[`primer check --effects`](#scoped-effects) makes: its files, its hosts, the C libraries it calls.
Nothing is in the program until `yes` is written, or was given with the command, as a script does: `primer add colors --yes`.

```
$ primer add colors
colors 1.2.0, signed with the key e933697f7a3d671b8c294452465230d4d433d337afd25b99dba884175541a855, can use:
    files under cache/
shades 1.0.2, signed with the key e933697f7a3d671b8c294452465230d4d433d337afd25b99dba884175541a855, uses nothing outside the program: it only computes.
Write `yes` to take this into the program:
yes
Added colors 1.2.0. Its modules: `import colors.names`, `import colors.palette`.
```

The key is the fingerprint of the key the author signs with, all 64 digits of it. It is shown the
first time a program takes a package, which is the one moment to compare it with what the author
says it is: from then on it is in `primer.lock`, and a version signed with another key is refused.

This is the checker's word, not the author's: a package that says nothing about files cannot open
one, because every function that touches a file has to say `uses files`, and so does every function
that calls it. The exception is C code, which the report names: `foreign sqlite` for a library, and
`C code of its own, not checked: fast.c` for C code that comes with the package.

When a later version can use more, the line says so:

```
base 1.1.0, in place of 1.0.0, can use:
    console    <- more than before
```

| | |
|---|---|
| `packages/colors/` | Where the code of a package is put: beside the main file, where it can be read. `import colors.palette` is the file `packages/colors/palette.primer`. |
| `primer.toml` | What the program asks for. `primer add` and `primer remove` write it, and it can be written by hand. For a package it also says `name`, `version` and, if it likes, `about`. |
| `primer.lock` | What was chosen: for each package its version, the SHA-256 hash of the archive that was fetched, the key that signed it, what it needs, what it can use, and each of its files with its SHA-256 hash. `primer get` refuses a package whose bytes are not the ones that were added. Keep it with the program. While it agrees with `primer.toml`, its versions are the ones that are fetched, and nothing a shelf says changes them: what a locked version needs is read from the file, and a shelf that says something else of it is refused. |
| Changed after it was fetched | `primer check`, `run`, `test` and `build` compare the files in `packages/NAME` with the ones `primer.lock` keeps, and refuse a program whose package has a file that was changed, put there or taken away since, naming it: `packages/colors/palette.primer: error: This file is not the one that was fetched with the package colors 1.2.0: it was changed after it was fetched. Run `primer get` to fetch the package again.` A name that begins with `.`, such as `.DS_Store`, is left out. For a package that `primer.lock` keeps no files for, as a file from before they were kept, what its code can use is held to what `primer.lock` says it was seen to use; `primer get` writes the files in. |
| Signed | Every version is signed by its author with ML-DSA-65. `primer add` and `primer get` refuse one that is not signed, whose signature does not hold, or that another key signed than the one the program met first, as SSH does with a host's key. A package that `primer.lock` has without a key, as a file from before signing does, is shown and asked about like a new one. |
| Only what an archive says | What a shelf says a version needs is believed only when the archive of that version, which its author signed, says the same. That holds for a version that is taken, and for one that was asked for and passed over for a higher one. |
| Never back without a word | `primer add colors` takes the highest version on the shelf. If that is lower than what the program has, the shelf has lost versions, and nothing is changed: an older version is taken only when it is named, `primer add colors 1.0.0`. |
| The signing key | `primer key` makes it once, in `.primer/signing.key` in the home folder or the file that `PRIMER_SIGNING_KEY` names, for its owner alone from its first byte, and shows its fingerprint. Whoever has the file can publish as its owner. |
| No links | `packages`, `primer.toml` and `primer.lock` are in the folder of the program itself. If one of them is a link, the command says so and changes nothing, and `primer publish` refuses a file of the package that is a link. A module of a package cannot be a link either. |
| Limits | What a shelf says of a package may be 16 MiB, an archive 64 MiB, and all packages of a program 256 MiB once unpacked, in at most 4096 files each and 256 packages. |
| A version | Three numbers, `1.2.0`. `colors = "1.2.0"` means that version or a later one with the same first number. |
| Which version | A program has one version of each package: the highest that the program or one of its packages asks for, and never a higher one. So the same `primer.toml` gives the same versions on every machine and on every day, whatever has been published since. |
| Two that do not go together | If one package asks for `base 1.1.0` and another for `base 2.0.0`, nothing is fetched, and the message names both. |
| Inside a package | Its modules import each other with one name, `import names`, as the modules of a program do, and the modules of the packages that its own `primer.toml` names with two. |
| `primer test main.primer` | Tries the examples of the program, and not those of its packages: those whose code changed since they last held. |
| `primer test --all main.primer` | Tries every example of the program, also those that held before. |
| `primer format .` | Leaves `packages` alone. |

**A shelf** is where packages come from: a folder, or an `https://` address. It is named with
`--shelf`, with the variable `PRIMER_SHELF`, or with a line `shelf = "..."` in `primer.toml`. There is
no public shelf yet. A shelf is only files, so any web server can be one:

```
colors/index.json              the versions of `colors`: for each the hash of its archive, what it needs and its signature, and the author's key
colors/colors-1.2.0.tar.gz     the files of that version
```

`primer publish --to FOLDER` checks the package in the folder it is run in, packs its `primer.toml`,
its Primer files, the C code beside them, `README.md` and `LICENSE`, and adds the version to the
shelf. It prints the hash and what the package can use. A version that is on the shelf is never
replaced. An archive is the same bytes whoever packs it and whenever, so its hash can be compared.

Fetching from an `https://` shelf uses [TLS](#tls-and-https), which is written in Primer: the command
builds the small program that asks such a shelf when it has one to ask.
`examples/packages` has two packages, their shelf and a program that uses them.

Not built: a public shelf and publishing to one over the network, a range of versions other than
"this or later", and packages that are only fetched for tests.

### Working on Primer

The Primer compiler in `compiler/` is written in Primer and compiles itself. About 42,000 lines of
Primer make up the lexer, parser, checker, native backend, formatter, docs generator and the `primer` command,
and about 26,000 more what every program has beneath it. Primer's first
implementation was written in another language, and none of it is left.

| Part | In `compiler/` |
|---|---|
| Lexer | `lexer.primer` |
| Parser | `tree.primer`, `parser.primer` |
| Checker | `types.primer`, `library.primer`, `scoped.primer`, `checker.primer`, `project.primer` |
| Native backend | `lower.primer` and `ir.primer`, then `arm64.primer` or `x64.primer`, and `elf.primer` or `macho.primer` for the file, with `dwarf.primer` for `--debug` |
| Formatter | `format.primer` |
| `primer fix` | `fix.primer` |
| Docs generator | `document.primer` |
| Package manager | `packages.primer`, and `fetch.primer`, a program of its own that asks a shelf over `https://` |
| Language server | `insight.primer`, `editor.primer` |
| What every compiled program has beneath it | `kernel.primer`, and `linux.primer` or `macos.primer` |
| The `primer` command | `command.primer`, `permissions.primer`, `primerc.primer`, started by the script `primer` |

#### Building Primer from source

The compiler is written in Primer, so building it needs a Primer that is already built, as Go and Rust
do. `bootstrap/build.sh` downloads the release that `bootstrap/stage0.txt` names, once, and checks it
against the SHA-256 written there. On Linux and macOS, on ARM64 and on x86-64, it needs no C compiler:
the release makes the compiler in `compiler/` with the native backend, using the kernel and the platform
it came with, and that compiler makes it again with those in `compiler/`; the result is `./primerc`. The release is downloaded with curl or wget; `PRIMER_RELEASES` gives another
place to download it from, such as a `file://` folder:

```
sh bootstrap/build.sh      # builds ./primerc
```

`PRIMER_STAGE0` gives a Primer to build with in place of the release: the folder of one that is built,
with `primerc` and `compiler/` in it, such as `~/.primer/current`. It is for a compiler that is not
released yet.

The script `primer` builds it too: in a checkout it builds `./primerc` the first time it is used, and
again whenever the compiler's source is newer, and then hands over to it. In a release the compiler is
already built.

#### The `primer` command

`primer` is a short shell script. Everything it decides is decided in Primer, in
`compiler/command.primer`, which is part of `./primerc`:

| | |
|---|---|
| `primer check` | Reads the program and the modules it imports, checks them, and shows each problem with its file, its line and a mark under the place. |
| `primer check --effects` | The report of what the program can touch (`compiler/permissions.primer`). |
| Briefly, for an agent | With `PRIMER_BRIEF=1`, or where `CLAUDECODE` or `OPENCODE` is set and `PRIMER_BRIEF` is not `0`, each problem is one line: its file, line and column, and what it is, without the line of the program and the mark under it. An agent reads every line it is given, and can read the file itself. The tests run with `PRIMER_BRIEF=0`. |
| `primer test -k NAME FILE` | Tries only the examples of the functions whose name has `NAME`, with those that held before left out as always, unless `--all` is written too. If no function whose name has `NAME` has an example, it says so and ends with 1. |
| `primer guide` | Prints [the one-page guide to Primer for a language model](ai-guide.md), from the Primer it is, in a checkout or a release. |
| `primer build` | Makes the program with the native backend for this machine, as `--target` below does for the machine it names. |
| `primer build --debug` | Also writes what a debugger reads, as DWARF has it: where the code of each statement is, each function with its name and where its code is, and how to find the caller from any place in a function. On macOS it is `OUTPUT.dSYM` beside the program, which `lldb` finds by itself; on Linux it is in the program's file, for `gdb`. A breakpoint can then be put on a line, the program stepped a line at a time, and a backtrace shown. A function put in its caller is of the caller's line. The values of variables are not described yet. |
| `primer run --check-memory`, and `test` and `build` | Makes the program with the memory checker: every block of memory, the program's and the runtime's, is pages of its own that end where the block ends, with a page after it that cannot be touched, and a block that is given back cannot be touched either, for the next 4,096 blocks given back. A use after that, or past a block's end, stops the program and says so (status 2), and a program that ends well with blocks never given back says how many (status 3). It is several times slower, and needs no other tool. `PRIMER_CHECK_MEMORY=1` does the same for every program that is made. With `PRIMER_LEAKS=show`, a program that ends with blocks never given back also shows the last 20 of them, with their size and their first bytes. |
| `primer build --target linux-arm64`, `--target macos-arm64`, `--target linux-x86_64`, `--target macos-x86_64` | Makes the program with the native backend: the compiler writes the machine's instructions itself, and the program calls the system itself, with no C compiler, linker or C library. A program that calls C is linked by the C compiler of this machine, so it is made only for this machine's system. For Linux it is an ELF file; for macOS a Mach-O file, which it signs itself, as a Mac with Apple's processors runs nothing unsigned. A program for macOS links the system's libSystem, as every program there must, and uses it only for the threads of its tasks. |
| `primer run` on Linux or macOS, on ARM64 or x86-64 | Makes the program with the native backend, as `primer build --target` with that system does, and needs no C compiler. A program that calls C is made natively too, and its C files and libraries linked with it by the C compiler of that system; on Linux its tasks are then the C library's threads. It is made in a folder of its own, run, and the folder removed. Its tasks run one at a time in a fixed order. |
| `primer test` on Linux or macOS, on ARM64 or x86-64 | Makes the program that tries every `example` with the native backend too, and runs it: each example in a task of its own, one task at a time, so that one that stops is told of and the others are tried. A test is made without the program's C code. Only what the examples reach is lowered. |
| The examples kept for `primer test` | An example only computes, or uses files in a folder of its own that holds what it was given, so whether it holds depends on nothing but the code it reaches. Its key is a hash of that code as lowered, with the texts and tables it uses and the compiler (`primerc.id`), and without its lines, which change what a stop says and not whether an example holds, so that a line written above it changes nothing. A program with a `stopped` clause can see a stop's line in its `Stopped`, so there the lines stay in every key. Once every example that is tried holds, the keys of all of them are kept in one file, `~/.cache/primer/examples/held`, which every program shares, and every copy of one, such as another worktree of it: a key says what an example is, not where its file is. The latest 10,000 are kept; the next `primer test` does not try an example whose key is there, and says how many it left out, or makes no program at all when that is every one. An example that does not hold is tried each time. `primer test --all` tries every one, and with `PRIMER_EXAMPLE_CACHE=0` every one is tried and nothing is kept. |
| `primer run --record`, `primer replay` | The same, with the recording's name given to the program, which is made to be recorded and replayed. A replay of a program that calls C is made natively without its C code, so it needs no C compiler. A program made with `primer build` is not made to be recorded. |
| The runtime kept for `primer run`, `test`, `replay` and `build` | The first program made natively for a system has the kernel and the platform compiled whole, and the code kept in `cache/`, in Primer's own folder: an index of the functions, with what each calls, and their code, one for each system and processor, so `--target` keeps its own. Each program after it is lowered alone, and has of the kept code the functions it reaches; the small functions of the kernel are kept too, so that they are still put in the program's code where it calls them. A new compiler, kernel or platform makes the runtime again, and what was kept before goes. A program that calls C is made whole each time, and so is one made with `--debug` or `--check-encoding`; one made with `--check-memory` keeps a runtime of its own. With `PRIMER_RUNTIME_CACHE=0`, nothing is kept. |
| `primer format` | Writes each file again in the layout (`compiler/format.primer`), or with `--check` names the files that are not in it. |
| `primer fix` | Checks the program, and mends the first lines of its functions where the checker attached a fix to a problem, again until nothing more can be mended (`compiler/fix.primer`). |
| `primer doc` | Prints the page of each module (`compiler/document.primer`), or with `-o` writes the pages to a folder, as HTML with `--html`. |
| `primer add`, `get`, `remove`, `publish` | Fetch the [packages](#packages) of the program in this folder, or put one on a shelf (`compiler/packages.primer`). |
| `primer language-server` | Answers [an editor](#in-an-editor) until it says to stop (`compiler/editor.primer`). |

The command says what went wrong on the error output and ends with its status itself. What is left
to the script is building `./primerc` the first time, and what a Primer program cannot do yet: start
a program that has the keyboard and the screen. A C compiler is needed only for the C code a program
calls: `cc`, `gcc` or `clang`, or the one named in `CC`. On another machine than Linux or macOS on ARM64 or x86-64, the
command says that Primer makes no programs for it.

#### How it is checked

The tests are cases: a small program, what to do with it, and what must come of it (below). What must
come of it was written down from the first implementation before it was removed, so the compiler is
held to what the interpreter did:

- **What programs do:** about 900 programs are run, and must print the same, fail the same and end
  with the same status as they did when interpreted.
- **Problems and warnings**, with the same wording at the same position, for every one of those
  programs and 160 more that are each wrong in one specific way.
- **Tokens and syntax trees** for a set of awkward and broken sources.
- **Every Primer file** in this repository is checked.
- **Self-compilation:** the compiler built with the release in `bootstrap/stage0.txt` makes itself,
  and the compiler it made makes itself again. The two must be the same, to the byte.

#### Running the tests

```
sh tests/run.sh                         every case: about a minute and a half
sh tests/run.sh generics tasks          only tests/cases/generics.cases and tasks.cases
sh tests/run.sh --check-memory          every program is made with the memory checker
```

A test is a case in one of the files of `tests/cases`: a small program, what to do with it, and what
must come of it. `tests/run.primer`, a Primer program, tries them several at a time, and shows the
first line that differs for each case that does not hold. It ends with the ten cases that took longest. Its top says how a case is written. This is
one:

```
=== finding: a failure of a library function must be handled
--- file main.primer
module main
import primer.console
import primer.encoding
function main()
 uses console
 const data = encoding.from_hex("48")
 console.print("{data}")
end
--- check
--- problems
main.primer:6:24 `encoding.from_hex` can fail with ConversionError. Handle it with `else`, or pass it on with `try`.
```

Three things keep the run short:

- **The runner is built**, and tries as many cases at the same time as the machine has processors.
- **The runtime is compiled once**, and kept in `cache/` for every program after it (the runtime kept
  for `primer run`, above).
- **The programs that the tests talk to are built once for a run:** the peers in `tests/peers`.

A new part of the language comes with its cases: a program that uses it and what it prints, and
programs that use it wrongly with the problems they must be given.

After changing anything in `compiler/`, run:

```
sh bootstrap/update.sh
```

The compiler builds itself to check the change: the release in `bootstrap/stage0.txt` makes the new
compiler, the result makes it again, and that must be a fixed point: the compiler it makes of itself,
to the byte. So the compiler's own
source may only use what that compiler already understands: something new is taught
to the compiler, released, and only then used in the compiler itself.

## Not built yet

- Implementing an interface for a type outside the type's own declaration, a type implementing one interface with type parameters more than once, and `where` lines of a record or variant that give an interface type arguments
- A function that changes or takes its argument (`change`, `move`), as a value; a function value that uses an effect, called inside `atomically`
- Fields of a few bits in a record with a layout
- For packages: a public shelf, and publishing over the network
- For editors: publishing the Visual Studio Code extension to the Marketplace
- In `primer.log`: an `example` that says what must be logged
- In `primer.time`: zones by name (`Europe/Warsaw`) with their change to summer time
- In `primer.process`: programs on Windows
- For a web server: a file scope that is counted from the program's own file and not from where it is
  run
- A journal for `atomically`, so that all or nothing also holds when the machine loses power
- In `primer.paths`: paths as Windows writes them
- In `primer.store`: the SQL database of the roadmap on top of the same file functions
- Whole numbers of 256 bits (`Int256`, `UInt256`)
- Programs for Windows, or for a processor other than ARM64 and x86-64
- In a debugger (`primer build --debug`): the values of variables
