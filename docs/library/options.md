# Module `options`

The options a program is started with: `--verbose`, `-o out.txt`, and the arguments after them.

```
import primer.options

var wanted = options.declare("copy", about: "Copies a file.")
wanted.add("-v, --verbose", about: "say what is done")
wanted.add("-o, --output FILE", about: "where the copy goes")
wanted.takes("FILE", about: "the file to copy")

const given = wanted.read(environment.arguments()) else
    console.print(error.message)                         // Unknown option `--verbos`.
    return
end
given.has("verbose")       // true or false
given.value("output")      // the text after -o or --output, or nothing
given.arguments            // what is not an option
wanted.help()              // the text that `--help` asks for
```

An option is declared the way the help shows it. A word after the names says that the option takes a
value. Nothing here needs an effect: the arguments are handed in, and what is done with a mistake or
with `--help` is the program's choice.

How arguments are read:

```
--name            an option          --name=value, --name value    an option with its value
-n                the same, short    -n value, -nvalue             ... and its value
-vq               -v and -q          --                            everything after it is an argument
-                 an argument
```

Its functions use no effects.

Types: `OptionsError`, `Option`, `Options`, `Valued`, `Given`, `Subcommand`, `Commands`, `Chosen`

Functions: `declare`, `commands`

## Types

### record `OptionsError`

```
record OptionsError
    message: Text
end
```

What `read` fails with when the arguments are not what the program takes: `message` is for the user.

### record `Option`

```
record Option
    long: Text         // `output`, or empty
    short: Text        // `o`, or empty
    placeholder: Text  // `FILE` if the option takes a value, or empty
    about: Text
    required: Boolean
    default_value: Text?
end
```

One option as it was declared.

### record `Options`

```
record Options
    program: Text
    about: Text
    declared: List<Option>
    pattern: Text         // the arguments, as the help shows them: `FILE...`
    pattern_about: Text
    first_ends: Boolean   // nothing after the first argument is an option
    mistakes: List<Text>  // what is wrong with the declaration, which `read` reports
end
```

What a program takes on its command line: made by `declare`, and added to by `add` and the like.

#### `add`

```
function add(change self: Options, written: Text, about: Text)
```

Declares an option, written the way the help shows it: `--check`, `-v, --verbose`, or with a word
for its value, `-o, --output FILE`.

#### `add_required`

```
function add_required(change self: Options, written: Text, about: Text)
```

Declares an option whose value must be provided (unless `--help` is given).

#### `add_default`

```
function add_default(change self: Options, written: Text, default: Text, about: Text)
```

Declares an option with a default value used by `value`, `integer`, and `float` when not passed.

#### `takes`

```
function takes(change self: Options, pattern: Text, about: Text)
```

Declares the arguments, written the way the help shows them: `FILE`, `FILE...` for one or more,
`[FILE]` for one that may be left out, `[FILE...]` for any number.

#### `options_first`

```
function options_first(change self: Options)
```

After the first argument, nothing is an option: for a program that starts another one and hands it
the rest, as `run FILE [ARGUMENTS...]` does.

#### `read`

```
function read(self: Options, arguments: List<Text>) returns Given fails OptionsError
```

Reads what the program was started with: `environment.arguments()`. Fails with what is wrong, in
words for the person who typed it. When `--help` is among them, the arguments are not counted.

#### `suggest`

```
function suggest(self: Options, mistyped: Text) returns Text?
```

Suggests the closest declared long option name (without `--`) for a misspelt option, or `nothing`
if no declared option is within edit distance 2.

#### `usage`

```
function usage(self: Options) returns Text
```

The first line of the help: `Usage: copy [OPTIONS] FILE`.

#### `help`

```
function help(self: Options) returns Text
```

What `--help` asks for: how the program is started, what it is for, and each option with what it
does.

### record `Valued`

```
record Valued
    name: Text
    value: Text
end
```

An option with a value, as it was given.

### record `Given`

```
record Given
    flags: List<Text>
    valued: List<Valued>
    defaults: List<Valued>
    arguments: List<Text>  // what is not an option, in the order it was given
end
```

What a program was started with.

#### `has`

```
function has(self: Given, name: Text) returns Boolean
```

True if the option was given. It is asked for by its long name, without the `--`: `given.has("check")`.
An option that has only a letter is asked for by the letter.

#### `value`

```
function value(self: Given, name: Text) returns Text?
```

The value the option was given, its default if declared with `add_default`, or nothing.
If it was given more than once, the last one counts.

#### `integer`

```
function integer(self: Given, name: Text) returns Integer? fails OptionsError
```

The value of the option parsed as an Integer, or nothing if not given (and no default).

#### `float`

```
function float(self: Given, name: Text) returns Float? fails OptionsError
```

The value of the option parsed as a Float, or nothing if not given (and no default).

#### `values`

```
function values(self: Given, name: Text) returns List<Text>
```

Every value the option was given, in that order: for an option that may be repeated.

### record `Subcommand`

```
record Subcommand
    name: Text
    spec: Options
end
```

One subcommand registered under a `Commands` dispatcher.

### record `Commands`

```
record Commands
    program: Text
    about: Text
    subcommands: List<Subcommand>
    mistakes: List<Text>
end
```

A program with named subcommands, each having its own options and arguments.

#### `add_command`

```
function add_command(change self: Commands, move sub: Options)
```

Registers a subcommand whose `program` field is the subcommand name (e.g. `options.declare("add", about: ...)`).

#### `read`

```
function read(self: Commands, arguments: List<Text>) returns Chosen fails OptionsError
```

Reads top-level arguments, dispatches to the named subcommand, and parses its options/arguments.

#### `help`

```
function help(self: Commands) returns Text
```

Top-level help text listing every subcommand and its description.

#### `help_for`

```
function help_for(self: Commands, name: Text) returns Text?
```

Help text for a specific subcommand, or `nothing` if no such subcommand was registered.

### record `Chosen`

```
record Chosen
    command: Text
    given: Given
end
```

The subcommand that was invoked and its parsed options/arguments.
When top-level `--help` or `-h` was given, `command` is empty and `given.has("help")` is true.

## Functions

### `declare`

```
function declare(program: Text, about: Text) returns Options
```

The options of a program, to begin with only `--help`. `program` is what is typed to start it.

### `commands`

```
function commands(program: Text, about: Text) returns Commands
```

Declares a command-line tool that dispatches to named subcommands.
