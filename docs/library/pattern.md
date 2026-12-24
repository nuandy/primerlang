# Module `pattern`

Patterns: saying what shape a piece of text has, and finding the pieces of that shape.

```
import primer.pattern

const date = try pattern.read('(\d{4})-(\d\d)-(\d\d)')
if const found = date.first_in("due on 2026-12-03")
    console.print(found.text)                    // 2026-12-03
end
```

A pattern is written the way regular expressions are written nearly everywhere, and best inside
single quotes, where `\` and `{` stand for themselves. Looking for a pattern takes time in step with
the length of the text times the size of the pattern, and never more: no text makes it slow. To keep
that promise, a pattern cannot look ahead or behind, or refer back to a group it has already read.

Its functions use no effects.

Types: `Pattern`, `Match`, `PatternError`, `Step`

Functions: `escaped`, `compile`, `read`

## Types

### record `Pattern`

```
record Pattern
    written: Text      // as it was written
    steps: List<Step>
    groups: Integer    // how many groups in brackets it has
    names: List<Text>  // the name of each group; empty for a group without one
    unicode: Boolean   // (?u): \w, \b, \d, \s and (?i) cover Unicode letters, digits and spaces
end
```

A pattern that has been read and is ready to use.

#### `matches`

```
function matches(self: Pattern, text: Text) returns Boolean
```

True if the whole text fits the pattern.

Examples:

```
tried('\d+').matches("2026")
not tried('\d+').matches("2026 AD")
tried('colou?r').matches("color")
tried('(?i)primer').matches("PRIMER")
```

#### `is_in`

```
function is_in(self: Pattern, text: Text) returns Boolean
```

True if some part of the text fits the pattern.

Examples:

```
tried('\d+').is_in("2026 AD")
not tried('^\d+$').is_in("2026 AD")
tried('\bcat\b').is_in("a cat sat")
not tried('\bcat\b').is_in("concatenate")
```

#### `first_in`

```
function first_in(self: Pattern, text: Text) returns Match?
```

The first part of the text that fits: the one that begins earliest. `nothing` if no part fits.

Examples:

```
(tried('\d+').first_in("room 12, floor 3") else no_match()).text == "12"
(tried('\d+').first_in("room 12, floor 3") else no_match()).start == 5
(tried('(\w+)@(\w+)').first_in("ada@example") else no_match()).groups == ["ada", "example"]
(tried('(?<key>\w+)=(?<value>\w*)').first_in("size=10") else no_match()).named.get("value") == "10"
tried('\d+').first_in("no numbers") == nothing
```

#### `all_in`

```
function all_in(self: Pattern, text: Text) returns List<Match>
```

Every part of the text that fits, from first to last. They do not overlap.

Examples:

```
tried('\d+').all_in("room 12, floor 3").length() == 2
tried('a*').all_in("baa").length() == 3
```

#### `replace_in`

```
function replace_in(self: Pattern, text: Text, with: Text) returns Text
```

The text with every part that fits replaced by `with`, which is put in as it is.

Examples:

```
tried('\s+').replace_in("a  b \t c", with: " ") == "a b c"
tried('x*').replace_in("abc", with: "-") == "-a-b-c-"
```

#### `replace_each`

```
function replace_each(self: Pattern, text: Text, using: function(Match) returns Text) returns Text
```

The text with every part that fits replaced by what `using` gives for it.

#### `split`

```
function split(self: Pattern, text: Text) returns List<Text>
```

The pieces of the text between the parts that fit.

Examples:

```
tried('\s*,\s*').split("tea , milk,sugar") == ["tea", "milk", "sugar"]
tried(',').split("") == [""]
```

### record `Match`

```
record Match
    text: Text              // the part of the text that fits
    start: Integer          // where it begins, counting characters from 0
    groups: List<Text?>     // what each `(...)` fits, in the order of their `(`; `nothing` for one that took no part
    named: Map<Text, Text>  // the same, for the groups that have a name and took part
end
```

One place in a text that fits a pattern.

#### `group`

```
function group(self: Match, number: Integer) returns Text?
```

What one group of the pattern took. The groups are counted from 1, in the order of their `(`, and
group 0 is the whole match. `nothing` for a group that took no part, and for a number that the
pattern has no group for.

Examples:

```
(tried('(\w+)@(\w+)').first_in("ada@example") else no_match()).group(2) == "example"
(tried('(a)|(b)').first_in("b") else no_match()).group(1) == nothing
(tried('(a)|(b)').first_in("b") else no_match()).group(0) == "b"
(tried('(a)|(b)').first_in("b") else no_match()).group(3) == nothing
```

#### `group_named`

```
function group_named(self: Match, name: Text) returns Text?
```

What the group with this name took. `nothing` if it took no part, and if there is no such group.

Examples:

```
(tried('(?<key>\w+)=(?<value>\w*)').first_in("size=10") else no_match()).group_named("key") == "size"
(tried('(?<key>\w+)=(?<value>\w*)').first_in("size=10") else no_match()).group_named("size") == nothing
```

### record `PatternError`

```
record PatternError
    message: Text  // says where in the pattern the trouble is
end
```

What `read` fails with when a pattern is not written as one.

### variant `Step`

```
variant Step
    character(code: Integer)                 // this character
    one_of(ranges: List<Integer>)            // a character in one of these ranges: first, last, first, last...
    either(first: Integer, second: Integer)  // go on from both places; `first` is the one preferred
    go_to(by: Integer)
    mark(slot: Integer)                      // a group begins or ends here
    text_start
    text_end
    line_start
    line_end
    word_edge
    no_word_edge
    done
end
```

One step of a pattern that has been read. The numbers in `either` and `go_to` count steps from the
step itself, so a run of steps can be copied to another place as it is.

## Functions

### `escaped`

```
function escaped(text: Text) returns Text
```

A pattern, as text, that fits exactly this text: every character that means something in a pattern
has a `\` put before it.

Examples:

```
escaped("1+1=2") == '1\+1=2'
tried(escaped("a.b*")).matches("a.b*")
```

### `compile`

```
function compile(written: Text) returns Pattern
```

Compiles a literal pattern checked at compile time by the Primer checker.

### `read`

```
function read(written: Text) returns Pattern fails PatternError
```

Reads a pattern. What can be written in one:

```
a  é  \.          a character; `\` before one that would mean something else
.                 any character but a line end
\d  \w  \s        a digit, a character of a word (letter, digit or _), a space of any kind
\D  \W  \S        any character that is not one
[abc]  [a-z]      one of these characters; [^abc] any character but these
\n \t \r \f \v \0 \x41 \u00E9 \U0001F600      a character by its name or number
ab  a|b           one after the other; one or the other
a*  a+  a?        any number of times; at least once; once or not at all
a{3} a{2,} a{2,5} this many times
a*? a+? a??       the same, taking as few as it can
(ab)              a group, remembered in the match; (?:ab) one that is not remembered;
                  (?<name>ab) one with a name
^  $              the start and the end of the text
\b  \B            the edge of a word, and anywhere that is not one
(?i) (?m) (?s)    at the very start: capitals and small letters are the same; `^` and `$` fit at
                  every line; `.` fits a line end too
```

Examples:

```
refused('a(b') == "character 2 of the pattern: this `(` is never closed"
refused('a{2,1}') == "character 2 of the pattern: the larger count comes second, as in `\{2,5\}`"
refused('(a)\1') == "character 4 of the pattern: referring back to a group, as `\\1` does elsewhere, is not part of these patterns, which are made to take no longer than the text is long"
refused('a(b)') == ""
```
