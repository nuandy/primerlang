# Module `https`

HTTP over TLS: asking a server at an `https://` address. Nobody on the way can read or change what is
sent, and the server has proved that it is the one the address names.

```
import primer.https

const page = try https.get("https://example.com/notes")     // an http.Response
console.print("{page.status} {page.body.to_text() else "?"}")
```

The requests and answers are those of `primer.http`, and the encryption is that of `primer.tls`,
written in Primer. Making a connection secure needs fresh random keys, and the time, to check the dates
of certificates: a function that asks says `uses clock, network, random`. That is why `https://` has a
module of its own: a program that only asks `http://` addresses says only `uses network`.

An `http://` address is refused here, so that nothing is sent in the open by mistake.

Its functions use `clock`, `network`, `random`.

Types: `Client`

Functions: `get`, `post`, `send`, `send_once`, `send_trusting`, `start`, `start_trusting`, `serve_session`, `write_streaming_request`

## Types

### record `Client`

```
record Client
    host: Text
    port: Integer
    session: tls.Session
    waiting: Bytes
    open: Boolean
end
```

A persistent HTTPS client reusing one TLS 1.3 session across multiple requests on a connection.

#### `is_open`

```
function is_open(self: Client) returns Boolean
```

True if the persistent HTTPS client is still open for further requests.

#### `close`

```
function close(change self: Client, connection: network.Connection)
```

Cleanly closes the TLS session on a persistent HTTPS client.

#### `exchange`

```
function exchange(change self: Client, connection: network.Connection, method: Text, target: Text, headers: Map<Text, Text>, body: Bytes) returns http.Response fails http.HttpError
```

Sends one HTTP/1.1 request over the persistent TLS 1.3 session and reads its response, keeping any
buffered bytes of a subsequent response intact.

#### `fetch`

```
function fetch(change self: Client, connection: network.Connection, target: Text) returns http.Response fails http.HttpError
```

Sends a GET request on a persistent HTTPS client.

#### `send_post`

```
function send_post(change self: Client, connection: network.Connection, target: Text, body: Bytes, content_type: Text) returns http.Response fails http.HttpError
```

Sends a POST request on a persistent HTTPS client.

## Functions

### `get`

```
function get(url: Text) returns http.Response fails http.HttpError
    uses clock, network, random
```

Asks for what is at an address, such as "https://example.com/notes?page=2".

### `post`

```
function post(url: Text, body: Bytes, content_type: Text) returns http.Response fails http.HttpError
    uses clock, network, random
```

Sends `body` to an address. `content_type` says what the body is, such as "application/json".

### `send`

```
function send(method: Text, to: Text, headers: Map<Text, Text>, body: Bytes) returns http.Response fails http.HttpError
    uses clock, network, random
```

Sends a request with any method and headers, and reads the answer. The server has to prove who it is
with a certificate that this machine trusts. An answer that sends the request on to another https://
address is followed, as `http.send` follows one; `send_once` gives back the first answer as it is.

### `send_once`

```
function send_once(method: Text, to: Text, headers: Map<Text, Text>, body: Bytes) returns http.Response fails http.HttpError
    uses clock, network, random
```

Sends a request and gives back the answer as it is, also one that sends the request on to another
address: what `send` does without following.

### `send_trusting`

```
function send_trusting(method: Text, to: Text, headers: Map<Text, Text>, body: Bytes, certificates: Text) returns http.Response fails http.HttpError
    uses clock, network, random
```

The same as `send`, but the server is believed if one of these certificates vouches for it, and not if
one that the machine trusts does. `certificates` is text in PEM. For a server of one's own. They are
trusted for every address that the request is sent on to.

### `start`

```
function start(connection: network.Connection, host: Text, port: Integer) returns Client fails http.HttpError
    uses clock, network, random
```

Starts a persistent HTTPS (TLS 1.3) client on `connection`, verifying the server against system roots.

### `start_trusting`

```
function start_trusting(connection: network.Connection, host: Text, port: Integer, certificates: Text) returns Client fails http.HttpError
    uses clock, network, random
```

Starts a persistent HTTPS (TLS 1.3) client on `connection`, trusting the given PEM `certificates`
(or system roots if `certificates` is empty).

### `serve_session`

```
function serve_session(change session: tls.Session, connection: network.Connection, limit: Integer, handle: function(http.Request) returns http.Response fails http.HttpError) fails http.HttpError
    uses what handle uses
```

Serves one or more HTTP/1.1 requests over a TLS 1.3 server `session` until the peer closes or
either side requests `connection: close`.

### `write_streaming_request`

```
function write_streaming_request(change session: tls.Session, connection: network.Connection, method: Text, address: http.Address, headers: Map<Text, Text>, produce: function(Integer) returns Bytes? fails Failure) fails http.HttpError
    uses what produce uses
```

Sends a `Transfer-Encoding: chunked` streaming HTTP/1.1 request over a TLS 1.3 `session`.
