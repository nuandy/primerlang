# Module `semver`

Semantic Versioning 2.0.0: parsing, ordering (`Comparable`), and version requirement matching.

```
import primer.semver

const v = try semver.parse("1.4.2-beta.1+build.9")
try v.satisfies(">=1.0.0, <2.0.0")
(try semver.parse("1.5.0")) > (try semver.parse("1.4.9"))
```

Nothing here touches the outside world.

Its functions use no effects.

Types: `SemverError`, `Version`

Functions: `parse`

## Types

### record `SemverError`

```
record SemverError
    message: Text
end
```

What `parse` fails with when a text is not a version.

### record `Version`

```
record Version implements Comparable
    major: Integer
    minor: Integer
    patch: Integer
    prerelease: List<Text>
    build: Text
end
```

A version, such as 1.4.0-rc.1+build.5. `<` and `sort` put them in the order that the standard gives.

#### `to_text`

```
function to_text(self: Version) returns Text
```

Formats the version as canonical SemVer text (`MAJOR.MINOR.PATCH[-pre][+build]`).

#### `is_prerelease`

```
function is_prerelease(self: Version) returns Boolean
```

True if this version carries prerelease identifiers.

#### `next_major`

```
function next_major(self: Version) returns Version
```

The version after this one that may break what used it: 2.0.0 after 1.4.2.

#### `next_minor`

```
function next_minor(self: Version) returns Version
```

The version after this one that adds something: 1.5.0 after 1.4.2.

#### `next_patch`

```
function next_patch(self: Version) returns Version
```

The version after this one that only mends something: 1.4.3 after 1.4.2.

#### `compare`

```
function compare(self: Version, other: Version) returns Integer
```

SemVer 2.0.0 precedence comparison (build metadata is ignored).

#### `satisfies`

```
function satisfies(self: Version, requirement: Text) returns Boolean fails SemverError
```

True if `self` satisfies a comma-separated list of version constraints such as
`"^1.2.0"`, `"~1.4.2"`, `">=1.0.0, <2.0.0"`, or `"1.2.*"`.

Examples:

```
(parse("1.4.0") else Version(major: 0, minor: 0, patch: 0, prerelease: [], build: "")).satisfies("^1.2.3") else false
not ((parse("2.0.0") else Version(major: 0, minor: 0, patch: 0, prerelease: [], build: "")).satisfies("^1.2.3") else true)
(parse("1.2.9") else Version(major: 0, minor: 0, patch: 0, prerelease: [], build: "")).satisfies("~1.2.3") else false
not ((parse("1.3.0") else Version(major: 0, minor: 0, patch: 0, prerelease: [], build: "")).satisfies("~1.2.3") else true)
(parse("1.5.0") else Version(major: 0, minor: 0, patch: 0, prerelease: [], build: "")).satisfies(">=1.2.0, <2.0.0") else false
(parse("1.2.7") else Version(major: 0, minor: 0, patch: 0, prerelease: [], build: "")).satisfies("1.2.*") else false
```

## Functions

### `parse`

```
function parse(text: Text) returns Version fails SemverError
```

Parses a SemVer 2.0.0 version string such as `"1.2.3"`, `"2.0.0-alpha.1"`, or `"1.0.0+2026"`.

Examples:

```
(parse("1.2.3") else Version(major: 0, minor: 0, patch: 0, prerelease: [], build: "")).to_text() == "1.2.3"
(parse("1.2.3-rc.1+exp.sha") else Version(major: 0, minor: 0, patch: 0, prerelease: [], build: "")).to_text() == "1.2.3-rc.1+exp.sha"
```
