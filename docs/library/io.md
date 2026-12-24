# Module `io`

Streaming I/O: Reader and Writer interfaces, in-memory streams, buffered line reading and writing,
and chunked streaming across open files (`files.File`), connections (`network.Connection`), and closures.

Its functions use `files`.

Types: `Reader`, `Writer`, `ByteReader`, `ByteWriter`, `BufferedWriter`, `LineReader`

Functions: `byte_reader`, `text_reader`, `byte_writer`, `copy_chunked`, `copy_stream`, `copy_limit`, `read_all`, `read_exact`, `stream_copy`, `copy_file`, `read_all_file`, `copy_file_to_connection`, `copy_connection_to_file`, `buffered_writer`, `line_reader`, `line_reader_chunked`, `read_lines`, `walk_each`, `walk`, `glob`

## Types

### interface `Reader`

```
interface Reader
    function read(change self, count: Integer) returns Bytes? fails Failure
end
```

A source of bytes that can be read a piece at a time. `read` gives `nothing` at the end.

### interface `Writer`

```
interface Writer
    function write(change self, data: Bytes) fails Failure
end
```

A sink of bytes that can be written to a piece at a time.

### record `ByteReader`

```
record ByteReader implements Reader
    data: Bytes
    offset: Integer
end
```

Reads bytes from an in-memory `Bytes` buffer a chunk at a time.

#### `remaining`

```
function remaining(self: ByteReader) returns Integer
```

How many bytes are still to be read.

#### `is_at_end`

```
function is_at_end(self: ByteReader) returns Boolean
```

Whether all of them have been read.

#### `read`

```
function read(change self: ByteReader, count: Integer) returns Bytes? fails Failure
```

The next bytes, at most `count` of them, or `nothing` once all have been read. Fails if `count` is not above 0.

### record `ByteWriter`

```
record ByteWriter implements Writer
    data: Bytes
end
```

Writes bytes into an in-memory `Bytes` buffer.

#### `write`

```
function write(change self: ByteWriter, data: Bytes) fails Failure
```

Adds the bytes to what is held.

#### `write_text`

```
function write_text(change self: ByteWriter, text: Text)
```

Adds the bytes of a text to what is held.

#### `to_bytes`

```
function to_bytes(self: ByteWriter) returns Bytes
```

A copy of what is held.

#### `to_text`

```
function to_text(self: ByteWriter) returns Text fails ConversionError
```

What is held as a text. Fails if it is not UTF-8.

#### `length`

```
function length(self: ByteWriter) returns Integer
```

How many bytes are held.

#### `clear`

```
function clear(change self: ByteWriter)
```

Forgets what is held.

### record `BufferedWriter`

```
record BufferedWriter
    buffer: Bytes
    capacity: Integer
end
```

Buffers small writes in memory and flushes in larger chunks to reduce syscalls.

#### `write_to_file`

```
function write_to_file(change self: BufferedWriter, data: Bytes, to: files.File) fails FileError
```

Writes bytes to a file by way of the buffer. They are all in the file only after `flush_file`.

#### `write_text_to_file`

```
function write_text_to_file(change self: BufferedWriter, text: Text, to: files.File) fails FileError
```

The same for a text.

#### `flush_file`

```
function flush_file(change self: BufferedWriter, to: files.File) fails FileError
```

Writes to the file what is still in the buffer.

#### `write_to_connection`

```
function write_to_connection(change self: BufferedWriter, data: Bytes, to: network.Connection) fails NetError
```

Writes bytes to a connection by way of the buffer. They are all sent only after `flush_connection`.

#### `flush_connection`

```
function flush_connection(change self: BufferedWriter, to: network.Connection) fails NetError
```

Sends what is still in the buffer.

### record `LineReader`

```
record LineReader
    buffer: Bytes
    offset: Integer
    eof: Boolean
    chunk_size: Integer
end
```

Buffered line-by-line reader (strips trailing `\n` and `\r\n`, constant memory per line).

#### `next_line_from_file`

```
function next_line_from_file(change self: LineReader, from: files.File) returns Text? fails FileError
```

Reads the next line from an open `files.File`, or `nothing` at EOF.

#### `next_line`

```
function next_line<R>(change self: LineReader, change from: R) returns Text? fails Failure
    where R is Reader
```

