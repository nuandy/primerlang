# Primer in one page, for AI

This page is for a language model that is asked to write Primer and has not seen the language before. It is
complete enough to write programs from. The [reference](reference.md) has the rest.

Primer is statically checked and compiled. It looks a little like Python with `end`, and is as strict as Rust
about who owns a value. **Do not guess from other languages: what is not on this page may not exist.** Write the
program, run `primer check file.primer`, and do what each error says: the messages name the fix.

## A whole program

```primer
module orders

import primer.console
import primer.json

record Line implements Json
    item: Text
    count: Integer
    price: Decimal
    note: Text?
end

variant Size
    small
    custom(width: Integer, height: Integer)
end

record Problem
    message: Text
end

function area(size: Size) returns Integer
    example area(Size.custom(width: 2, height: 3)) == 6
    match size
        case small
            return 1
        case custom(width, height)
            return width * height
    end
end

// Reads the lines of an order, and turns down an empty one.
function read_lines(text: Text) returns List<Line> fails Problem
    const lines = json.decode<List<Line>>(text) else fail Problem(message: "Not an order: {error.message}")
    if lines.is_empty()
        fail Problem(message: "The order is empty")
    end
    return lines
end

function total(lines: List<Line>) returns Decimal
    var sum: Decimal = 0.00
    for line in lines
        sum = sum + line.price * line.count.to_decimal()
    end
    return sum
end

function counts(lines: List<Line>) returns Map<Text, Integer>
    var found: Map<Text, Integer> = [:]
    for line in lines
        found.add_to(line.item, amount: line.count)
    end
    return found
end

function main()
    uses console
    const lines = read_lines('[{"item": "tea", "count": 2, "price": 3.50}]') else
        console.print(error.message)
        return
    end
    console.print("Total {total(lines).to_text(places: 2)}, {counts(lines).get("tea") else 0} tea")
    const dear = lines.filter(function(line) line.price > 3.00)
    for position, line in dear
        console.print("{position + 1}. {line.item}: {line.note.copy() else "no note"}")
    end
    console.print("{json.encode(lines)} {area(Size.small)}")
end
```

## The rules that catch everyone

1. **Blocks end with `end`.** No braces, colons or semicolons. `else if`, not `elif`. Comments are `//`.
2. **The first argument has no name, all others must:** `text.replace("a", with: "b")`, `area(2, height: 3)`.
   After a dot, the first one that is written has no name: `a.is_before(b)`, for `is_before(self: Day, other: Day)`.
   Making a record names every field: `Line(item: "tea", count: 1, price: 2.00, note: nothing)`.
3. **`and`, `or`, `not`**, never `&&`, `||`, `!`. No `+=`, `++`, `? :`, `null`, `let`, `class`,
   and no constants outside functions: write a function that returns one. `while n > 0 and not done` ... `end` is a loop.
4. **Text is built by `"{value}"`**, which takes any expression: `"{name} is {age + 1}"`. `+` joins two Texts only.
   In `"..."` write `\{`, `\"`, `\n`, `\r`, `\t`, `\\`. In `'...'` every character is itself, which suits JSON, HTML and patterns:
   `'{"a": 1}'`. It may run over several lines, and does **not** put values in.
5. **Integer, Decimal and Float never mix.** `2.5` is a Decimal. Convert: `count.to_decimal()`, `x.to_integer()`,
   `x.to_float()`. `/` is for Decimal and Float. Integers use `a.divided_by(b)` and `%`, both towards zero
   (`-7 % 3` is `-1`). A Decimal is exact to 34 digits, and `round(2)` and `to_text(places: 2)` round a half away from
   zero: it is the type for money. A result too large for its type stops the program.
6. **An absent value is `nothing`, and its type is `T?`.** Before use: `map.get(key) else 0`,
   `list.at(3) else return nothing`, or `if const found = map.get(key)`. There is no `while const`.
7. **A call that can fail must be handled where it stands:** `try f(x)` passes the failure on (this function then
   says `fails` the same type), `f(x) else 0`, `f(x) else return 0`, or `f(x) else` with lines up to `end` that
   leave by `return`, `fail`, `break` or `continue`. **On one line only `else return` and `else fail` work:** for `break`
   and `continue` write `else`, the word on its own line, and `end`. In those, `error.message` says why. `else` on a call
   that can neither fail nor be absent is an error. **`else` takes all that follows it:** `f(x) else 0 == 5` is
   `f(x) else (0 == 5)`, so write `(f(x) else 0) == 5`, in `example` lines too.
8. **Every value has one owner.** To keep something that is part of something else, write `.copy()`:
   `names.add(person.name.copy())`, `Item(name: request_name.copy())`, `return item.name.copy()`, also before `else`
   when it is a field: `person.nickname.copy() else "none"`. To hand over a
   `var` or `const` of your own: `list.add(move item)`, `Reply(items: move items)`. `return x` needs neither.
   Integers, Decimals, Floats and Booleans need neither.
   A parameter is only read. `function add(change items: List<Text>)` may change it, called `add(change items)`,
   and with a name `count(text, into: change totals)`. After `else`, a name of your own is given away: `else move text`.
