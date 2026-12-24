# Module `http`

HTTP on top of `primer.network`: asking a server for something, and answering as a server.

```
import primer.http

const page = try http.get("http://localhost:8080/notes")         // an http.Response
console.print("{page.status} {page.body.to_text() else "?"}")
```

A server accepts the connections itself, and reads and answers one request on each of them:

```
const request = (try http.read_request(connection, limit: 1000000)) else return
try http.write_response(connection, response: http.reply(200, text: "hello"))
```

Only `http://` addresses work here: what is sent can be read by anyone on the way. `primer.https` asks
an `https://` address in the same way, over TLS.

Its functions use `network`.

Types: `HttpError`, `Request`, `Response`, `Address`, `Asked`, `Client`, `RequestHead`, `Route`, `Router`, `Seen`, `ParsedResponse`, `ParsedRequest`

Functions: `get`, `post`, `send`, `send_once`, `onward`, `request_bytes`, `parse_after`, `read_request`, `write_response`, `response_bytes`, `write_response_keep_alive`, `request_bytes_keep_alive`, `serve_connection`, `connect`, `read_request_head`, `stream_request_body`, `write_streaming_request`, `reply`, `json_reply`, `html_reply`, `redirect`, `write_file_response`, `write_chunked_response`, `router`, `percent_encode`, `percent_decode`, `failed`, `answer_in`, `nothing_seen`, `answer_after`, `answer_consumed`, `parse_request_buffer`, `chunked_request_head`, `chunk_frame`

## Types

### record `HttpError`

```
record HttpError
    message: Text
end
```

What the functions of this module fail with: `message` says why.

### record `Request`

```
record Request
    method: Text              // "GET", "POST": as it was sent, which is in capital letters
    target: Text              // the path and what follows it: "/notes/3?full=yes"
    headers: Map<Text, Text>  // each name in lower case
    body: Bytes
end
```

What a client asks a server for.

#### `wants_keep_alive`

```
function wants_keep_alive(self: Request) returns Boolean
```

True if this HTTP/1.1 request allows keeping the connection open (i.e. did not ask for `connection: close`).

#### `cookies`

```
function cookies(self: Request) returns Map<Text, Text>
```

Parses the `cookie` header of a request into a map of cookie names to values.

#### `matches`

```
function matches(self: Request, method: Text, pattern: Text) returns Map<Text, Text>?
```

The parts of the path that `pattern` names, if this request asks for it with `method`, and `nothing` if not.
Patterns are those of a `Router`: `:id` stands for one part, `*rest` at the end for all that follow, and a
method of "*" for any. For a server that chooses with `if` what answers, where a function may use anything:
those that a `Router` holds may not, since its type does not say what they use.

Examples:

```
Request(method: "GET", target: "/notes/7?full=yes", headers: [:], body: []).matches("GET", pattern: "/notes/:id") == ["id": "7"]
Request(method: "GET", target: "/files/a/b.txt", headers: [:], body: []).matches("*", pattern: "/files/*path") == ["path": "a/b.txt"]
Request(method: "GET", target: "/", headers: [:], body: []).matches("GET", pattern: "/") == [:]
Request(method: "POST", target: "/notes/7", headers: [:], body: []).matches("GET", pattern: "/notes/:id") == nothing
Request(method: "GET", target: "/notes/7/more", headers: [:], body: []).matches("GET", pattern: "/notes/:id") == nothing
```

#### `path`

```
function path(self: Request) returns Text
```

The path that a request asks for, without what follows the `?`, and with %20 and the like worked out.

Examples:

```
Request(method: "GET", target: "/notes/my%20day?full=yes", headers: [:], body: []).path() == "/notes/my day"
Request(method: "GET", target: "/", headers: [:], body: []).path() == "/"
```

#### `query`

```
function query(self: Request) returns Map<Text, Text>
```

What follows the `?` in the target of a request, as names and values: "/find?word=tea&page=2".

Examples:

```
Request(method: "GET", target: "/find?word=green+tea&page=2", headers: [:], body: []).query() == ["word": "green tea", "page": "2"]
Request(method: "GET", target: "/find?a%26b=1&flag", headers: [:], body: []).query() == ["a&b": "1", "flag": ""]
Request(method: "GET", target: "/find", headers: [:], body: []).query().is_empty()
```

### record `Response`

```
record Response
    status: Integer           // 200, 404
    headers: Map<Text, Text>  // each name in lower case
    body: Bytes
end
```

What a server answers.

#### `with_header`

```
function with_header(self: Response, name: Text, value: Text) returns Response
```