Reads the next line from any `Reader`, or `nothing` at EOF.

## Functions

### `byte_reader`

```
function byte_reader(move data: Bytes) returns ByteReader
```

A `ByteReader` of these bytes, from the first on.

### `text_reader`

```
function text_reader(text: Text) returns ByteReader
```

A `ByteReader` of the bytes of a text.

### `byte_writer`

```
function byte_writer() returns ByteWriter
```

A `ByteWriter` that holds nothing yet.

### `copy_chunked`

```
function copy_chunked<R, W>(change from: R, change to: W, chunk_size: Integer) returns Integer fails Failure
    where R is Reader
    where W is Writer
```

Copies all remaining bytes from `from` to `to` in chunks of `chunk_size` bytes.
Returns the total number of bytes copied.

### `copy_stream`

```
function copy_stream<R, W>(change from: R, change to: W) returns Integer fails Failure
    where R is Reader
    where W is Writer
```

Copies all remaining bytes from `from` to `to` in 64 KiB chunks.

### `copy_limit`

```
function copy_limit<R, W>(change from: R, change to: W, limit: Integer) returns Integer fails Failure
    where R is Reader
    where W is Writer
```

Copies at most `limit` bytes from `from` to `to`.

### `read_all`

```
function read_all<R>(change from: R) returns Bytes fails Failure
    where R is Reader
```

Reads all remaining bytes from `from`.

### `read_exact`

```
function read_exact<R>(change from: R, count: Integer) returns Bytes fails Failure
    where R is Reader
```

Reads exactly `count` bytes from `from`, or fails if EOF is reached early.

### `stream_copy`

```
function stream_copy(source: function(Integer) returns Bytes? fails Failure, sink: function(Bytes) fails Failure, chunk_size: Integer) returns Integer fails Failure
```

Universal closure-based streaming copy: pumps chunks from `source` into `sink` until `source` returns `nothing`.

### `copy_file`

```
function copy_file(from: files.File, to: files.File) returns Integer fails FileError
```

Streams an open `files.File` into another open `files.File` in 64 KiB chunks.

### `read_all_file`

```
function read_all_file(file: files.File) returns Bytes fails FileError
```

Reads all remaining bytes from an open `files.File`.

### `copy_file_to_connection`

```
function copy_file_to_connection(from: files.File, to: network.Connection) returns Integer fails Failure
```

Streams an open `files.File` directly to a `network.Connection` in 64 KiB chunks.

### `copy_connection_to_file`

```
function copy_connection_to_file(from: network.Connection, to: files.File) returns Integer fails Failure
```

Streams a `network.Connection` directly into an open `files.File` until the peer closes.

### `buffered_writer`

```
function buffered_writer(capacity: Integer) returns BufferedWriter
```

A `BufferedWriter` that keeps up to `capacity` bytes before it writes them, or 8192 if `capacity` is not above 0.

### `line_reader`

```
function line_reader() returns LineReader
```

A `LineReader` that has read nothing yet. It reads 8192 bytes at a time.

### `line_reader_chunked`

```
function line_reader_chunked(chunk_size: Integer) returns LineReader
```

The same, reading `chunk_size` bytes at a time, or 8192 if that is not above 0.

### `read_lines`

```
function read_lines(file: files.File, on_line: function(Text)) fails FileError
    uses what on_line uses
```

Streams every line of an open `files.File` to `on_line` without loading the whole file into memory.

### `walk_each`

```
function walk_each(folder: Text, on_file: function(Text)) fails FileError
    uses files
    uses what on_file uses
```

Recursively visits every file under `folder` in sorted order, calling `on_file` with each file's
path. Symbolic links to folders are not followed so cycles cannot occur.

### `walk`

```
function walk(folder: Text) returns List<Text> fails FileError
    uses files
```

Returns the sorted paths of all files recursively under `folder`. Symbolic links to folders are
not followed.

### `glob`

```
function glob(folder: Text, pattern: Text) returns List<Text> fails FileError
    uses files
```

Recursively finds all files under `folder` whose path relative to `folder` matches `pattern`
(see `paths.matches` for `*`, `?`, `**`, and `[abc]` glob syntax), in sorted order.
