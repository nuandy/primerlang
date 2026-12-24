# Module `postgres`

PostgreSQL wire protocol v3 client, written entirely in Primer with zero C dependencies.

```
import primer.network
import primer.postgres

const conn = try network.connect("127.0.0.1", port: 5432)
var pg = try postgres.start(conn, user: "postgres", password: "secret", database: "app")
const res = try pg.query(conn, sql: "SELECT id, name FROM users WHERE active = $1", params: ["true"])
for row in res.rows
    const name = row[1] else "(null)"
end
pg.close(conn)
```

Supports plaintext TCP and TLS 1.3 (`start_tls` / `start_tls_trusting` via PostgreSQL SSLRequest +
`primer.tls`, or `start_with` and the `sslmode` of a URL), SCRAM-SHA-256 (RFC 5802 / RFC 7677, with
SASLprep) and cleartext/trust authentication, the parameterized Extended Query Protocol (`$1, $2, ...`),
Simple Query Protocol (DDL / migrations), transactions (`begin`, `commit`, `rollback`), and asynchronous
`LISTEN` / `NOTIFY` notifications.

The server has to prove that it knows the password: a server that starts SCRAM-SHA-256 and then says
that authentication succeeded without sending its signature is refused. A password is sent in
cleartext only over TLS: a server that asks for one over plain TCP is refused, so that whoever is in
the middle cannot ask for it. `COPY ... FROM STDIN` and `COPY ... TO STDOUT` are not supported: the
first is refused to the server, which ends the statement with an error, and the rows of the second are
read and dropped, and the call fails.

Its functions use `clock`, `network`, `random`.

Types: `PgError`, `Config`, `Notification`, `QueryResult`, `Session`

Functions: `parse_url`, `param_text`, `param_integer`, `param_float`, `param_decimal`, `param_boolean`, `param_null`, `start`, `start_tls`, `start_tls_trusting`, `start_with`

## Types

### record `PgError`

```
record PgError
    message: Text
    code: Text
    detail: Text
end
```

What the functions of this module fail with, and what the server says of a statement it refuses.

### secret record `Config`

```
secret record Config
    host: Text
    port: Integer
    user: Text
    password: Text
    database: Text
    sslmode: Text
end
```

What `parse_url` reads from a URL. It holds the password, so it is a secret record: it cannot be
printed or copied, and is wiped from memory when it is freed.

### record `Notification`

```
record Notification
    pid: Integer
    channel: Text
    payload: Text
end
```

What another session sent with NOTIFY, to a channel that this one listens on.

### record `QueryResult`

```
record QueryResult
    columns: List<Text>
    rows: List<List<Text?>>
    command_tag: Text
    affected_rows: Integer
end
```

What a statement gave: the names of the columns, the rows, with `nothing` for a NULL, and what the server says it did,
such as "INSERT 0 1".

#### `column_index`

```
function column_index(self: QueryResult, name: Text) returns Integer?
```

Returns the 0-based index of column `name` in `self.columns`, or `nothing`.

Examples:

```
QueryResult(columns: ["id", "email"], rows: [], command_tag: "", affected_rows: 0).column_index("email") == 1
```

#### `cell`

```
function cell(self: QueryResult, row: Integer, column: Text) returns Text?
```

Returns the value of column `name` in `row_index`, or `nothing` if NULL or missing.

### secret record `Session`

```
secret record Session
    use_tls: Boolean
    secure: tls.Session
    incoming: Bytes  // what has come from the server and is not read yet, from `consumed` on
    consumed: Integer
    tx_status: Text
    backend_pid: Integer
    backend_key: Integer
    server_params: Map<Text, Text>
    notifications: List<Notification>
    closed: Boolean
end
```

A live PostgreSQL protocol v3 session over a `network.Connection`.

#### `query`

```
function query(change self: Session, connection: network.Connection, sql: Text, params: List<Text?>) returns QueryResult fails PgError
```

Runs a parameterized SQL query using PostgreSQL's Extended Query Protocol ($1, $2, ...).

#### `execute`

```
function execute(change self: Session, connection: network.Connection, sql: Text, params: List<Text?>) returns Integer fails PgError
```

Executes a parameterized write statement and returns the affected row count.

#### `simple_query`

```
function simple_query(change self: Session, connection: network.Connection, sql: Text) returns QueryResult fails PgError
```

Runs a simple SQL query ('Q' — supports multi-statement DDL scripts and migrations), and gives the result
of its last statement, as libpq's PQexec does. `simple_query_all` gives the result of each.

#### `simple_query_all`

```
function simple_query_all(change self: Session, connection: network.Connection, sql: Text) returns List<QueryResult> fails PgError
```

Runs a simple SQL query, and gives the result of each of its statements, in order.

#### `begin`

```
function begin(change self: Session, connection: network.Connection) fails PgError
```

Begins a transaction: what follows is kept by `commit`, or undone by `rollback`.

#### `commit`

```
function commit(change self: Session, connection: network.Connection) fails PgError
```

Ends the transaction and keeps what it did.

#### `rollback`

```
function rollback(change self: Session, connection: network.Connection) fails PgError
```

Ends the transaction and undoes what it did.