Returns a copy of this response with an added or replaced header.

#### `with_cookie`

```
function with_cookie(self: Response, name: Text, value: Text, under: Text, http_only: Boolean, secure: Boolean, same_site: Text) returns Response
```

Returns a copy of this response with a `set-cookie` header formatted according to RFC 6265.

### record `Address`

```
record Address
    host: Text
    port: Integer
    target: Text
end
```

Where a web address leads: the host and port to connect to, and what to ask it for.

### record `Asked`

```
record Asked
    method: Text
    to: Text
    headers: Map<Text, Text>
    body: Bytes
end
```

A request, as `send` is asked to send it.

### record `Client`

```
record Client
    host: Text
    port: Integer
    connection: network.Connection
    waiting: Bytes
    open: Boolean
end
```

A persistent HTTP/1.1 client connection that reuses a single TCP socket across multiple requests.

#### `is_open`

```
function is_open(self: Client) returns Boolean
```

True if the persistent client connection can still send requests.

#### `exchange`

```
function exchange(change self: Client, method: Text, target: Text, headers: Map<Text, Text>, body: Bytes) returns Response fails HttpError
```

Sends one request on a persistent HTTP/1.1 client connection and reads its response, preserving
any leftover bytes for subsequent requests.

#### `fetch`

```
function fetch(change self: Client, target: Text) returns Response fails HttpError
```

Sends a GET request on a persistent client connection.

#### `send_post`

```
function send_post(change self: Client, target: Text, body: Bytes, content_type: Text) returns Response fails HttpError
```

Sends a POST request on a persistent client connection.

### record `RequestHead`

```
record RequestHead
    method: Text
    target: Text
    headers: Map<Text, Text>
    content_length: Integer
    waiting: Bytes
end
```

The parsed request line and headers before reading the body, plus any body bytes already buffered.
`content_length` is `>= 0` for a fixed-length body, `-1` for `Transfer-Encoding: chunked`, or `-2`
when no body is present.

### record `Route`

```
record Route
    method: Text
    pattern: Text
    handler: function(Request, Map<Text, Text>) returns Response fails HttpError
end
```

One line of a `Router`: the function that answers `method` for the paths that fit `pattern`.

### record `Router`

```
record Router
    routes: List<Route>
    not_found: function(Request) returns Response
end
```

Finds the function that answers a request by its method and path. `router()` makes one, `handle_get` and the
like add to it, and `dispatch` answers a request.

#### `add`

```
function add(change self: Router, method: Text, pattern: Text, handler: function(Request, Map<Text, Text>) returns Response fails HttpError)
```

Registers a handler for a given HTTP method and path pattern (supporting `:param` and `*wildcard`).

#### `handle_get`

```
function handle_get(change self: Router, pattern: Text, handler: function(Request, Map<Text, Text>) returns Response fails HttpError)
```

Has `handler` answer the GET requests whose path fits `pattern`, as `add` with "GET" does.

#### `handle_post`

```
function handle_post(change self: Router, pattern: Text, handler: function(Request, Map<Text, Text>) returns Response fails HttpError)
```

The same for POST.

#### `handle_put`

```
function handle_put(change self: Router, pattern: Text, handler: function(Request, Map<Text, Text>) returns Response fails HttpError)
```

The same for PUT.

#### `handle_delete`

```
function handle_delete(change self: Router, pattern: Text, handler: function(Request, Map<Text, Text>) returns Response fails HttpError)
```

The same for DELETE.

#### `dispatch`

```
function dispatch(self: Router, request: Request) returns Response fails HttpError
```

Dispatches a request to the first matching route, returning 405 if the path matches another method
or calling `self.not_found` if no route matches.

### record `Seen`

```
record Seen
    at: Integer            // where the next line between pieces begins: 0 before the first look
    places: List<Integer>  // where each piece begins, and then how long it is
    total: Integer         // how many bytes the pieces are together
    last: Boolean          // the piece of length 0 has come: lines may follow, up to an empty one
    after: Integer         // how many bytes those lines are
end
```

How far a look for an answer has come in a body that is sent in pieces, so that the next look, when
more bytes have come, goes on from there and does not read the pieces again.

### record `ParsedResponse`

```
record ParsedResponse
    response: Response
    consumed: Integer
end
```

A parsed response along with how many bytes of the input buffer it consumed (for keep-alive reuse).

### record `ParsedRequest`

```
record ParsedRequest
    request: Request
    version: Text
    consumed: Integer
end
```

A parsed request along with how many bytes of the input buffer it consumed (for keep-alive reuse).

