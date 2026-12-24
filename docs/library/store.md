# Module `store`

A store of keys and values that is kept in one file, and survives a crash.

```
import primer.store

var notes = try store.open("data/notes.store")
try notes.put("greeting", value: "hello")
const found = try notes.get("greeting")             // a Text?: "hello"
try notes.remove("greeting")
```

The file is a log that is only added to. Every change is written at its end and forced to the disk
before the call returns, so a change that has returned is still there after a loss of power, and a
change that was cut short never happened. The store keeps in memory where each key's value is in
the file, and reads a value from the file when it is asked for.

One store may be open for a file at a time, and it belongs to one task. The file is locked while a
program has it open (`files.lock`), so a second program is refused, not left to damage it.

The file begins with the line `Primer store 1`. After it come groups of changes, one for each call
that changed the store:

```
4 bytes     how many bytes the changes take, as a number with its first byte highest
4 bytes     4294967295 less that number, so that a length that was damaged is noticed
the changes
4 bytes     the CRC-32 of the changes
```

A change that sets a key is the byte 1, the length of the key in 4 bytes, the key as UTF-8, the
length of the value in 4 bytes, and the value. A change that removes a key is the byte 2, the
length of the key and the key.

Its functions use `files`.

Types: `StoreError`, `Place`, `Store`, `Changes`, `Reply`, `Request`, `SharedStore`

Functions: `checksum`, `changes`, `open`, `shared`, `serve`

## Types

### record `StoreError`

```
record StoreError
    message: Text
end
```

What the functions of this module fail with: `message` says why.

### record `Place`

```
record Place
    start: Integer
    length: Integer
    group_start: Integer
    group_length: Integer
end
```

Where a value is in the file, along with the group that holds its checksum.

### record `Store`

```
record Store
    path: Text
    places: Map<Text, Place>
    size: Integer         // how long the file is
    changes: Integer      // how many bytes of the file are changes
    needed: Integer       // how many of those set the keys that the store has now
    table: List<Integer>  // for the checksums
    usable: Boolean       // false once the file may not be as this store left it
    cut: Integer          // how many bytes were cut off the end of the file when it was opened
end
```

A store that is open: made by `open`.

#### `cut_off`

```
function cut_off(self: Store) returns Integer
```

How many bytes at the end of the file were cut off when it was opened: a change that did not arrive
whole, which a crash leaves behind. 0 for a file that was whole. A store cannot tell a change that a
crash cut short from a last change that was damaged later, so a program that must know looks here.

#### `close`

```
function close(move self: Store)
    uses files
```

Gives the file back, so that another program can open it. A program that ends gives it back too.

#### `has`

```
function has(self: Store, key: Text) returns Boolean
```

Whether the store has the key.

#### `count`

```
function count(self: Store) returns Integer
```

How many keys the store has.

#### `keys`

```
function keys(self: Store) returns List<Text>
```

The keys, in the order of the alphabet.

#### `get_bytes`

```
function get_bytes(self: Store, key: Text) returns Bytes? fails StoreError
    uses files
```

The value of a key as it is, or nothing if the store does not have the key.

The whole change is read, and has to be the one this store remembers: the key, and the length of the
value. So a file that something else wrote anew gives a failure, and never another key's bytes.

#### `get`

```
function get(self: Store, key: Text) returns Text? fails StoreError
    uses files
```

The value of a key as text, or nothing if the store does not have the key.

#### `get_bytes_verified`

```
function get_bytes_verified(self: Store, key: Text) returns Bytes? fails StoreError
    uses files
```

Reads the value of `key` and verifies the CRC-32 checksum of its enclosing group on disk before
returning it. Detects silent corruption of stored bytes even after the store was opened.

#### `get_verified`

```
function get_verified(self: Store, key: Text) returns Text? fails StoreError
    uses files
```

Reads the text value of `key` after verifying its enclosing group's CRC-32 checksum on disk.

#### `verify`

```
function verify(self: Store) fails StoreError
    uses files
```

Scans every group in the store file and verifies all headers and CRC-32 checksums.

#### `file_size`

```
function file_size(self: Store) returns Integer
```

How long the file is, in bytes.

#### `wasted`

```
function wasted(self: Store) returns Integer
```

How many bytes of the file are changes that later changes replaced or undid. `compact` gives them back.

#### `apply`

```
function apply(change self: Store, planned: Changes) fails StoreError
    uses files
```

Makes all the changes or, if the program or the machine stops part way, none of them. When this
returns, they are on the disk.

#### `put`

```
function put(change self: Store, key: Text, value: Text) fails StoreError
    uses files
```

Has `key` hold this text, in place of what it held. It is on the disk when this returns.

