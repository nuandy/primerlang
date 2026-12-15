# Module `paths`

Paths: the names of files and folders, taken apart and put together.

```
import primer.paths

paths.join("notes/2026", with: "may.txt")   // "notes/2026/may.txt"
paths.name("notes/2026/may.txt")            // "may.txt"
paths.extension("notes/2026/may.txt")       // "txt"
paths.folder("notes/2026/may.txt")          // "notes/2026"
paths.clean("notes/./old/../may.txt")       // "notes/may.txt"
```

These functions only look at the text of a path. None of them asks whether there is such a file,
so none of them needs `uses files`. `files.absolute(path)` in `primer.files` gives a path from
the top folder, because that depends on the folder the program runs in.

The parts of a path are separated by `/`.

Its functions use no effects.

Functions: `join`, `name`, `extension`, `without_extension`, `folder`, `is_absolute`, `clean`, `with_extension`, `relative`, `matches`

## Functions

### `join`

```
function join(path: Text, with: Text) returns Text
```

The two put together with one `/` between them: a folder and what is in it. If one of them is
empty, the other is the answer. Nothing else is changed: `clean` works out `.` and `..`.

Examples:

```
join("notes", with: "may.txt") == "notes/may.txt"
join("notes/", with: "/may.txt") == "notes/may.txt"
join(join("notes", with: "2026"), with: "may.txt") == "notes/2026/may.txt"
join("/", with: "tmp") == "/tmp"
join("", with: "may.txt") == "may.txt"
join("notes", with: "") == "notes"
join(".", with: "tool") == "./tool"
```

### `name`

```
function name(path: Text) returns Text
```

The last part of a path: the name of the file or the folder itself.

Examples:

```
name("notes/2026/may.txt") == "may.txt"
name("may.txt") == "may.txt"
name("notes/2026/") == "2026"
name("/") == ""
name("") == ""
```

### `extension`

```
function extension(path: Text) returns Text
```

What follows the last `.` of the name, without the `.`: "txt". Empty if the name has no `.`, or
only one that it begins with, as `.profile` does.

Examples:

```
extension("notes/may.txt") == "txt"
extension("backup.tar.gz") == "gz"
extension("notes.d/may") == ""
extension(".profile") == ""
extension(".profile.old") == "old"
extension("may.") == ""
extension("") == ""
```

### `without_extension`

```
function without_extension(path: Text) returns Text
```

The path without its extension and the `.` before it.

Examples:

```
without_extension("notes/may.txt") == "notes/may"
without_extension("backup.tar.gz") == "backup.tar"
without_extension("notes.d/may") == "notes.d/may"
without_extension(".profile") == ".profile"
without_extension("may.") == "may."
```

### `folder`

```
function folder(path: Text) returns Text
```

The folder that the last part of the path is in. "." is the folder the program runs in.

Examples:

```
folder("notes/2026/may.txt") == "notes/2026"
folder("notes/2026/") == "notes"
folder("may.txt") == "."
folder("/may.txt") == "/"
folder("/") == "/"
folder("") == "."
```

### `is_absolute`

```
function is_absolute(path: Text) returns Boolean
```

True if the path begins at the top folder.

Examples:

```
is_absolute("/tmp/a")
not is_absolute("tmp/a")
not is_absolute("")
```

### `clean`

```
function clean(path: Text) returns Text
```

The shortest way to write the same path: without `.` parts, without a `/` that is doubled or at
the end, and with each `..` taken together with the part before it. Only the text is looked at:
if `old` is a link to another folder, `old/..` is not where the cleaned path leads.

Examples:

```
clean("notes/./old/../may.txt") == "notes/may.txt"
clean("notes//2026/") == "notes/2026"
clean("./may.txt") == "may.txt"
clean("../may.txt") == "../may.txt"
clean("notes/../../may.txt") == "../may.txt"
clean("/../tmp/./a") == "/tmp/a"
clean("notes/..") == "."
clean("") == "."
clean("///") == "/"
```

### `with_extension`

```
function with_extension(path: Text, to: Text) returns Text
```

The path with its extension changed to `to`, or removed when `to` is empty. A leading `.` on `to`
is ignored so both `"md"` and `".md"` work.

Examples:

```
with_extension("notes/may.txt", to: "md") == "notes/may.md"
with_extension("notes/may.txt", to: ".md") == "notes/may.md"
with_extension("notes/may", to: "md") == "notes/may.md"
with_extension("notes/may.txt", to: "") == "notes/may"
with_extension("backup.tar.gz", to: "bz2") == "backup.tar.bz2"
```

### `relative`

```
function relative(path: Text, from: Text) returns Text
```

The path from folder `from` to `path`, so that `paths.clean(paths.join(from, with: relative(path, from: from)))`
leads to the same place as `paths.clean(path)`. If one is absolute and the other is not, returns
`clean(path)`.

Examples:

```
relative("/a/b/c.txt", from: "/a/d") == "../b/c.txt"
relative("/a/b/c.txt", from: "/a/b") == "c.txt"
relative("/a/b", from: "/a/b") == "."
relative("/a", from: "/a/b/c") == "../.."
relative("notes/2026/may.txt", from: "notes/2025") == "../2026/may.txt"
relative("notes/may.txt", from: ".") == "notes/may.txt"
relative("/a/b", from: "c/d") == "/a/b"
```

### `matches`

```
function matches(path: Text, pattern: Text) returns Boolean
```

True if `path` matches a glob `pattern`.
Supports `*` (any non-`/` characters), `?` (one non-`/` character), `**` (any characters including
`/`, and `**/` matches zero or more folders), and `[abc]` / `[a-z]` / `[!a-z]` character classes.

Examples:

```
matches("src/main.primer", pattern: "**/*.primer")
matches("main.primer", pattern: "**/*.primer")
matches("src/a/b/main.primer", pattern: "src/**/main.primer")
matches("src/main.primer", pattern: "src/**/main.primer")
not matches("src/a/b.primer", pattern: "src/*.primer")
matches("src/a.primer", pattern: "src/*.primer")
matches("test4.txt", pattern: "test[0-9].txt")
matches("testx.txt", pattern: "test[!0-9].txt")
not matches("a/b", pattern: "a?b")
matches("a_b", pattern: "a?b")
```