## Functions

### `get`

```
function get(address: Text) returns Response fails HttpError
    uses network
```

Asks for what is at an address, such as "http://localhost:8080/notes?page=2".

### `post`

```
function post(address: Text, body: Bytes, content_type: Text) returns Response fails HttpError
    uses network
```

Sends `body` to an address. `content_type` says what the body is, such as "application/json".

### `send`

```
function send(method: Text, to: Text, headers: Map<Text, Text>, body: Bytes) returns Response fails HttpError
    uses network
```

Sends a request with any method and headers, and reads the answer. An answer that sends the request on
to another address (301, 302, 303, 307 or 308, with a `location`) is followed, up to ten times in a row,
and the last answer is given back; see `onward` for how. `send_once` gives back the first answer as it is.

### `send_once`

```
function send_once(method: Text, to: Text, headers: Map<Text, Text>, body: Bytes) returns Response fails HttpError
    uses network
```

Sends a request and gives back the answer as it is, also one that sends the request on to another
address: what `send` does without following.

### `onward`

```
function onward(answer: Response, after: Asked, scheme: Text) returns Asked? fails HttpError
```

The request that an answer sends on to another address, or `nothing` if it does not. As browsers, curl
and Go do it:

- 303, and 301 or 302 after a POST, ask the new address with GET and no body (a HEAD stays a HEAD).
- 307 and 308, and 301 or 302 after another method, ask it again in the same way, body and all.
- A `location` that is not a whole address is read from the address that was asked (`/hello`).
- When it leads to another host or port, `authorization`, `cookie` and `proxy-authorization` are not
  sent on: they were meant for the first one.
- `scheme` is the one this module can ask, "http" or "https". An answer that leads to the other one
  fails, and says so: `primer.http` cannot make a connection secure, and `primer.https` does not send
  in the open what was asked over TLS.

The examples use small helpers of their own, just after this function, which are not part of the module.

Examples:

```
where_to(moved(302, to: "/b"), after: request_to("GET", to: "http://a.example/x")).to == "http://a.example/b"
where_to(moved(303, to: "/b"), after: request_to("POST", to: "http://a.example/x")).method == "GET"
where_to(moved(303, to: "/b"), after: request_to("POST", to: "http://a.example/x")).body.is_empty()
where_to(moved(303, to: "/b"), after: request_to("HEAD", to: "http://a.example/x")).method == "HEAD"
where_to(moved(307, to: "/b"), after: request_to("POST", to: "http://a.example/x")).body.length() == 4
where_to(moved(301, to: "/b"), after: request_to("PUT", to: "http://a.example/x")).method == "PUT"
where_to(moved(302, to: "http://b.example/"), after: request_to("GET", to: "http://a.example/x")).headers.has("authorization") == false
where_to(moved(302, to: "/b"), after: request_to("GET", to: "http://a.example/x")).headers.has("authorization")
where_to(moved(304, to: "/b"), after: request_to("GET", to: "http://a.example/x")) == nobody()
where_to(reply(302, text: ""), after: request_to("GET", to: "http://a.example/x")) == nobody()
where_to(moved(302, to: "https://a.example/"), after: request_to("GET", to: "http://a.example/x")) == nobody()
```

### `request_bytes`

```
function request_bytes(method: Text, address: Address, headers: Map<Text, Text>, body: Bytes, usual_port: Integer) returns Bytes fails HttpError
```

A request as it is sent: its first line, its headers and its body. `usual_port` is the port that the
header `host` leaves out: 80, or 443 over TLS.

### `parse_after`

```
function parse_after(address: Text, scheme: Text, usual_port: Integer) returns Address fails HttpError
```

Takes apart a web address that begins with `scheme`, whatever its capital letters. `usual_port` is the
port of an address that names none.

Examples:

```
(parse_after("https://example.com/a", scheme: "https://", usual_port: 443) else nowhere()) == Address(host: "example.com", port: 443, target: "/a")
(parse_after("HTTPS://example.com:8443", scheme: "https://", usual_port: 443) else nowhere()) == Address(host: "example.com", port: 8443, target: "/")
(parse_after("http://example.com/", scheme: "https://", usual_port: 443) else nowhere()) == nowhere()
```

### `read_request`

```
function read_request(connection: network.Connection, limit: Integer) returns Request? fails HttpError
```

Reads one request from a connection that a listener accepted. Gives `nothing` if the other side closed
the connection without asking for anything. A body of more than `limit` bytes is a failure.

### `write_response`

