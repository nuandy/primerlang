# Module `tar`

tar: many files and folders as one run of bytes, the format of `.tar` files.

```
import primer.tar

const entries = try tar.read(data)                  // a list of tar.Entry
for entry in entries
    console.print("{entry.kind} {entry.path}: {entry.contents.length()} bytes")
end
const packed = try tar.write([tar.file("notes/a.txt", contents: "hello".to_bytes()), tar.folder("notes/empty")])
```

A `.tar.gz` file is this inside `primer.gzip`: unpack it first, then read it.

`read` gives the paths as the archive has them. An archive from a stranger can name `/etc/passwd` or
`../../home`: ask `tar.stays_inside(entry.path)` before writing an entry to a file.

`write` gives the same bytes every time for the same entries: it writes no time and no owner.

Its functions use no effects.

Types: `TarError`, `Entry`

Functions: `file`, `folder`, `stays_inside`, `read`, `write`

## Types

### record `TarError`

```
record TarError
    message: Text
end
```

What the functions of this module fail with: `message` says why.

### record `Entry`

```
record Entry
    path: Text       // with `/` between the folders
    kind: Text       // "file", "folder", "link" or "other"
    contents: Bytes  // of a file
    target: Text     // of a link: where it leads
    mode: Integer    // who may read, write and run it, as the system counts it: 420 is rw-r--r--
end
```

One thing in an archive.

## Functions

### `file`

```
function file(path: Text, contents: Bytes) returns Entry
```

A file for `write`, which everyone may read and its owner may change.

### `folder`

```
function folder(path: Text) returns Entry
```

A folder for `write`.

### `stays_inside`

```
function stays_inside(path: Text) returns Boolean
```

Whether a path stays inside the folder that an archive is unpacked into: it does not begin at the top
folder, and no part of it is `..`.

Examples:

```
stays_inside("notes/a.txt")
stays_inside("./notes/a..txt")
not stays_inside("/etc/passwd")
not stays_inside("notes/../../a.txt")
not stays_inside("..")
not stays_inside("")
```

### `read`

```
function read(data: Bytes) returns List<Entry> fails TarError
```

Reads an archive: every entry in it, in its order.

Examples:

```
(read(write([file("a.txt", contents: "hello".to_bytes()), folder("empty")]) else []) else []) == [file("a.txt", contents: "hello".to_bytes()), folder("empty")]
(read([]) else [folder("failed")]) == []
(read("not an archive".to_bytes()) else [folder("failed")]) == [folder("failed")]
```

### `write`

```
function write(entries: List<Entry>) returns Bytes fails TarError
```

Writes an archive of these entries, in their order. A file needs its `contents`, a link its `target`.
It fails for a path that does not fit the format: longer than 255 bytes, or with no `/` where it could
be split.

Examples:

```
(write([]) else []).length() == 1024
(write([file("a.txt", contents: "hello".to_bytes())]) else []).length() == 2048
(write([file("", contents: [])]) else []) == []
```
