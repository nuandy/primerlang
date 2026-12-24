# Module `time`

Dates and times of day: a moment as a calendar and a clock show it, and as text.

```
import primer.clock
import primer.time

const now = time.from_seconds(clock.now())
console.print(now.to_text())                 // 2026-12-03T21:30:00Z
```

Nothing here touches the outside world. The time itself comes from `clock.now()`.

Its functions use no effects.

Types: `Moment`, `TimeError`

Functions: `is_leap_year`, `days_in_month`, `from_seconds`, `parse`, `duration_text`

## Types

### record `Moment`

```
record Moment
    year: Integer
    month: Integer   // 1 for January, to 12
    day: Integer     // 1 to 31
    hour: Integer    // 0 to 23
    minute: Integer  // 0 to 59
    second: Integer  // 0 to 59
    offset: Integer  // how many minutes this clock is ahead of UTC: 0 for UTC, 120 for +02:00, -300 for -05:00
end
```

A moment as a calendar and a clock show it, somewhere in the world.

#### `whole_seconds`

```
function whole_seconds(self: Moment) returns Integer
```

How many whole seconds after the start of 1970 a moment is. A moment that no calendar has is
counted on from the last one that it has: 31 November is 1 December, and hour 24 is the next day.

Examples:

```
Moment(year: 2026, month: 12, day: 3, hour: 21, minute: 30, second: 0, offset: 0).whole_seconds() == 1796333400
Moment(year: 2026, month: 12, day: 3, hour: 23, minute: 30, second: 0, offset: 120).whole_seconds() == 1796333400
Moment(year: 1969, month: 12, day: 31, hour: 23, minute: 59, second: 59, offset: 0).whole_seconds() == -1
```

#### `to_seconds`

```
function to_seconds(self: Moment) returns Float
```

The same as a Float, to compare with `clock.now()`.

Examples:

```
Moment(year: 1970, month: 1, day: 2, hour: 0, minute: 0, second: 0, offset: 0).to_seconds() == 86400.0
```

#### `is_real`

```
function is_real(self: Moment) returns Boolean
```

True if a calendar and a clock can show this moment.

Examples:

```
Moment(year: 2024, month: 2, day: 29, hour: 0, minute: 0, second: 0, offset: 0).is_real()
not Moment(year: 2023, month: 2, day: 29, hour: 0, minute: 0, second: 0, offset: 0).is_real()
not Moment(year: 2023, month: 1, day: 1, hour: 24, minute: 0, second: 0, offset: 0).is_real()
```

#### `plus_seconds`

```
function plus_seconds(self: Moment, seconds: Integer) returns Moment
```

The same moment a number of seconds later, or earlier for a number below zero, on the same clock.

Examples:

```
Moment(year: 2023, month: 12, day: 31, hour: 23, minute: 59, second: 30, offset: 0).plus_seconds(45).to_text() == "2024-01-01T00:00:15Z"
Moment(year: 2024, month: 3, day: 1, hour: 0, minute: 0, second: 0, offset: 60).plus_seconds(-86400).to_text() == "2024-02-29T00:00:00+01:00"
```

#### `at_offset`

```
function at_offset(self: Moment, minutes: Integer) returns Moment
```

The same moment on a clock that is `minutes` ahead of UTC.

Examples:

```
Moment(year: 2026, month: 12, day: 3, hour: 21, minute: 30, second: 0, offset: 0).at_offset(120).to_text() == "2026-12-03T23:30:00+02:00"
Moment(year: 2026, month: 1, day: 1, hour: 2, minute: 0, second: 0, offset: 0).at_offset(-300).to_text() == "2025-12-31T21:00:00-05:00"
```

#### `seconds_since`

```
function seconds_since(self: Moment, earlier: Moment) returns Integer
```

How many seconds after `earlier` this moment is. Below zero if it is before it.

Examples:

```
Moment(year: 2024, month: 3, day: 1, hour: 0, minute: 0, second: 0, offset: 0).seconds_since(Moment(year: 2024, month: 2, day: 28, hour: 0, minute: 0, second: 0, offset: 0)) == 172800
```

#### `weekday`

