# Module `url`

Addresses: `https://example.com:8443/notes/may?page=2#top` taken apart and put together.

```
import primer.url

const address = try url.parse("https://example.com/search?q=green%20tea&page=2")
address.host                     // "example.com"
address.path                     // "/search"
address.value("q")               // "green tea"
address.write()                  // the address as text again

url.encode("green tea & milk")   // "green%20tea%20%26%20milk": safe as one part of an address
url.query(["q": "green tea"])    // "q=green%20tea"
try url.from_path("/home/ada/my notes.txt")   // "file:///home/ada/my%20notes.txt"
```

The parts of a `Url` are kept as they are written in the address, so `write` gives the address back.
What is written with `%` in a part is read with `decode`, or with `value`, `values`, `segments` and
`to_path`, which decode what they give.

Nothing here asks the network. Whether there is such a host is for `primer.http` to find out.

Its functions use no effects.

Types: `UrlError`, `Url`, `Pair`

Functions: `encode`, `decode`, `parse`, `from_path`, `to_path`, `query`

## Types

### record `UrlError`

```
record UrlError
    message: Text
end
```

What the functions of this module fail with: `message` says why.

### record `Url`

```
record Url
    scheme: Text    // "https", in small letters
    user: Text      // what stands before `@`, as written: "ada", or empty
    host: Text      // "example.com", in small letters. An IPv6 address is without its brackets
    port: Integer?  // the port that is written, or nothing
    path: Text      // "/notes/may", as written
    query: Text     // what follows `?`, as written: "page=2&sort=name", or empty
    fragment: Text  // what follows `#`, as written, or empty
end
```

An address, taken apart.

#### `write`

```
function write(self: Url) returns Text
```

The address as text.

Examples:

```
(parse("https://ada@example.com:8443/notes/may?page=2#top") else nowhere()).write() == "https://ada@example.com:8443/notes/may?page=2#top"
(parse("http://[::1]:8080") else nowhere()).write() == "http://[::1]:8080"
(parse("file:///home/ada/my%20notes.txt") else nowhere()).write() == "file:///home/ada/my%20notes.txt"
(parse("mailto:ada@example.com") else nowhere()).write() == "mailto:ada@example.com"
Url(scheme: "https", user: "", host: "example.com", port: nothing, path: "notes", query: "", fragment: "").write() == "https://example.com/notes"
```

#### `port_asked`

```
function port_asked(self: Url) returns Integer?
```

The port that is asked: the one the address has, or the usual one of its scheme. Nothing for a scheme
that has no usual port here.

Examples:

```
((parse("https://example.com") else nowhere()).port_asked() else 0) == 443
((parse("http://example.com:8080") else nowhere()).port_asked() else 0) == 8080
((parse("mailto:ada@example.com") else nowhere()).port_asked() else 0) == 0
```

#### `join`

```
function join(self: Url, reference: Text) returns Url fails UrlError
```

The address that a reference leads to when it is found at this address, as a link on a page is: a
whole address, `//host/path`, `/path`, `other`, `../other`, `?query` or `#part`.

Examples:

```
((parse("https://example.com/notes/may?page=2") else nowhere()).join("june") else nowhere()).write() == "https://example.com/notes/june"
((parse("https://example.com/notes/may") else nowhere()).join("../about/./us?x=1#top") else nowhere()).write() == "https://example.com/about/us?x=1#top"
((parse("https://example.com/notes/may") else nowhere()).join("/login") else nowhere()).write() == "https://example.com/login"
((parse("https://example.com/notes/may") else nowhere()).join("//other.example/x") else nowhere()).write() == "https://other.example/x"
((parse("https://example.com/notes/may?page=2") else nowhere()).join("?page=3") else nowhere()).write() == "https://example.com/notes/may?page=3"
((parse("https://example.com/notes/may?page=2") else nowhere()).join("#top") else nowhere()).write() == "https://example.com/notes/may?page=2#top"
((parse("https://example.com/notes/may") else nowhere()).join("http://elsewhere.example/") else nowhere()).write() == "http://elsewhere.example/"
((parse("https://example.com") else nowhere()).join("a/../../b") else nowhere()).write() == "https://example.com/b"
```

#### `segments`

```
function segments(self: Url) returns List<Text> fails UrlError
```

The parts of the path between its `/`, decoded: `["notes", "my file.txt"]`.

Examples:

```
((parse("https://example.com/notes/my%20file.txt") else nowhere()).segments() else []) == ["notes", "my file.txt"]
((parse("https://example.com/") else nowhere()).segments() else ["failed"]) == []
```

#### `pairs`

```
function pairs(self: Url) returns List<Pair> fails UrlError
```

Every `name=value` of the query, in its order, decoded. A `+` is read as a space, as forms on web
pages write one. A name without `=` has an empty value.

Examples:

