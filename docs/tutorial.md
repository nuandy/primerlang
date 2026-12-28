# A tutorial for Primer

This tutorial teaches the core of the language, one idea at a time. Each chapter has a whole program
that you can save in a file and run. It assumes you have written a program before, in any language.

The [reference](reference.md) is the place to look things up: it lists every rule and every built-in
function. This tutorial is the place to start.

It covers the core language, functions as values, generics and interfaces, tasks and channels, and
JSON. What it leaves to the reference is listed at the [end](#where-next).

## Contents

1. [A first program](#1-a-first-program)
2. [Names and values](#2-names-and-values)
3. [Deciding and repeating](#3-deciding-and-repeating)
4. [Functions](#4-functions)
5. [Lists and maps](#5-lists-and-maps)
6. [Records](#6-records)
7. [Variants and match](#7-variants-and-match)
8. [Values that may be absent](#8-values-that-may-be-absent)
9. [Failures](#9-failures)
10. [Effects](#10-effects)
11. [Ownership](#11-ownership)
12. [Functions as values](#12-functions-as-values)
13. [Generics and interfaces](#13-generics-and-interfaces)
14. [Tasks and channels](#14-tasks-and-channels)
15. [JSON](#15-json)

## 1. A first program

Save this as `hello.primer`:

```
module hello

import primer.console

function main()
    uses console

    console.print("Hello from Primer")
end
```

Run it (use `./primer` if you are running from a checkout of the source):

```sh
primer run hello.primer
```

It prints:

```
Hello from Primer
```

Four things to notice:

- **`module hello`** names the file. Every file starts with this line.
- **`import primer.console`** brings in the standard module for printing and reading lines. Everything
  taken from it is written with its name in front: `console.print`.
- **`function main()`** is where a program starts. Only the file you run needs one: a file of functions
  that other files import does not.
- **`uses console`** says that `main` prints or reads from the console. A function has to say how it
  touches the world outside the program. [Chapter 10](#10-effects) explains why.

Blocks are closed with `end`. There are no braces and no semicolons, and a comment starts with `//`.

`main` takes no parameters. What is written after the file's name on the command line, as in
`primer run hello.primer world`, is in `environment.arguments()`, from `import primer.environment`, with
`uses environment`. `main` can also return an `Integer`, the status the program ends with, which
scripts read. [Where a program starts](reference.md#where-a-program-starts) in the reference has the
rest.

`primer run` checks the whole program before it runs any of it. If the checker finds a mistake, it
reports every one it finds and the program does not start:

```sh
primer check hello.primer     # check without running
```

A Primer program has one layout: how far each line is indented, and where the spaces and the empty
lines go. Nobody has to keep to it by hand, because `primer format` writes a file again in it:

```sh
primer format hello.primer    # put the file in the layout
```

## 2. Names and values

A value is given a name with `const` or `var`. A `const` never changes. A `var` can be given a new
value.

```
module values

import primer.console

function main()
    uses console

    const name = "Maya"
    var score = 10
    score = score + 5

    const price = 2.50
    const ready = true
    console.print("{name} has {score} points")
    console.print("Price {price}, ready: {ready}")

    const count: Integer = 3
    console.print("Three cost {count.to_decimal() * price}")
end
```

It prints:

```
Maya has 15 points
Price 2.50, ready: true
Three cost 7.50
```

**Types.** The values above have four of the basic types:

| Type | Example | What it is |
|---|---|---|
| `Integer` | `10` | A whole number, 64 bits |
| `Decimal` | `2.50` | An exact number with a fraction, of up to 34 digits: `0.1 + 0.2 == 0.3` |
| `Text` | `"Maya"` | Text |
| `Boolean` | `true`, `false` | Yes or no |

The type is worked out from the value, so it is usually left out. It can always be written, as in
`const count: Integer = 3`.

**Values inside text.** `{score}` inside a text is replaced by the value of `score`. Any expression
can go between the braces.

A brace that is meant as a brace is written `\{`, a double quote `\"`, and a line end `\n`. Text
in single quotes is taken exactly as it is written, with nothing replaced, which is handy for text
that is full of such characters: `'{"name": "Maya"}'`. It may run over several lines, and its line ends
are part of it; `''` inside it is one quote.

**A `const` cannot change.** The checker rejects this:

```
const limit = 10
limit = 20
```

```
error: `limit` is a const, so it cannot be changed. Declare it with `var` to allow changes.
```

**Numbers never mix on their own.** An `Integer` times a `Decimal` is an error, and the message says
how to fix it:

```
error: `*` needs both sides to be the same type, but these are Integer and Decimal. Convert the Integer with `.to_decimal()`.
```

That is why the program writes `count.to_decimal() * price`. A reader never has to guess which kind
of arithmetic a line does.

`/` works on Decimals. Integers divide with `a.divided_by(b)`, which gives a whole number, and `%`
gives the remainder.

## 3. Deciding and repeating

```
module loops

import primer.console

function main()
    uses console

    for n in range(1, to: 15)
        if n % 15 == 0
            console.print("fizzbuzz")
        else if n % 5 == 0
            console.print("buzz")
        else if n % 3 == 0
            console.print("fizz")
        end
    end

    var power = 1
    while power <= 1000
        power = power * 2
    end
    console.print("The first power of two above 1000 is {power}")

    for word in ["one", "two", "", "four", "stop", "six"]
        if word.is_empty()
            continue
        end
        if word == "stop"
            break
        end
        console.print(word)
    end
end
```

It prints:

```
fizz
buzz
fizz
fizz
buzz
fizz
fizzbuzz
The first power of two above 1000 is 1024
one
two
four
```

- **`if`** takes a `Boolean`, with no brackets round it. `else if` and `else` are optional, and one
  `end` closes the whole thing.
- **`for item in items`** goes through a list. `range(1, to: 15)` gives the whole numbers from 1 to 15,
  **including both ends**. `for position, item in items` also gives the position of each item, from 0.
- **`while`** repeats for as long as its condition is true.
- **`continue`** starts the next pass of the loop, and **`break`** leaves the loop.

Conditions are compared with `==`, `!=`, `<`, `<=`, `>` and `>=`, and joined with the words `and`,
`or` and `not`:

```
if n > 0 and not (n % 2 == 0)
```

## 4. Functions

```
module functions

import primer.console

function area(width: Integer, height: Integer) returns Integer
    example area(2, height: 3) == 6
    example area(0, height: 9) == 0

    return width * height
end

function describe(room: Text, width: Integer, height: Integer) returns Text
    return "The {room} is {area(width, height: height)} square metres"
end

function main()
    uses console

    console.print(describe("kitchen", width: 3, height: 4))
    console.print(describe("hall", width: 1, height: 6))
end
```

It prints:

```
The kitchen is 12 square metres
The hall is 6 square metres
```

**The first line says everything a caller needs.** Each parameter has a name and a type, and
`returns` gives the type of the result. A function that gives nothing back, like `main`, has no
`returns`.

**The first argument is plain, the rest are named.** A call is written `area(2, height: 3)`, never
`area(2, 3)`. With the names at the call, a reader does not have to look the function up to know
which number is which. Leaving a name out is an error:

```
error: Arguments after the first are named. Write `height: ...` here.
```

**`example` lines are tests.** They sit at the top of a function, each one an expression that must
be true. The checker checks them with the rest of the program, and `primer test` runs them:

```sh
primer test functions.primer
```

```
2 example(s) passed, 0 failed.
```

An example that is wrong is reported with its line, so the examples at the top of a function can be
trusted as a description of what it does. An example that held is not tried again until the code it
reaches changes, so `primer test` after a small change only tries what the change can affect;
`primer test --all` tries every one.

An example can also try a function that uses files. It runs in an empty folder of its own, the files it
needs are written after it, and so are the files it must leave. `try` in an example means that a failure
makes it not hold:

```
example try read_note("a.txt") == "hi" with files ["notes/a.txt": "hi"]
example try save_note("a.txt", text: "hi") leaves files ["notes/a.txt": "hi"]
```

An example sees no environment variables but those written after it, as in
`example greeting() == "Hello, ada" with environment ["USER": "ada"]`, and says what it prints with
`prints`, as in `example greet("ada") prints "Hello, ada"`.

## 5. Lists and maps

A `List<T>` holds values of one type in order. A `Map<K, V>` looks values up by key.

```
module collections

import primer.console

function is_pass(score: Integer) returns Boolean
    return score >= 50
end

function main()
    uses console

    var scores: List<Integer> = [72, 45]
    scores.add(91)
    scores.add(38)
    console.print("{scores.length()} scores: {scores}")
    console.print("The first is {scores[0]}, sorted they are {scores.sort()}")

    const passes = scores.filter(is_pass)
    const doubled = scores.map(function(score) score * 2)
    console.print("Passes: {passes}, doubled: {doubled}")

    var stock: Map<Text, Integer> = ["nut": 40, "bolt": 12]
    stock.set("washer", value: 100)
    stock["nut"] = stock["nut"] - 1
    console.print("{stock.length()} kinds, {stock["nut"]} nuts")
    console.print("Screws: {stock.get("screw") else 0}")

    for name in stock.keys()
        console.print("{name}: {stock[name]}")
    end
end
```

It prints:

```
4 scores: [72, 45, 91, 38]
The first is 72, sorted they are [38, 45, 72, 91]
Passes: [72, 91], doubled: [144, 90, 182, 76]
3 kinds, 39 nuts
Screws: 0
nut: 39
bolt: 12
washer: 100
```

**Lists.** A list is written in square brackets, and positions count from 0. `add` puts a value on
the end, and `insert(value, at: 0)` at a position. `sort`, `reverse`, `filter` and `map` each give back a
new list and leave the original alone. `scores.sum()` adds the numbers up, and `scores.minimum()` and
`scores.maximum()` give the smallest and the largest, which may be absent, because the list may be empty.

**Functions as arguments.** `filter` takes a function that says which items to keep. It can be a
named function, like `is_pass`, or a short function written on the spot:
`function(score) score * 2`. The second kind is an *anonymous function*. Its parameter has no type
written, because `map` on a `List<Integer>` already says what it will be given. `any`, `all` and
`find` take such a function too: `scores.any(is_pass)` is true if one score passes, `scores.all(is_pass)`
if every one does, and `scores.find(is_pass)` gives the first that does, or nothing.

**Maps.** A map is written `["nut": 40, "bolt": 12]`, and an empty one is `[:]`. `set` adds or
replaces an entry.

**Two ways to read.** `stock["nut"]` is for an entry you know is there. If it is not, the program
stops with a message and the line. `stock.get("screw")` is for an entry that may be missing: it
gives a value that may be absent, and `else 0` says what to use then. Lists have the same pair:
`scores[9]` stops the program, and `scores.at(9) else 0` does not.
[Chapter 8](#8-values-that-may-be-absent) covers values that may be absent.

An empty list or map needs its type written, since there is nothing to work it out from:
`var names: List<Text> = []`.

**Sets and queues.** Two more collections are written the same way as a list, where their type is
given. A `Set<T>` holds each item once and is quick to ask: it is for "have I seen this before?".
A `Queue<T>` gives its items back in the order they came: it is for work that waits its turn.

```
var seen: Set<Text> = []
seen.add("nut")
seen.add("nut")
console.print("{seen.length()} {seen.contains("nut")} {seen.contains("bolt")}")   // 1 true false

var waiting: Queue<Text> = ["ann", "ben"]
waiting.add("cy")
const next = waiting.take() else "nobody"
console.print("{next} is next, and {waiting.length()} wait")                      // ann is next, and 2 wait
```

`take()` may be absent, because the queue may be empty, which is why it has an `else`.
[Sets and queues](reference.md#sets-and-queues) in the reference has the rest, and
`examples/collections.primer` uses both together.

## 6. Records

A record groups named values into one.

```
module records

import primer.console

record Item
    name: Text
    quantity: Integer
    unit_price: Decimal
end

function total(self: Item) returns Decimal
    return self.quantity.to_decimal() * self.unit_price
end

function is_in_stock(self: Item) returns Boolean
    return self.quantity > 0
end

function main()
    uses console

    var nut = Item(name: "nut", quantity: 40, unit_price: 0.25)
    console.print("{nut.quantity} x {nut.name} is worth {nut.total()}")

    nut.quantity = 0
    console.print("In stock: {nut.is_in_stock()}")
    console.print("{nut}")
end
```

It prints:

```
40 x nut is worth 10.00
In stock: false
Item(name: "nut", quantity: 0, unit_price: 0.25)
```

- **Making one** names every field: `Item(name: "nut", quantity: 40, unit_price: 0.25)`.
- **Reading and changing a field** uses a dot: `nut.quantity`. A field can only be changed when the
  record is held in a `var`.
- **A function whose first parameter is called `self`** is called with a dot: `nut.total()`. Every
  other function is called plainly: `total_value(items)`. There are no classes. A record holds
  values, and functions are written beside it.
- **A record can be placed in text**, and compared with `==`, without writing any code for it.

## 7. Variants and match

A variant is a value that is one of several named shapes. Each shape is a *case*, and a case can
carry fields of its own. Other languages call this an enum, a tagged union or a sum type. A plain list
of names, such as the colours of a traffic light, is a variant whose cases carry nothing:
`variant Light` with the cases `red`, `amber` and `green`.

```
module shapes

import primer.console

variant Shape
    circle(radius: Decimal)
    rectangle(width: Decimal, height: Decimal)
    empty
end

function area(self: Shape) returns Decimal
    match self
        case circle(radius)
            return 3.14159 * radius * radius
        case rectangle(width, height)
            return width * height
        case empty
            return 0.0
    end
end

function main()
    uses console

    const shapes = [Shape.circle(radius: 2.0), Shape.rectangle(width: 3.0, height: 1.5), Shape.empty]
    for shape in shapes
        console.print("{shape} has area {shape.area()}")
    end
end
```

It prints:

```
Shape.circle(radius: 2.0) has area 12.5663600
Shape.rectangle(width: 3.0, height: 1.5) has area 4.50
Shape.empty has area 0.0
```

- **Making one** names the variant and the case: `Shape.circle(radius: 2.0)`, or `Shape.empty` for a
  case with no fields.
- **`match` is the only way to read the fields.** Each `case` names the fields it wants to use.
- **Every case must be handled.** If `area` left out `case empty`, the checker would reject it. When a
  new case is added to `Shape` later, the checker points at every `match` that needs to deal with it.
  A `match` can end with `else` to cover the cases it does not name.

Variants are the way to say "one of these, and nothing else": the kinds of token in a text, the
states an order can be in, the commands a program accepts.

## 8. Values that may be absent

Primer has no `null`. A value that might not be there has a `?` after its type, and it has to be
dealt with before it is used.

```
module absent

import primer.console

record Person
    name: Text
    nickname: Text?
end

function greeting(person: Person) returns Text
    if const nickname = person.nickname
        return "Hi, {nickname}"
    end
    return "Hello, {person.name}"
end

function main()
    uses console

    const people = [Person(name: "Maya", nickname: "May"), Person(name: "Sam", nickname: nothing)]
    for person in people
        console.print(greeting(person))
    end

    const numbers = [4, 8]
    console.print("{numbers.at(1) else 0} {numbers.at(5) else 0}")
    console.print("{"42".to_integer() else -1} {"forty-two".to_integer() else -1}")
end
```

It prints:

```
Hi, May
Hello, Sam
8 0
42 -1
```

- **`Text?`** is a `Text` or `nothing`.
- **`else` supplies a fallback.** `numbers.at(5)` is an `Integer?`, and `numbers.at(5) else 0` is a
  plain `Integer`.
- **`if const name = value`** runs its branch only when there is a value, and inside the branch
  `name` holds it.

A `Text?` cannot be used where a `Text` is wanted. Passing one to `console.print` is an error:

```
error: `console.print` expects Text for `text`, but this is Text?.
```

So a program cannot forget the case where the value is missing. Several built-in functions give a
value that may be absent: `text.to_integer()`, `list.first()`, `list.at(i)`, `map.get(key)`.

## 9. Failures

A function that can go wrong says so on its first line, with `fails` and a record that describes
what went wrong. There are no exceptions.

```
module failures

import primer.console

record ParseError
    message: Text
end

function parse_age(text: Text) returns Integer fails ParseError
    const age = text.trim().to_integer() else fail ParseError(message: "`{text}` is not a number")
    if age < 0
        fail ParseError(message: "An age cannot be negative: {age}")
    end
    return age
end

function total_age(texts: List<Text>) returns Integer fails ParseError
    var sum = 0
    for text in texts
        sum = sum + (try parse_age(text))
    end
    return sum
end

function main()
    uses console

    console.print("{parse_age("41") else 0} {parse_age("old") else 0}")

    const total = total_age(["30", " 12 ", "-4"]) else
        console.print("Could not add them up: {error.message}")
        return
    end
    console.print("Total: {total}")
end
```

It prints:

```
41 0
Could not add them up: An age cannot be negative: -4
```

**`fail`** stops the function and hands the caller the failure.

**Every call that can fail is marked.** A call to `parse_age` cannot be written on its own. The
caller picks one of these:

| Written | What happens on a failure |
|---|---|
| `try parse_age(text)` | The failure is passed on to this function's own caller. This function must say `fails ParseError` too. |
| `parse_age(text) else 0` | The value after `else` is used instead. |
| `parse_age(text) else fail Other(...)` | The failure is turned into a different one. |
| `parse_age(text) else return 0` | This function returns early. |
| `parse_age(text) else` at the end of a line | The lines that follow, up to `end`, run. They must finish by leaving: `return`, `fail`, `break` or `continue`. |

Inside the part after `else`, the name `error` holds the failure, as in `error.message` above.

Reading down a function, every place where it can leave early has `try`, `fail`, `return` or `else`
on the line. Nothing leaves without a word saying so.

**`Failure` takes any failure.** Making a record for each function's failures is worth it when callers
need to tell them apart, but a first version of a program, or the top of one, often only needs to say
what went wrong. A function that says `fails Failure` can `try` any call: the failure goes on as a
`Failure`, a built-in record with a `message`, and keeps the message it had.

```
function load(path: Text) returns Integer fails Failure
    uses files
    const text = try files.read(path)          // a FileError, if the file cannot be read
    return try text.trim().to_integer()        // a ConversionError, if it is not a number
end
```

A caller of `load` gets `Cannot read stock.txt: No such file or directory` or `"x3" is not an
integer` in `error.message`. Later, `fails Failure` can be changed to a record of the function's own,
and the checker points at every `try` that then needs `else fail ...`.

## 10. Effects

An *effect* is a way of touching the world outside the program: printing, reading a file, asking
the time. A function that does any of these lists them on a `uses` line, and so does every function
that calls it.

```
module effects

import primer.console
import primer.files

function summary(text: Text) returns Text
    return "{text.lines().length()} lines, {text.length()} characters"
end

function report(path: Text)
    uses console, files

    const text = files.read(path) else
        console.print(error.message)
        return
    end
    console.print("{path}: {summary(text)}")
end

function main()
    uses console, files

    files.write("notes.txt", contents: "first line\nsecond line\n") else
        console.print(error.message)
        return
    end
    report("notes.txt")
    report("missing.txt")
end
```

It prints:

```
notes.txt: 2 lines, 23 characters
Cannot read missing.txt: No such file or directory
```

- **`summary` has no `uses` line.** That is a promise, checked by the checker, that it only computes
  from its arguments. It cannot print, read a file or change anything outside itself, and neither
  can anything it calls.
- **`report` says `uses console, files`**, so `main`, which calls it, must list both as well.
- **Reading and writing files can fail**, so those calls are handled with `else`, as in the last chapter.

Forgetting the line is an error:

```
error: `console.print` uses `console`, but function `greet` does not declare it. Add `uses console` under its signature.
```

Listing an effect that is not needed is an error too, so a `uses` line never claims more than the
function does.

`primer fix` writes these lines for you: it adds the `uses` lines that functions are missing, takes
out the ones they never need, and adds `fails` where `try` passes a failure on. It changes nothing but
first lines, and says what it changed. [Fixing first lines](reference.md#fixing-first-lines) has the
details.

The effects are `clock`, `console`, `environment`, `files`, `foreign`, `hardware`, `log`, `network`,
`process` and `random`. `foreign` is for a program that calls code written in C, which the checker cannot
see into: it names the library, as in `uses foreign "sqlite3"`. `hardware` is for code that reads and
writes the machine's memory and devices by their addresses, as a kernel does.

**An effect can say what it may touch.** `uses files under "reports/"` lets a function read and
write in that folder and nowhere else:

```
module scopes

import primer.console
import primer.files

// May only read and write inside the folder `reports/`.
function save_report(name: Text, text: Text) fails Failure
    uses files under "reports/"
    try files.make_folder("reports")
    try files.write("reports/{name}.txt", contents: text)
end

function main()
    uses console
    uses files under "reports/"

    save_report("may", text: "12 orders") else
        console.print(error.message)
        return
    end
    save_report("../secrets", text: "oops") else console.print(error.message)
    console.print(files.read("reports/may.txt") else "nothing")
end
```

It prints:

```
Cannot write reports/../secrets.txt: it is outside `files under "reports/"`, which is all this function may use
12 orders
```

The name of the file is only known when the program runs, so the scope is checked then too: a path
that leads out of the folder fails, as `../secrets` does here, and the file is not written. In the same
way, `uses network to "api.example.com"` lets a function connect to that host and no other. A function
may call one whose scope is narrower than its own, never wider, and the checker holds every call to that.

`primer check --effects` lists what a whole program can touch, so a reviewer can start from there:

```
primer check --effects scopes.primer
```

```
console
files under reports/
```

This is the feature Primer is built around. To learn what a function can do to your machine you
read one line, not the function and everything it calls.

## 11. Ownership

Lists, maps, texts, records and variants each have exactly one owner. When the owner goes away, the
value is freed. That is how a compiled Primer program manages memory with no garbage collector. Small
values (`Integer`, `Decimal`, `Boolean`) are simply copied, and none of this applies to them.

A function can receive a value in three ways, and the call shows which.

```
module ownership

import primer.console

record Item
    name: Text
    quantity: Integer
end

// Reads the item. The caller keeps it.
function describe(self: Item) returns Text
    return "{self.quantity} x {self.name}"
end

// May change the caller's item, so the call says `change`.
function restock(change item: Item, amount: Integer)
    item.quantity = item.quantity + amount
end

// Takes the list for good, so the call says `move`.
function archive(move items: List<Item>) returns Integer
    return items.length()
end

function main()
    uses console

    var widget = Item(name: "widget", quantity: 2)
    restock(change widget, amount: 5)
    console.print(widget.describe())

    const spare = widget.copy()
    var shelf: List<Item> = []
    shelf.add(move widget)
    shelf.add(move spare)

    for item in shelf
        console.print("On the shelf: {item.describe()}")
    end

    const count = archive(move shelf)
    console.print("Archived {count} items")
end
```

It prints:

```
7 x widget
On the shelf: 7 x widget
On the shelf: 7 x widget
Archived 2 items
```

| Written at the call | Meaning |
|---|---|
| `describe(widget)` or `widget.describe()` | The function reads the value. This is what happens when nothing else is written. |
| `restock(change widget, amount: 5)` | The function may change the caller's value. |
| `shelf.add(move widget)` | The value is given away. The shelf owns it now. |
| `widget.copy()` | A second, separate value is made. |

**A value that was given away is gone.** After `shelf.add(move widget)`, using `widget` again is an
error, and the message points back at the line that gave it away.

**Giving away is never silent.** Writing `var kept = names` for a list `names` is an error:

```
error: This would give `names` away. Write `move names` to hand it over, or `names.copy()` to keep it.
```

A value that was just made needs no marker, since nobody else has it: `shelf.add(Item(name: "nut",
quantity: 1))`.

**`const x = some.place` is a view.** It reads a value where it is, without copying or taking it.
A view cannot be stored or given away, because the value still belongs to its owner:

```
const first = names[0]
kept.add(first)
```

```
error: `first` is only being read here and still belongs to its owner. Write `first.copy()` to make a copy of your own.
```

The rule to remember: **whatever happens to your value is written at the call.** If a call has no
`change` and no `move`, your value is the same afterwards and still yours.

## 12. Functions as values

[Chapter 5](#5-lists-and-maps) passed functions to `filter` and `map`. A function of your own can take
one too: its parameter has a *function type*, which says what the function is given and gives back.

```
module values

import primer.console

function double(number: Integer) returns Integer
    return number * 2
end

function square(number: Integer) returns Integer
    return number * number
end

// Gives back what `step` makes of each number. `step` is a value, of a function type.
function each(numbers: List<Integer>, step: function(Integer) returns Integer) returns List<Integer>
    var results: List<Integer> = []
    for number in numbers
        results.add(step(number))
    end
    return results
end

// Prints a number, and gives it back. It uses the console, and its type says so.
function show_one(number: Integer) returns Integer
    uses console
    console.print("  saw {number}")
    return number
end

// Runs `step` on each number, whatever `step` uses: its caller says.
function each_of(numbers: List<Integer>, step: function(Integer) returns Integer) returns List<Integer>
    uses what step uses
    var results: List<Integer> = []
    for number in numbers
        results.add(step(number))
    end
    return results
end

function main()
    uses console

    const numbers = [1, 2, 3]
    console.print("{each(numbers, step: double)} {each(numbers, step: square)}")
    console.print("{each(numbers, step: function(number) number + 10)}")

    const steps = [double, square]
    for step in steps
        console.print("{step(5)}")
    end

    console.print("{each_of(numbers, step: double)}")
    console.print("{each_of(numbers, step: show_one)}")
end
```

It prints:

```
[2, 4, 6] [1, 4, 9]
[11, 12, 13]
10
25
[2, 4, 6]
  saw 1
  saw 2
  saw 3
[1, 2, 3]
```

**A function type** is written like a function's first line without the names:
`function(Integer) returns Integer`. `each` calls `step` like any function, and can be given a named
function such as `double`, or an anonymous one written on the spot.

**Named functions are values.** `[double, square]` is a list of functions, and a record can have a
function as a field.

**Effects are part of the type.** `show_one` prints, so its type is
`function(Integer) returns Integer uses console`, and it cannot be given to `each`, whose `step` may use
nothing. A function that runs whatever it is given says so with **`uses what step uses`**:
`each_of(numbers, step: double)` then uses nothing, and `each_of(numbers, step: show_one)` uses
`console`, which the caller declares. Nothing reaches the outside world without a `uses` line on the
way.

**What an anonymous function may do.** It can read the values around it, but not change them, and it
cannot fail: a call in it that can fail is handled there, with `else`. It is written only where a
function is passed. To keep a function in a variable or a field, give it a name.

## 13. Generics and interfaces

A *generic* function is written once for many types. An *interface* says what a type can do, such as
being put in order.

```
module generics

import primer.console

// The largest item of any list whose items can be put in order.
function largest<T>(items: List<T>) returns T?
    where T is Comparable
    var best = items.first() else return nothing
    for item in items
        if item > best
            best = item.copy()
        end
    end
    return best
end

// A version number such as 1.10, which comes after 1.9.
record Version implements Comparable, Showable
    major: Integer
    minor: Integer
end

function compare(self: Version, other: Version) returns Integer
    if self.major != other.major
        return self.major - other.major
    end
    return self.minor - other.minor
end

function show(self: Version) returns Text
    return "v{self.major}.{self.minor}"
end

// Two names are the same name, whatever their capital letters.
record Name implements Hashable
    text: Text
end

function equals(self: Name, other: Name) returns Boolean
    return self.text.to_lower() == other.text.to_lower()
end

function hash(self: Name) returns Integer
    return self.text.to_lower().length()
end

function main()
    uses console

    console.print("{largest([3, 9, 4]) else 0} {largest(["pear", "apple"]) else "none"}")
    const versions = [Version(major: 1, minor: 9), Version(major: 1, minor: 10), Version(major: 0, minor: 99)]
    console.print("{largest(versions) else Version(major: 0, minor: 0)} of {versions}")
    console.print("{versions.sort()}")

    var seen: Set<Name> = []
    seen.add(Name(text: "Maya"))
    seen.add(Name(text: "MAYA"))
    console.print("{seen.length()} name, and {Name(text: "maya") == Name(text: "Maya")}")
end
```

It prints:

```
9 pear
v1.10 of [v1.9, v1.10, v0.99]
[v0.99, v1.9, v1.10]
1 name, and true
```

**`largest<T>`** works for a list of any type `T`. The line `where T is Comparable` says what it needs of
`T`: that its values can be compared with `>`. Calling it with a list whose items cannot be put in order
is an error at the call.

**An interface is listed where the type is declared:** `record Version implements Comparable,
Showable`. Then the type writes what the interface needs: `compare` gives a negative number, zero or a
positive number, and `show` gives the text the type is written as, in `"{version}"` and in lists. With
`compare`, `Version` can be compared with `<` and `>`, sorted, and given to `largest`: `v1.10` comes
after `v1.9`, which comparing them as text would get wrong.

**Some interfaces are there already.** `Equatable` (`==`), `Hashable` (a key of a map or an item of a
set) and `Showable` are worked out from a record's fields when it lists them and writes nothing;
`Comparable` always needs a `compare`, since only the type knows its order. A type that writes
`equals`, `hash` or `show` has its own: `Name` is the same name whatever
its capital letters, in `==` and in a set alike. A type that writes `equals` and is `Hashable` writes
`hash` too, so that two equal names have the same hash.

Interfaces of your own are written with `interface`, and a value can be held as the interface it
implements, whatever type it is. [Interfaces](reference.md#interfaces) in the reference has them.

## 14. Tasks and channels

A *task* is a function call that runs at the same time as others. A compiled program runs tasks on all
the cores of the machine.

```
module tasks

import primer.console

// Counts the words of one document. An ordinary function: nothing says it will run as a task.
function count_words(document: Text) returns Integer
    return document.split(" ").length()
end

// Adds up the numbers it receives, until the channel is closed.
function add_up(numbers: Channel<Integer>) returns Integer
    var total = 0
    for number in numbers
        total = total + number
    end
    return total
end

function main()
    uses console

    const documents = ["the cat sat", "on the mat", "and then it slept"]

    // One task for each document, all at once. `end` waits for every one.
    var counts: List<Integer> = []
    together
        for document in documents
            start count_words(document)
        end
    end into counts
    console.print("Words: {counts}")

    // Values sent from here to a task that is running, through a channel.
    const numbers = Channel<Integer>(capacity: 2)
    var totals: List<Integer> = []
    together
        start add_up(numbers)
        for count in counts
            numbers.send(count)
        end
        numbers.close()
    end into totals
    console.print("Total: {totals[0]}")
end
```

It prints:

```
Words: [3, 3, 4]
Total: 10
```

**`together` and `start`.** Inside a `together` block, `start` runs a call as a task. The block's `end`
waits for every task it started, so no task outlives the function that started it. `end into counts`
collects what the tasks returned, in the order they were started, whichever finished first.

**A channel** carries values from one task to another while they run. `send` puts a value in, `for
number in numbers` takes them out until the channel is closed, and `close` says that nothing more will
come. `capacity: 2` lets two values wait in it.

**No two tasks change the same value.** A task can be given a value to read, which nothing may change
until the block ends, or a value to keep, with `move`, but not a value to change:

```
error: A task cannot be given a value to change, because two tasks could then change it at the same time. Have the task return the new value, and collect it with `into`.
```

So a program with tasks needs no locks and cannot have a data race: the checker finds it before the
program runs.

**Failures.** If a task fails, the block stops the others and fails with that failure, which is
handled like any other: `try together`, or `end else ...`. A block can also have a time limit
(`together within 5.0`), and `select` waits for whichever of several channels is ready first. The
reference has them in [Tasks](reference.md#tasks) and [Channels](reference.md#channels).

## 15. JSON

A record that lists `Json` is read from JSON and written as JSON whole.

```
module orders

import primer.console
import primer.json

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

function total(order: Order) returns Decimal
    var sum: Decimal = 0.00
    for line in order.lines
        sum = sum + line.count.to_decimal() * line.price
    end
    return sum
end

// What an order in JSON comes to, or why it is not one.
function describe(text: Text) returns Text
    const order = json.decode<Order>(text) else return "Not an order: {error.message}"
    var how = "in cash"
    match order.payment
        case card(last_four)
            how = "by card ending {last_four}"
        case cash
            how = "in cash"
    end
    return "{order.buyer} pays {total(order)} {how}"
end

function main()
    uses console

    console.print(describe('{"buyer": "Maya", "lines": [{"item": "tea", "count": 2, "price": 3.50}], "payment": {"type": "card", "last_four": "4242"}}'))
    console.print(describe('{"buyer": "Cy", "lines": [{"item": "jam", "count": 1.5, "price": 2}], "payment": {"type": "cash"}}'))

    const order = Order(buyer: "Ben", lines: [], payment: Payment.cash, note: "at the door")
    console.print(json.encode(order))
end
```

It prints:

```
Maya pays 7.00 by card ending 4242
Not an order: lines[0].count: a whole number was expected, but this has a fraction
{"buyer":"Ben","lines":[],"payment":{"type":"cash"},"note":"at the door"}
```

**`json.decode<Order>(text)`** reads the text into an `Order`, fields, lists, variants and all, or fails
with a `json.JsonError` that says where and why. **`json.encode(order)`** writes one.

- **Field names** in the JSON are the names of the fields: `last_four` is `"last_four"`.
- **A variant** is an object whose `"type"` names the case: `{"type": "card", "last_four": "4242"}`.
- **A `Text?` field** may be missing or `null`, and is then `nothing`. Any other field that is missing is
  a failure, and a field the record does not have is passed over.
- **A `Decimal`** keeps the digits as they were written, so `3.50` stays exact.

A record has to say `implements Json`, because its field names then become a format that other
programs read. For JSON whose shape is not known in advance, `json.parse` gives a `json.Value` to take
apart by hand: see [JSON](reference.md#json).

## Where next

What this tutorial leaves out, and where to read about it:

| Topic | See |
|---|---|
| Programs in several files | [Modules](reference.md#modules) and `examples/calculator/` |
| Packages | [Packages](reference.md#packages) |
| Interfaces of your own | [Interfaces](reference.md#interfaces) and `examples/interfaces.primer` |
| Time limits, `select` and stopping tidily on Ctrl-C | [Tasks](reference.md#tasks), [Channels](reference.md#channels) and `examples/tasks.primer` |
| Files that change together or not at all | [Atomically](reference.md#atomically) |
| Running a recorded program again | [Record and replay](reference.md#record-and-replay) |
| Keys and passwords | [Secrets](reference.md#secrets) |
| HTTP, TLS and a web server | [HTTP](reference.md#http) and `examples/web_server/` |
| `Float`, `Byte` and `Bytes` | [Low-level types](reference.md#low-level-types) and `examples/low_level.primer` |
| Building a native executable | [Compiling](reference.md#compiling) |

A larger program to read next is `examples/inventory.primer`, which uses most of what this tutorial
covers in about sixty lines.