```
function weekday(self: Moment) returns Integer
```

The day of the week: 1 for Monday, to 7 for Sunday.

Examples:

```
Moment(year: 1970, month: 1, day: 1, hour: 0, minute: 0, second: 0, offset: 0).weekday() == 4
Moment(year: 2026, month: 12, day: 3, hour: 0, minute: 0, second: 0, offset: 0).weekday() == 4
Moment(year: 2024, month: 2, day: 29, hour: 0, minute: 0, second: 0, offset: 0).weekday() == 4
Moment(year: 2026, month: 12, day: 6, hour: 0, minute: 0, second: 0, offset: 0).weekday() == 7
Moment(year: 1969, month: 12, day: 29, hour: 0, minute: 0, second: 0, offset: 0).weekday() == 1
```

#### `weekday_name`

```
function weekday_name(self: Moment) returns Text
```

The day of the week in English, such as "Thursday".

Examples:

```
Moment(year: 2026, month: 12, day: 3, hour: 0, minute: 0, second: 0, offset: 0).weekday_name() == "Thursday"
```

#### `month_name`

```
function month_name(self: Moment) returns Text
```

The name of the month, or "" for a month that is not 1 to 12.

Examples:

```
Moment(year: 2026, month: 12, day: 3, hour: 0, minute: 0, second: 0, offset: 0).month_name() == "December"
```

#### `to_text`

```
function to_text(self: Moment) returns Text
```

The moment as RFC 3339 and ISO 8601 write it: 2026-12-03T21:30:00Z, or with +02:00 at the end
for a clock that is ahead of UTC.

Examples:

```
Moment(year: 2026, month: 12, day: 3, hour: 21, minute: 30, second: 5, offset: 0).to_text() == "2026-12-03T21:30:05Z"
Moment(year: 987, month: 1, day: 2, hour: 3, minute: 4, second: 5, offset: -330).to_text() == "0987-01-02T03:04:05-05:30"
```

#### `date_text`

```
function date_text(self: Moment) returns Text
```

Only the date: 2026-12-03.

Examples:

```
Moment(year: 2026, month: 12, day: 3, hour: 21, minute: 30, second: 5, offset: 0).date_text() == "2026-12-03"
```

#### `to_http_text`

```
function to_http_text(self: Moment) returns Text
```

The moment as HTTP writes it in a `date` header: Thu, 03 Dec 2026 21:30:00 GMT. Always in UTC.

Examples:

```
Moment(year: 2026, month: 12, day: 3, hour: 21, minute: 30, second: 0, offset: 0).to_http_text() == "Thu, 03 Dec 2026 21:30:00 GMT"
Moment(year: 2026, month: 12, day: 4, hour: 0, minute: 30, second: 0, offset: 180).to_http_text() == "Thu, 03 Dec 2026 21:30:00 GMT"
```

#### `format`

```
function format(self: Moment, pattern: Text) returns Text
```

Writes the moment using a format string with `%` tokens:
`%Y` (2026), `%y` (26), `%m` (01-12), `%B` (December), `%b` (Dec), `%d` (01-31), `%e` (1-31),
`%A` (Thursday), `%a` (Thu), `%H` (00-23), `%I` (01-12), `%p` (AM/PM), `%M` (00-59),
`%S` (00-59), `%Z` (Z/+02:00), `%z` (+0000/+0200), `%%` (%).

Examples:

```
Moment(year: 2026, month: 12, day: 3, hour: 21, minute: 5, second: 9, offset: 0).format("%Y-%m-%d %H:%M:%S") == "2026-12-03 21:05:09"
Moment(year: 2026, month: 12, day: 3, hour: 21, minute: 5, second: 9, offset: 120).format("%a, %e %b %Y %I:%M %p %Z") == "Thu, 3 Dec 2026 09:05 PM +02:00"
Moment(year: 2026, month: 1, day: 5, hour: 0, minute: 30, second: 0, offset: -300).format("%A, %B %d, %y (%I:%M %p %z) 100%%") == "Monday, January 05, 26 (12:30 AM -0500) 100%"
```

### record `TimeError`