```
((parse("https://example.com/?q=green+tea&q=milk%26honey&flag") else nowhere()).pairs() else []) == [Pair(name: "q", value: "green tea"), Pair(name: "q", value: "milk&honey"), Pair(name: "flag", value: "")]
((parse("https://example.com/") else nowhere()).pairs() else [Pair(name: "failed", value: "")]) == []
```

#### `value`

```
function value(self: Url, name: Text) returns Text?
```

The first value the query has for this name, decoded, or nothing: also for a query that cannot be read.

Examples:

```
((parse("https://example.com/?q=green+tea&page=2") else nowhere()).value("q") else "none") == "green tea"
((parse("https://example.com/?q=green+tea&page=2") else nowhere()).value("sort") else "none") == "none"
```

#### `values`

```
function values(self: Url, name: Text) returns List<Text>
```

Every value the query has for this name, decoded, in their order.

Examples:

```
(parse("https://example.com/?tag=a&x=1&tag=b") else nowhere()).values("tag") == ["a", "b"]
```

### record `Pair`

```
record Pair
    name: Text
    value: Text
end
```

One `name=value` of a query, decoded.

## Functions

### `encode`

```
function encode(text: Text) returns Text
```

The text made safe as one part of an address: every byte but letters, digits and `-._~` is written as
`%` and two digits of base 16. So a `/`, `?`, `&` or space in it cannot be taken for a mark of the
address.

Examples:

```
encode("green tea & milk") == "green%20tea%20%26%20milk"
encode("a/b?c=d") == "a%2Fb%3Fc%3Dd"
encode("Zoë") == "Zo%C3%AB"
encode("safe-._~09") == "safe-._~09"
```

### `decode`

```
function decode(text: Text) returns Text fails UrlError
```

What an encoded part stands for: each `%` with two digits is read as the byte it names. Fails if a `%`
is not followed by two digits of base 16, or if the bytes are not text.

Examples:

```
(decode("green%20tea%20%26%20milk") else "failed") == "green tea & milk"
(decode("Zo%C3%AB") else "failed") == "Zoë"
(decode("a+b") else "failed") == "a+b"
(decode("100%") else "failed") == "failed"
(decode("%zz") else "failed") == "failed"
(decode("%ff") else "failed") == "failed"
```

### `parse`

```
function parse(text: Text) returns Url fails UrlError
```

Takes an address apart. It has to begin with a scheme, such as `https:`.

Examples:

```
(parse("https://example.com:8443/notes/may?page=2&sort=name#top") else nowhere()) == Url(scheme: "https", user: "", host: "example.com", port: 8443, path: "/notes/may", query: "page=2&sort=name", fragment: "top")
(parse("HTTP://Example.COM") else nowhere()) == Url(scheme: "http", user: "", host: "example.com", port: nothing, path: "", query: "", fragment: "")
(parse("http://ada@[::1]:8080/") else nowhere()) == Url(scheme: "http", user: "ada", host: "::1", port: 8080, path: "/", query: "", fragment: "")
(parse("file:///home/ada/my%20notes.txt") else nowhere()) == Url(scheme: "file", user: "", host: "", port: nothing, path: "/home/ada/my%20notes.txt", query: "", fragment: "")
(parse("mailto:ada@example.com") else nowhere()) == Url(scheme: "mailto", user: "", host: "", port: nothing, path: "ada@example.com", query: "", fragment: "")
(parse("example.com/notes") else nowhere()) == nowhere()
(parse("https://example.com/my notes") else nowhere()) == nowhere()
(parse("https://:8080/") else nowhere()) == nowhere()
(parse("https://example.com:99999/") else nowhere()) == nowhere()
```

### `from_path`

```
function from_path(path: Text) returns Text fails UrlError
```

The address of a file on this machine: `file:///home/ada/my%20notes.txt` for the path
`/home/ada/my notes.txt`. The path has to begin at the top folder, with a `/`.

Examples:

```
(from_path("/home/ada/my notes.txt") else "failed") == "file:///home/ada/my%20notes.txt"
(from_path("/tmp/a#b?c") else "failed") == "file:///tmp/a%23b%3Fc"
(from_path("notes.txt") else "failed") == "failed"
```

### `to_path`

```
function to_path(address: Text) returns Text fails UrlError
```

The path of the file that a `file:` address names. Fails for any other address, and for a file on
another machine.

Examples:

```
(to_path("file:///home/ada/my%20notes.txt") else "failed") == "/home/ada/my notes.txt"
(to_path("file://localhost/tmp/a%23b") else "failed") == "/tmp/a#b"
(to_path("https://example.com/notes.txt") else "failed") == "failed"
(to_path("file://elsewhere.example/notes.txt") else "failed") == "failed"
```

### `query`

```
function query(given: Map<Text, Text>) returns Text
```

A query made of names and values, each encoded: `q=green%20tea&page=2`, in the order of the map.

Examples:

```
query(["q": "green tea", "page": "2"]) == "q=green%20tea&page=2"
query(["a&b": "c=d"]) == "a%26b=c%3Dd"
query([:]) == ""
```
