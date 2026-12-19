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
`primer.tls`), SCRAM-SHA-256 (RFC 5802 / RFC 7677) and cleartext/trust authentication, the
parameterized Extended Query Protocol (`$1, $2, ...`), Simple Query Protocol (DDL / migrations),
transactions (`begin`, `commit`, `rollback`), and asynchronous `LISTEN` / `NOTIFY` notifications.

Its functions use `clock`, `network`, `random`.

Types: `PgError`, `Config`, `Notification`, `QueryResult`, `Session`

Functions: `parse_url`, `param_text`, `param_integer`, `param_float`, `param_boolean`, `param_null`, `start`, `start_tls`, `start_tls_trusting`

## Types

### record `PgError`

```
record PgError
    message: Text
    code: Text
    detail: Text
end
```

### record `Config`

```
record Config
    host: Text
    port: Integer
    user: Text
    password: Text
    database: Text
    sslmode: Text
end
```

### record `Notification`

```
record Notification
    pid: Integer
    channel: Text
    payload: Text
end
```

### record `QueryResult`

```
record QueryResult
    columns: List<Text>
    rows: List<List<Text?>>
    command_tag: Text
    affected_rows: Integer
end
```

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
    incoming: Bytes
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

Runs a simple SQL query ('Q' — supports multi-statement DDL scripts and migrations).

#### `begin`

```
function begin(change self: Session, connection: network.Connection) fails PgError
```

#### `commit`

```
function commit(change self: Session, connection: network.Connection) fails PgError
```

#### `rollback`

```
function rollback(change self: Session, connection: network.Connection) fails PgError
```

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
```

### `param_text`

```
function param_text(value: Text) returns Text?
```

### `param_integer`

```
function param_integer(value: Integer) returns Text?
```

### `param_float`

```
function param_float(value: Float) returns Text?
```

### `param_boolean`

```
function param_boolean(value: Boolean) returns Text?
```

### `param_null`

```
function param_null() returns Text?
```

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