```
record TimeError
    message: Text
end
```

What the functions of this module fail with: `message` says why.

## Functions

### `is_leap_year`

```
function is_leap_year(year: Integer) returns Boolean
```

Whether the year has a 29 February.

Examples:

```
is_leap_year(2024)
not is_leap_year(2023)
not is_leap_year(1900)
is_leap_year(2000)
```

### `days_in_month`

```
function days_in_month(year: Integer, month: Integer) returns Integer
```

How many days a month has. 0 for a month that is not 1 to 12.

Examples:

```
days_in_month(2024, month: 2) == 29
days_in_month(2023, month: 2) == 28
days_in_month(2023, month: 12) == 31
days_in_month(2023, month: 13) == 0
```

### `from_seconds`

```
function from_seconds(seconds: Float) returns Moment
```

The moment that is this many seconds after the start of 1970, which is what `clock.now()` gives,
as a clock set to UTC shows it. Parts of a second are dropped.

Examples:

```
from_seconds(0.0).to_text() == "1970-01-01T00:00:00Z"
from_seconds(1796333400.9).to_text() == "2026-12-03T21:30:00Z"
from_seconds(-1.0).to_text() == "1969-12-31T23:59:59Z"
from_seconds(951782400.0).to_text() == "2000-02-29T00:00:00Z"
from_seconds(253402300799.0).to_text() == "9999-12-31T23:59:59Z"
```

### `parse`

```
function parse(text: Text) returns Moment fails TimeError
```

Reads a moment written as RFC 3339 writes it: 2026-12-03T21:30:00Z, 2026-12-03T23:30:00+02:00,
or with parts of a second, which are dropped: 2026-12-03T21:30:00.25Z. A space may stand where
the T is. A date alone, 2026-12-03, is the start of that day in UTC.

Examples:

```
(parse("2026-12-03T21:30:00Z") else from_seconds(0.0)).whole_seconds() == 1796333400
(parse("2026-12-03T23:30:00+02:00") else from_seconds(0.0)).whole_seconds() == 1796333400
(parse("2026-12-03 21:30:00.987654z") else from_seconds(0.0)).to_text() == "2026-12-03T21:30:00Z"
(parse("2026-12-03") else from_seconds(0.0)).to_text() == "2026-12-03T00:00:00Z"
(parse("2024-02-29T12:00:00-05:30") else from_seconds(0.0)).to_text() == "2024-02-29T12:00:00-05:30"
trouble("2023-02-29T12:00:00Z") == "\"2023-02-29T12:00:00Z\" is not a moment: February 2023 has no day 29"
trouble("2026-12-03T24:00:00Z") == "\"2026-12-03T24:00:00Z\" is not a moment: there is no time 24:00:00"
trouble("2026-12-03T21:30:00") == "\"2026-12-03T21:30:00\" is not a moment: it must end with Z or with an offset such as +02:00"
trouble("3 December 2026") == "\"3 December 2026\" is not a moment: it must begin with a date such as 2026-12-03"
trouble("2026-12-03T21:30") == "\"2026-12-03T21:30\" is not a moment: after the date comes a time such as T21:30:00"
trouble("2026-12-03T21:30:00+2") == "\"2026-12-03T21:30:00+2\" is not a moment: it must end with Z or with an offset such as +02:00"
trouble("2026-12-03T21:30:00Zulu") == "\"2026-12-03T21:30:00Zulu\" is not a moment: it must end with Z or with an offset such as +02:00"
trouble("2026-13-03") == "\"2026-13-03\" is not a moment: there is no month 13"
```

### `duration_text`

```
function duration_text(seconds: Float) returns Text
```

How long a number of seconds is, as a person says it: 0.25 s, 42 s, 3 min 20 s, 2 h 5 min, 3 d 4 h.

Examples:

```
duration_text(0.25) == "0.25 s"
duration_text(42.0) == "42 s"
duration_text(200.0) == "3 min 20 s"
duration_text(7500.0) == "2 h 5 min"
duration_text(273600.0) == "3 d 4 h"
duration_text(3600.0) == "1 h"
duration_text(-90.0) == "-1 min 30 s"
```