```
function write_response(connection: network.Connection, response: Response) fails HttpError
```

Sends an answer. It says how long the body is, and that the connection will be closed after it.

### `response_bytes`

```
function response_bytes(response: Response, keep_alive: Boolean) returns Bytes fails HttpError
```

Formats a Response as HTTP/1.1 bytes with `content-length` and `connection: keep-alive` or `close`.

### `write_response_keep_alive`

```
function write_response_keep_alive(connection: network.Connection, response: Response, keep_alive: Boolean) fails HttpError
```

Sends a response, optionally keeping the HTTP/1.1 connection open for subsequent requests.

### `request_bytes_keep_alive`

```
function request_bytes_keep_alive(method: Text, address: Address, headers: Map<Text, Text>, body: Bytes, usual_port: Integer) returns Bytes fails HttpError
```

Formats an HTTP/1.1 request with `connection: keep-alive` for persistent client connections.

### `serve_connection`

```
function serve_connection(connection: network.Connection, limit: Integer, handle: function(Request) returns Response fails HttpError) fails HttpError
    uses what handle uses
```

Serves one or more HTTP/1.1 requests on a single persistent connection until the client closes it
or either side requests `connection: close`.

### `connect`

```
function connect(host: Text, port: Integer) returns Client fails HttpError
    uses network
```

Opens a persistent HTTP/1.1 client connection to `host:port`.

### `read_request_head`

```
function read_request_head(connection: network.Connection, limit: Integer) returns RequestHead? fails HttpError
```

Reads only the request line and headers from `connection` without buffering the body.
Gives `nothing` if the client closed the connection before sending a request.

### `stream_request_body`

```
function stream_request_body(connection: network.Connection, change head: RequestHead, limit: Integer, on_chunk: function(Bytes) fails Failure) fails HttpError
    uses what on_chunk uses
```

Streams the body described by `head` in chunks (up to 64 KiB each) directly to `on_chunk`,
supporting both `Content-Length` and `Transfer-Encoding: chunked` in constant memory.
If `limit > 0`, fails if the streamed body exceeds `limit` bytes.

### `write_streaming_request`

```
function write_streaming_request(connection: network.Connection, method: Text, address: Address, headers: Map<Text, Text>, produce: function(Integer) returns Bytes? fails Failure) fails HttpError
    uses what produce uses
```

Sends an HTTP/1.1 request with `Transfer-Encoding: chunked`, streaming chunks from `produce(index)`
until it returns `nothing` or empty `Bytes`.

### `reply`

```
function reply(status: Integer, text: Text) returns Response
```

An answer that is plain text.

### `json_reply`

```
function json_reply(status: Integer, body: Text) returns Response
```

An answer that is JSON.

### `html_reply`

```
function html_reply(status: Integer, body: Text) returns Response
```

An answer that is HTML.

### `redirect`

```
function redirect(to: Text, status: Integer) returns Response
```

A redirect answer (301, 302, 303, 307 or 308) with a `location` header.

### `write_file_response`

```
function write_file_response(connection: network.Connection, status: Integer, content_type: Text, file: files.File) fails HttpError
```

Streams an open `files.File` as an HTTP/1.1 response in 64 KiB chunks without loading it all into memory.

### `write_chunked_response`

```
function write_chunked_response(connection: network.Connection, status: Integer, headers: Map<Text, Text>, produce: function(Integer) returns Bytes? fails Failure) fails HttpError
```

Streams an HTTP/1.1 response using `Transfer-Encoding: chunked` from a chunk-producing closure.

### `router`

```
function router() returns Router
```

Creates an empty HTTP router with a default 404 handler.

### `percent_encode`

```
function percent_encode(text: Text) returns Text
```

A text as it is written inside a web address: every character that means something there, and every
character outside English, becomes % and two digits for each of its bytes.

Examples:

```
percent_encode("green tea & milk") == "green%20tea%20%26%20milk"
percent_encode("A-b_c.d~9") == "A-b_c.d~9"
percent_encode("é") == "%C3%A9"
```

### `percent_decode`

```
function percent_decode(text: Text) returns Text
```

The text that a part of a web address stands for. A % that is not followed by two digits in base 16 is
kept as it is, and so is the whole text if what it stands for is not text.

Examples:

```
percent_decode("green%20tea%20%26%20milk") == "green tea & milk"
percent_decode("%C3%A9%c3%a9") == "éé"
percent_decode("100%") == "100%"
percent_decode("%zz%4") == "%zz%4"
percent_decode("%FF") == "%FF"
```

### `failed`

```
function failed() returns Response?
```