#### `listen`

```
function listen(change self: Session, connection: network.Connection, channel: Text) fails PgError
```

Subscribes to a PostgreSQL LISTEN channel.

#### `take_notifications`

```
function take_notifications(change self: Session) returns List<Notification>
```

Drains any notifications already buffered on the session.

#### `wait_notification`

```
function wait_notification(change self: Session, connection: network.Connection) returns Notification fails PgError
```

Waits for the next asynchronous NotificationResponse ('A') from PostgreSQL.

#### `wait_notification_within`

```
function wait_notification_within(change self: Session, connection: network.Connection, seconds: Float) returns Notification? fails PgError
    uses clock
```

The same, waiting at most `seconds`: nothing if no notification came by then. The session can go on
after it. With TLS, a record that is not data (a session ticket or a key update) that comes on its own
is read in full, and the wait can last until something comes after it.

#### `close`

```
function close(change self: Session, connection: network.Connection)
```

Sends a clean PostgreSQL Terminate ('X') frame and closes any TLS session.

#### `transaction_status`

```
function transaction_status(self: Session) returns Text
```

Returns the latest PostgreSQL transaction status indicator: "I" (idle), "T" (in transaction), or "E" (failed transaction).

#### `backend_process_id`

```
function backend_process_id(self: Session) returns Integer
```

Returns the PostgreSQL backend process ID reported in BackendKeyData.

#### `server_parameter`

```
function server_parameter(self: Session, name: Text) returns Text?
```

Returns a server runtime parameter reported in ParameterStatus (such as "server_version"), or `nothing`.

## Functions

### `parse_url`

```
function parse_url(address: Text) returns Config fails PgError
```

Parses `postgres://user:pass@host:5432/database?sslmode=require` into a `Config`.

Examples:

```
(parse_url("postgres://alice:s3cr3t@db.example.com:5433/app?sslmode=require") else Config(host: "", port: 0, user: "", password: "", database: "", sslmode: "")).port == 5433
(parse_url("postgresql://localhost/mydb") else Config(host: "", port: 0, user: "", password: "", database: "", sslmode: "")).database == "mydb"
(parse_url("postgres://u@[::1]:6543/db") else Config(host: "", port: 0, user: "", password: "", database: "", sslmode: "")).host == "::1"
(parse_url("postgres://u@[::1]:6543/db") else Config(host: "", port: 0, user: "", password: "", database: "", sslmode: "")).port == 6543
(parse_url("postgres://u:p@ss@host/db") else Config(host: "", port: 0, user: "", password: "", database: "", sslmode: "")).host == "host"
(parse_url("postgres://u:p@:5433/db") else Config(host: "", port: 0, user: "", password: "", database: "", sslmode: "")).host == "127.0.0.1"
(parse_url("postgres://u:p@:5433/db") else Config(host: "", port: 0, user: "", password: "", database: "", sslmode: "")).port == 5433
(parse_url("postgres://host/db?sslmode=requir") else Config(host: "failed", port: 0, user: "", password: "", database: "", sslmode: "")).host == "failed"
```

### `param_text`

```
function param_text(value: Text) returns Text?
```

A text as a parameter of `query` or `execute`, where `$1` stands in the statement.

### `param_integer`

```
function param_integer(value: Integer) returns Text?
```

A whole number as a parameter.

### `param_float`

```
function param_float(value: Float) returns Text?
```

A Float as a parameter.

### `param_decimal`

```
function param_decimal(value: Decimal) returns Text?
```

A Decimal as a parameter, with every digit it has.

Examples:

```
param_decimal(12.50) == "12.50"
```

### `param_boolean`

```
function param_boolean(value: Boolean) returns Text?
```

`true` or `false` as a parameter.

### `param_null`

```
function param_null() returns Text?
```

NULL as a parameter.

### `start`

```
function start(connection: network.Connection, user: Text, password: Text, database: Text) returns Session fails PgError
    uses random
```

Starts a plaintext PostgreSQL v3 session over an open TCP `connection`.

### `start_tls`

```
function start_tls(connection: network.Connection, host: Text, user: Text, password: Text, database: Text) returns Session fails PgError
    uses clock, network, random
```

Negotiates PostgreSQL SSLRequest + TLS 1.3 (`primer.tls`) and authenticates over `connection`.

### `start_tls_trusting`

```
function start_tls_trusting(connection: network.Connection, host: Text, user: Text, password: Text, database: Text, certificates: Text) returns Session fails PgError
    uses clock, network, random
```

Same as `start_tls`, trusting custom PEM CA `certificates` when non-empty.

### `start_with`

```
function start_with(connection: network.Connection, config: Config) returns Session fails PgError
    uses clock, network, random
```

Starts a session over `connection` as a URL's `config` says: its user, password and database, and its
`sslmode`. `disable` and `allow` start without TLS; `prefer` asks for TLS and starts without it if the
server refuses; `require`, `verify-ca` and `verify-full` fail if the server refuses. With TLS the
server's certificate is always checked against `config.host`, as `verify-full` does, also for `prefer`
and `require`, which libpq would not check: a certificate that does not hold fails, and the session does
not go on without TLS.
