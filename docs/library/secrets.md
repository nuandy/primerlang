# Module `secrets`

Secrets from outside the program: a key, a token or a password, read straight into a secret record.

```
import primer.secrets

var key = secrets.from_variable("API_KEY")                     // a secrets.Secret?, from the environment
var key = try secrets.from_file("/run/secrets/signing-key")    // the bytes of a file, as they are
var word = try secrets.from_first_line("password.txt")         // its first line, without the line end
var key = try secrets.from_env_file(".env", name: "API_KEY")   // from a file of NAME=value lines
```

What comes back is a `Secret`, a `secret record`: it cannot be printed, compared with `==` or copied,
and its memory is wiped when the program is done with it. The text or the bytes that were read on the
way are wiped too, and no part of the program gets to see them as an ordinary value. A message of a
`SecretError` names the variable, the file and the line, and never what was in them.

To use a secret, read its bytes (`key.bytes`), or ask for it as text with `key.reveal()`. What
`reveal` gives is ordinary text, so that is the place to look at when a secret has got out.

A secret that holds nothing is not a secret. A variable that is set to nothing counts as not set, a
name with nothing after its `=` as not there, and a file with nothing in it fails.

Its functions use `environment`, `files`.

Types: `SecretError`, `Secret`

Functions: `from_variable`, `from_file`, `from_first_line`, `from_env_file`

## Types

### record `SecretError`

```
record SecretError
    message: Text
end
```

What the functions of this module fail with: `message` says why.

### secret record `Secret`

```
secret record Secret
    bytes: Bytes
end
```

A secret that came from outside the program.

#### `reveal`

```
function reveal(self: Secret) returns Text fails SecretError
```

The secret as text. What comes back is ordinary text, which can be printed and copied: this is where
a secret leaves the care of the language, to go into a header or a command. It fails for a secret
that is not text.

## Functions

### `from_variable`

```
function from_variable(name: Text) returns Secret?
    uses environment
```

The value of an environment variable, or `nothing` if it is not set or is set to nothing.

### `from_file`

```
function from_file(path: Text) returns Secret fails SecretError
    uses files
```

The bytes of a file, as they are: for a key that is kept as bytes. Text that an editor wrote has a
line end after it, and `from_first_line` leaves that out.

### `from_first_line`

```
function from_first_line(path: Text) returns Secret fails SecretError
    uses files
```

The first line of a file, without its line end: for a token or a password that is kept as text.

### `from_env_file`

```
function from_env_file(path: Text, name: Text) returns Secret? fails SecretError
    uses files
```

The value of one name in a file of `NAME=value` lines, as a `.env` file is, or `nothing` if the name
is not in it or has nothing after its `=`.

A line is a name, `=` and a value. Spaces around the name and around the value are left out, and so
is `export` before the name. A value that is between two `"` or two `'` is what is between them.
Nothing else in a value means anything: a `#`, a `$` and a `\` are themselves. A line that is empty,
or that begins with `#`, is passed over. When a name is there more than once, the last one counts, as
it would for a shell that read the file. Any other line fails, and the message says which line.