What `answer_in` is compared with in its examples when it fails.

### `answer_in`

```
function answer_in(data: Bytes, head_only: Boolean, ended: Boolean) returns Response? fails HttpError
```

Looks for a whole answer in what has come so far. Gives the answer when all of it is there, and
nothing when more has to come. `ended` says that no more will come: the other side is done. This is for
a caller that gets the bytes some other way than from a connection, as `primer.https` does. It reads
an answer by the same rules as `get` and `send`, and looks at each byte of the body once.

Examples:

```
(answer_in("HTTP/1.1 200 OK\r\ncontent-length: 2\r\n\r\nhi".to_bytes(), head_only: false, ended: false) else failed()) == Response(status: 200, headers: ["content-length": "2"], body: "hi".to_bytes())
(answer_in("HTTP/1.1 200 OK\r\ncontent-length: 2\r\n\r\nh".to_bytes(), head_only: false, ended: false) else failed()) == nothing
(answer_in("HTTP/1.1 200 OK\r\ncontent-length: 2\r\n\r\nh".to_bytes(), head_only: false, ended: true) else failed()) == failed()
(answer_in("HTTP/1.1 200 OK\r\n\r\nall of it".to_bytes(), head_only: false, ended: false) else failed()) == nothing
(answer_in("HTTP/1.1 200 OK\r\n\r\nall of it".to_bytes(), head_only: false, ended: true) else failed()) == Response(status: 200, headers: [:], body: "all of it".to_bytes())
(answer_in("HTTP/1.1 100 Continue\r\n\r\nHTTP/1.1 204 No Content\r\n\r\n".to_bytes(), head_only: false, ended: false) else failed()) == Response(status: 204, headers: [:], body: [])
(answer_in("HTTP/1.1 200 OK\r\ntransfer-encoding: chunked\r\n\r\n3\r\nabc\r\n2;x=y\r\nde\r\n0\r\nlast: line\r\n\r\n".to_bytes(), head_only: false, ended: false) else failed()) == Response(status: 200, headers: ["transfer-encoding": "chunked"], body: "abcde".to_bytes())
(answer_in("HTTP/1.1 200 OK\r\ntransfer-encoding: chunked\r\n\r\n3\r\nabc\r\n0\r\n".to_bytes(), head_only: false, ended: false) else failed()) == nothing
(answer_in("HTTP/1.1 200 OK\r\ntransfer-encoding: chunked\r\n\r\n3\r\nabcd\r\n0\r\n\r\n".to_bytes(), head_only: false, ended: false) else failed()) == failed()
(answer_in("HTTP/1.1 200 OK\r\ncontent-length: 5\r\n\r\n".to_bytes(), head_only: true, ended: false) else failed()) == Response(status: 200, headers: ["content-length": "5"], body: [])
(answer_in("not an answer\r\n\r\n".to_bytes(), head_only: false, ended: false) else failed()) == failed()
(answer_in([], head_only: false, ended: true) else failed()) == failed()
```

### `nothing_seen`

```
function nothing_seen() returns Seen
```

What a caller of `answer_after` begins with.

### `answer_after`

```
function answer_after(data: Bytes, head_only: Boolean, ended: Boolean, change seen: Seen) returns Response? fails HttpError
```

As `answer_in`, for a caller that asks again each time more bytes have come: `data` is what it was
the last time with more at its end, and `seen` is the same variable each time. Then each byte of a body
in pieces is looked at once, however many times it is asked.

### `answer_consumed`

```
function answer_consumed(data: Bytes, head_only: Boolean, ended: Boolean, change seen: Seen) returns ParsedResponse? fails HttpError
```

Parses one response from the front of `data` (preserving any bytes of a following response after
`consumed`). Gives `nothing` if the full response has not arrived yet.

### `parse_request_buffer`

```
function parse_request_buffer(data: Bytes, limit: Integer, ended: Boolean) returns ParsedRequest? fails HttpError
```

Parses one HTTP/1.x request from the front of `data` without losing any pipelined bytes that follow.
Gives `nothing` if the full request has not arrived yet.

### `chunked_request_head`

```
function chunked_request_head(method: Text, address: Address, headers: Map<Text, Text>, usual_port: Integer) returns Bytes fails HttpError
```

Formats the request line and headers for a `Transfer-Encoding: chunked` streaming request.

### `chunk_frame`

```
function chunk_frame(chunk: Bytes) returns Bytes
```

Wraps one non-empty chunk in HTTP/1.1 chunked transfer framing (`<hex>\r\n<chunk>\r\n`).