#### `put_bytes`

```
function put_bytes(change self: Store, key: Text, value: Bytes) fails StoreError
    uses files
```

The same for bytes.

#### `remove`

```
function remove(change self: Store, key: Text) fails StoreError
    uses files
```

Removes a key. Nothing happens if the store does not have it.

#### `compact`

```
function compact(change self: Store) fails StoreError
    uses files
```

Writes the file anew with only what the store still has, and puts it in the place of the old one in
one step (`files.replace`). A crash leaves the old file or the new one, and both hold everything. The
new file keeps the permissions of the old one, and the lock.

### record `Changes`

```
record Changes
    body: Bytes            // the changes as they are written in the file
    keys: List<Text>
    starts: List<Integer>  // where each value begins in `body`, or -1 for a key that is removed
    lengths: List<Integer>
end
```

Changes that are made together: see `apply`.

#### `put`

```
function put(change self: Changes, key: Text, value: Text)
```

Adds to the changes that `key` holds this text.

#### `put_bytes`

```
function put_bytes(change self: Changes, key: Text, value: Bytes)
```

The same for bytes.

#### `remove`

```
function remove(change self: Changes, key: Text)
```

Adds to the changes that `key` is taken out.

### variant `Reply`

```
variant Reply
    ok
    text_value(value: Text?)
    flag(value: Boolean)
    key_list(items: List<Text>)
    failed(message: Text)
end
```

Answer returned by the owning store task to a calling task.

### variant `Request`

```
variant Request
    get(key: Text)
    get_verified(key: Text)
    put(key: Text, value: Text)
    remove(key: Text)
    has(key: Text)
    keys
    compact
end
```

One operation sent to the task that owns the `Store`.

### record `SharedStore`

```
record SharedStore
    turn: Channel<Integer>
    requests: Channel<Request>
    replies: Channel<Reply>
end
```

A handle for safely sharing one owned `Store` across multiple concurrent tasks in `together`.
One task runs `store.serve(move db, handle: handle)`, and any number of tasks call `handle.get`,
`handle.put`, `handle.remove`, `handle.has`, `handle.keys`, `handle.compact`, and `handle.stop`.

#### `stop`

```
function stop(self: SharedStore)
```

Closes the request channel, causing the `serve` task to finish and close the underlying store.

#### `get`

```
function get(self: SharedStore, key: Text) returns Text? fails StoreError
```

As `get` of a `Store`, from any task.

#### `get_verified`

```
function get_verified(self: SharedStore, key: Text) returns Text? fails StoreError
```

As `get_verified` of a `Store`, from any task.

#### `put`

```
function put(self: SharedStore, key: Text, value: Text) fails StoreError
```

As `put` of a `Store`, from any task.

#### `remove`

```
function remove(self: SharedStore, key: Text) fails StoreError
```

As `remove` of a `Store`, from any task.

#### `has`

```
function has(self: SharedStore, key: Text) returns Boolean fails StoreError
```

As `has` of a `Store`, from any task.

#### `keys`

```
function keys(self: SharedStore) returns List<Text> fails StoreError
```

As `keys` of a `Store`, from any task.

#### `compact`

```
function compact(self: SharedStore) fails StoreError
```

As `compact` of a `Store`, from any task.

## Functions

### `checksum`

```
function checksum(data: Bytes) returns Integer
```

The CRC-32 of some bytes, as zip and PNG files use it: a number that is almost sure to change when
the bytes are damaged by accident. It does not stand in the way of someone who changes them on purpose.

Examples:

```
checksum([]) == 0
checksum("123456789".to_bytes()) == 0xCBF43926
```

### `changes`

```
function changes() returns Changes
```

No changes yet. They are added with `put`, `put_bytes` and `remove`, and made with `apply`.

Examples:

```
changes().keys.is_empty()
```

### `open`

```
function open(path: Text) returns Store fails StoreError
    uses files
```

Opens the store in a file, or makes the file if it is not there: for its owner alone.

The file is taken for this program with `files.lock`, so a second program that opens it is refused
until this one ends or calls `close`.

A change that a crash cut short is at the end of the file, and is cut off: it never happened.
`cut_off` says how many bytes that was. A file that is damaged anywhere else, or that is not a store,
is refused and left as it is. The file is read a piece at a time, so opening takes memory for the keys
and for the largest group of changes, not for the whole file.

### `shared`

```
function shared() returns SharedStore
```

Creates a `SharedStore` handle ready to be served by `store.serve` and used by concurrent tasks.

### `serve`

```
function serve(move db: Store, handle: SharedStore)
    uses files
```

Owns `db` inside a dedicated task, serving requests from `handle` until `handle.stop()` is called,
then closes `db`.