9. **`const` cannot change, nor can what it holds:** a list that you add to is a `var`. Empty ones need a type:
   `var names: List<Text> = []`, `var ages: Map<Text, Integer> = [:]`.
10. **A name is used once in a function,** also `_`, and may not be the name of a function in the file or of an
    imported module: after
    `import primer.json`, no variable is called `json`. These words are taken: `and break case change const
    continue else end error example fail fails false for function if import in match module move not nothing or
    record return returns true try uses var variant while`.
11. **`uses` lists what a function touches outside itself:** `uses console`, `uses clock`, `uses files`,
    `uses network`. A function that calls it lists the same. A function that only calculates has no `uses` line,
    and one too many is an error too.
12. **`public`** goes before a function, record or variant that another file uses.
13. **`items[5]` and `map["x"]` stop the program** if there is no such entry. For anything from outside use
    `items.at(5)` and `map.get("x")`. Dividing by zero and an Integer too large for 64 bits stop it too.
14. **`range(1, to: 5)` includes 5.** `range(0, below: n)` does not include `n`.

## Records, variants, methods

A function whose first parameter is `self` is called with a dot, and is written beside the record, not in it:
`function total(self: Line) returns Decimal`, called `line.total()`. All others are called plainly.
`Size.small` and `Size.custom(width: 1, height: 2)` make a variant's value. Only `match` reads its fields, and it
must have every case or an `else`. Records are compared with `==`. A record that is a map's key or in a set says
`implements Hashable`.

A tuple holds two to eight values with no names, and is how a function gives back two things: `returns (Text, Integer)`,
`return (name, 3)`, `const (name, count) = f()` with `_` for one that is not wanted, or `pair.0` and `pair.1`.

An interface lists functions, `interface Shape` with `function area(self) returns Integer`, and a record says
`implements Shape`. A `List<Shape>` holds any of them. `shape is Square` asks which it is, and
`if const square = shape as Square` gives it as one.

`example` lines come first in a function, before anything else, and are its tests: `primer test file.primer`. It tries only the examples whose code changed since they last held, so run it after every change; `primer test --all` tries them all. An example may use files: it runs in an empty folder of its own, given its files with `with files ["notes/a.txt": "hi"]` after it, and no path may leave that folder; `leaves files [...]` after that says what the files must hold when it ends, so a call that only writes can be an example. `try` in an example makes a failure mean that it does not hold. `with environment ["USER": "ada"]` gives an example its environment variables; it sees no others. `prints "Hello, ada"` after an example says what it must print, and random numbers in an example are the same each time. `primer test -k NAME` tries only the examples of the functions whose name has NAME, `primer guide` prints this page, and with `PRIMER_BRIEF=1` (or under Claude Code or OpenCode) each problem is one line.

## Functions there are

**Text:** `length()`, `is_empty()`, `trim()`, `to_upper()`, `to_lower()`, `contains(t)`, `starts_with(t)`, `ends_with(t)`,
`index_of(t)` (gives `Integer?`), `slice(start, length: n)`, `split(",")`, `lines()`, `replace(a, with: b)`, `repeat(3)`,
`trim_prefix(t)`, `trim_suffix(t)`, `characters()` (a `List<Text>` of one character each), `is_digit()`, `is_letter()`,
`is_whitespace()`, `to_bytes()`. Texts are compared by `<` too, by the codes of their characters. `length()` counts characters, not
bytes. `to_lower()` and `to_upper()` change only A to Z, `is_digit()` is only 0 to 9, and `is_letter()` takes every
character beyond ASCII for a letter. These can fail: `to_integer()`, `to_decimal()`, `to_float()`. There is no `text[i]`.
**Integer:** `to_text()`, `to_text(width: 2, fill: "0")`, `to_decimal()`, `to_float()`, `divided_by(n)`, `absolute()`,
`power(n)`, `minimum(n)`, `maximum(n)`, `bit_and`, `bit_or`, `bit_xor`, `shifted_left(n)`, `shifted_right(n)`.
**Decimal and Float:** `to_text(places: 2)`, `round(2)`, `to_integer()` (drops the fraction), `absolute()`. Decimal also has
`divided_by(3.0, places: 2)`, and `round_with(2, mode: "half_even")` (or `half_up`, `ceiling`, `floor`, `truncate`). Float also
has `square_root()`, `floor()`, `ceiling()`, `sin()`, `log()` and the like.
**List:** `items[i] = x` and `items[i].field = x` change one item. `length()`, `is_empty()`, `add(x)`, `add_all(xs)`, `insert(x, at: 0)`, `pop()`, `remove_at(i)`, `clear()`, `at(i)`,
`first()`, `last()`, `slice(start, length: n)`, `contains(x)`, `index_of(x)`, `join(", ")`, `reverse()`, `sort()`,
`sort_by(function(x) x.age)`, `filter(function(x) x > 1)`, `map(function(x) x * 2)`, `any(f)`, `all(f)`, `find(f)`, `sum()`,
`minimum()`, `maximum()`, `to_set()`. `sort`, `reverse`, `filter` and `map` give a new list; `sort_in_place()` and `reverse_in_place()` change a `var` one. `sort_by` keeps
the order of equal items, so to sort by age and then by name, sort by name first and then by age. `at`, `first`, `last`, `pop`, `find`,
`minimum`, `maximum` and `index_of` give `T?`.
**Map** (keeps the order of adding): `get(k)`, `has(k)`, `set(k, value: v)`, `remove(k)`, `take(k)` (removes it and gives its value, `T?`),
`keys()`, `values()`, `length()`, `add_to(k, amount: 1)` on Integers, `get_or_set(k, default: v)`, `for key, value in map`.
**Set** (`var seen: Set<Text> = []`): `add`, `contains`, `remove`, `length()`, `union`, `intersection`, `difference`, `to_list()`.
**Queue** (`var line: Queue<Text> = []`): `add(x)` at the back, `take()` from the front and `first()` (both `T?`), `length()`. Sets and queues
have `filter`, `map`, `sort`, `any`, `all` and `find` too.

