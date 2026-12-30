# Module `tls`

TLS 1.3 (RFC 8446), with a strict modern TLS 1.2 (RFC 5246) client fallback, on top of `primer.network`:
a connection that nobody between the two sides can read or change, and on which the other side has proved
who it is. Written in Primer, with the cryptography of the standard library (SECURITY.md).

```
import primer.network
import primer.tls

const connection = try network.connect("example.com", port: 443)
var secure = try tls.start(connection, host: "example.com")      // a tls.Session
try secure.write("hello".to_bytes(), over: connection)
const answer = try secure.read(connection)                        // Bytes?, nothing at the end
secure.close(connection)
```

TLS 1.3 is always offered first and is the only version `accept` speaks. In TLS 1.3, the two sides agree
on their keys with X25519MLKEM768, which stays safe from a quantum computer, or with X25519, P-256, or
P-384, and encrypt with ChaCha20-Poly1305, AES-256-GCM or AES-128-GCM. When a server only speaks TLS 1.2,
the client falls back only to ECDHE (X25519, P-256, or P-384) with AEAD (ChaCha20-Poly1305, AES-256-GCM,
or AES-128-GCM), Extended Master Secret (RFC 7627), secure renegotiation indication (RFC 5746) with
post-handshake renegotiation disabled, and RFC 8446 downgrade-sentinel verification. The other side proves
who it is with a certificate that this machine trusts, or that the caller gives, signed with ECDSA or RSA
(`primer.x509`).

When the other side wants a key exchange of which it was sent no share (P-256 or P-384, say), it asks
for one with a HelloRetryRequest, and the handshake starts again with it. Either side does this.

A server that asks for a certificate of the client is answered with none, in both versions, and goes on
if it only asked.

Not built: resuming a session, early data, renegotiation, and certificates of the client.

Its functions use `clock`, `network`, `random`.

Types: `TlsError`, `Keys`, `Session`, `Agreed`, `Identity`

Functions: `encrypted_record`, `patience`, `start`, `start_within`, `start_trusting`, `start_trusting_within`, `accept`, `accept_within`

## Types

### record `TlsError`

```
record TlsError
    message: Text
end
```

What the functions of this module fail with: `message` says why.

### secret record `Keys`

```
secret record Keys
    key: Bytes
    iv: Bytes
    count: Integer
    secret: Bytes
end
```

The keys of one direction: what encrypts, the number of the next record, and the secret they come
from, which a KeyUpdate moves on.

### secret record `Session`

```
secret record Session
    suite: Integer
    group: Integer
    sending: Keys
    receiving: Keys
    received: Bytes  // bytes from the connection that are not a whole record yet
    pending: Bytes   // handshake messages that came after the handshake (tickets, key updates)
    ended: Boolean   // the other side said that it is done
    closed: Boolean  // this side closed the session
    is_server: Boolean
    tls12: Boolean   // true when the client fell back to strict modern TLS 1.2
end
```

One secure conversation, over one connection.

#### `write`

```
function write(change self: Session, data: Bytes, over: network.Connection) fails TlsError
```

Sends all of the bytes.

#### `read`

```
function read(change self: Session, over: network.Connection) returns Bytes? fails TlsError
```

Waits until the other side has sent something, and gives it. Gives nothing once the other side has
said that it is done. A connection that is closed without the other side saying so is a failure:
something may have been cut off.

#### `agreed`

```
function agreed(self: Session) returns Agreed
```

What the two sides agreed on.

#### `close`

```
function close(change self: Session, over: network.Connection)
```

Tells the other side that this side is done. The connection itself is closed when its owner goes
away, as always. A session that is closed can do nothing more.

### record `Agreed`

```
record Agreed
    version: Text       // "TLSv1.3" or "TLSv1.2"
    key_exchange: Text  // "X25519MLKEM768", "X25519", "P-256" or "P-384"
    cipher: Text        // the negotiated AEAD cipher suite name
end
```

What the two sides agreed on, for a program that wants to show it or insist on it.

### secret record `Identity`

```
secret record Identity
    chain: List<Bytes>
    curve: Text
    private: Bytes
end
```

What a server proves itself with: its chain of certificates in DER, its own first, and the curve and
number of its private key.

## Functions

### `encrypted_record`

```
function encrypted_record(suite: Integer, change keys: Keys, kind: Integer, data: Bytes) returns Bytes fails TlsError
```

An encrypted record of `kind` (22 for handshake, 23 for data, 21 for an alert).

### `patience`

```
function patience() returns Float
```

How long `start`, `start_trusting` and `accept` wait for the other side, in seconds. A handshake is two
messages each way, so one that is not done by then is not going to be, and a side that says nothing
would otherwise hold its task for as long as it liked. `start_within`, `start_trusting_within` and
`accept_within` take a limit of the caller's own.

### `start`

```
function start(connection: network.Connection, host: Text) returns Session fails TlsError
    uses clock, network, random
```

Makes a connection secure, as the side that connected. `host` is who the other side has to prove to
be: the name that was connected to. It fails if the other side cannot prove it with a certificate that
this machine trusts, or has not finished the handshake after `patience()` seconds.

### `start_within`

```
function start_within(connection: network.Connection, host: Text, seconds: Float) returns Session fails TlsError
    uses clock, network, random
```

The same, with a time limit of the caller's own: the handshake is given up on when it is not done
after `seconds`.

### `start_trusting`

```
function start_trusting(connection: network.Connection, host: Text, certificates: Text) returns Session fails TlsError
    uses clock, random
```

As `start`, but the other side is believed if one of these certificates vouches for it, and not if one
that the machine trusts does. `certificates` is text in PEM, as in a `.pem` or `.crt` file. For a server
of one's own, whose certificate no authority has signed.

### `start_trusting_within`

```
function start_trusting_within(connection: network.Connection, host: Text, certificates: Text, seconds: Float) returns Session fails TlsError
    uses clock, random
```

The same, with a time limit of the caller's own.

### `accept`

```
function accept(connection: network.Connection, certificate: Text, key: Text) returns Session fails TlsError
    uses clock, random
```

Makes a connection secure, as the side that was connected to. `certificate` is what this side proves
itself with: its own certificate first, then the ones that vouch for it. `key` is the private key that
belongs to it, an ECDSA key on P-256 or P-384. Both are text in PEM. A caller that has not finished the
handshake after `patience()` seconds is given up on.

### `accept_within`

```
function accept_within(connection: network.Connection, certificate: Text, key: Text, seconds: Float) returns Session fails TlsError
    uses clock, random
```

The same, with a time limit of the server's own: a caller that has not finished the handshake after
`seconds` is given up on.