A function written on the spot is only for passing to a call: `function(x) x * 2`, or with several lines, a `return`
and `end`. It cannot change what is around it: use a `for` loop for that. A Text it gives back is copied:
`people.map(function(p) p.name.copy())`.

## Modules there are

| Import | What is used most |
|---|---|
| `primer.json` | `json.decode<T>(text)` into a record that `implements Json` (can fail, and its message names the field), `json.encode(value)`. Fields that the record lacks are passed over, a `T?` may be missing or null, `1.0` is not an Integer, and a field cannot have another name in the JSON: for one called `end`, use `json.parse`. For JSON of any shape: `json.parse(text)` (can fail) gives `json.Value`, read by `v.get("a").get("b").as_text()`, `.as_integer()`, `.as_float()`, `.as_boolean()` (all `T?`; `as_float` takes whole numbers too), `v.get("list").items()`, `v.fields()` (empty if it is something else). Made by `json.of_object(["a": json.of_text("x"), "n": json.of_integer(1), "l": json.of_list(move values)])`, also `of_float`, `of_boolean`, and `json.Value.null`. Written by `json.write(value)` |
| `primer.time` | `time.parse("2026-12-03")` (can fail), `time.from_seconds(1.5)`, a `time.Moment` with `year month day hour minute second`, `m.date_text()`, `m.to_text()`, `m.weekday()` (1 is Monday), `m.weekday_name()`, `m.month_name()`, `m.plus_seconds(86400)`, `m.seconds_since(earlier)`, `m.whole_seconds()`, `time.days_in_month(2024, month: 2)` |
| `primer.pattern` | `pattern.read('\d+')` (can fail) gives a pattern `p`: `p.matches(text)` (all of it), `p.is_in(text)`, `p.first_in(text)` (`Match?`), `p.all_in(text)`, `p.replace_in(text, with: "-")`. A match has `.text`, `.start`, `.group(1)` (`Text?`) |
| `primer.encoding` | `to_base64(bytes)`, `from_base64(text)`, `to_hex(bytes)`, `from_hex(text)`, with `text.to_bytes()` and `bytes.to_text()` (can fail) |
| `primer.url` | `url.encode(text)`, `url.decode(text)` (can fail, and leaves `+` as it is), `url.parse(text)` |
| `primer.collections` | A heap: `var heap = collections.heap<Integer>()`, `heap.push(3)`, `heap.pop()` (the smallest, `T?`) |
| `primer.math` | `math.pi()`, `math.clamp_integer(x, low: 0, high: 9)`, `math.sum_of_products(a, start: 0, other: b, other_start: 0, count: a.length())` on lists of Floats |
| `primer.console`, `primer.files`, `primer.clock`, `primer.random` | `console.print(text)`, `files.read(path)`, `clock.now()`: these need `uses` |

## A second program: owning, changing, failing

```primer
module library_desk

import primer.console

record Book
    title: Text
    borrower: Text?
end

record Desk
    books: Map<Text, Book>
    log: List<Text>
end

variant Refusal
    unknown(title: Text)
    taken(by: Text)
end

function lend(title: Text, to: Text, change desk: Desk) fails Refusal
    const book = desk.books.get(title) else fail Refusal.unknown(title: title.copy())
    if const holder = book.borrower
        fail Refusal.taken(by: holder.copy())
    end
    desk.books.set(title.copy(), value: Book(title: title.copy(), borrower: to.copy()))
    desk.log.add("{title} to {to}")
end

function said(refusal: Refusal) returns Text
    match refusal
        case unknown(title)
            return "There is no {title}"
        case taken(by)
            return "{by} has it"
    end
end

function main()
    uses console
    var desk = Desk(books: ["Emma": Book(title: "Emma", borrower: nothing)], log: [])
    for reader in ["Ana", "Ben"]
        lend("Emma", to: reader, desk: change desk) else
            console.print(said(error))
            continue
        end
        console.print("Lent to {reader}")
    end
    const titles = desk.books.keys().sort()
    console.print("{titles.join(", ")}: {desk.log.length()} lent")
end
```
