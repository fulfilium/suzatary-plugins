# googlecalendar

A `source` component (contract 0.8) that reads each calendar of a Google account over Google's
REST API and emits one event of the calendar's reading schema (`wit/schemas/calendar.schema`,
which `googlecalendar.schema` links to) per occurrence in a window around today. The host signs
in with the deployment's `google` grant and attaches the token to each request, so the component
names the grant and never holds a token.

## The sync

`read::calendars` lists the account's calendars (`calendarList`) and keeps the ones it owns
(`accessRole` `owner`) and Google's public ones (an id ending `@group.v.calendar.google.com`:
holidays, contacts' birthdays). A calendar another person shared is not read, since what the account
attends there is also on a calendar it owns. `read::occurrences`
reads one calendar's events in the window, 250 to a page, at most 8 pages, with `singleEvents=true`
so Google expands each recurring event and no rule is read here. An occurrence the account declined
(its attendee, `self`, has `responseStatus` `declined`) is left out; one it has not answered is read.
What the cursor keeps (each
calendar's occurrences in the window) and what counts as learned (new or changed occurrences, and
once, as cancelled, each one that left the calendar while still in the window) is
`ics::sync::sync_with`, the same code that reads a secret iCal link. A calendar Google refuses is
left as the cursor had it, and the sync goes on; a calendar list it refuses ends the sync.

The component takes its namespace from `table`, the name of the table the deployment runs it as:
an item's actor is that name, and its calendar is `PLUGIN_<TABLE>_<FOLDER>` for the account's
primary calendar and `PLUGIN_<TABLE>_<FOLDER>_<D>` for any other, the table upper-cased. `<FOLDER>`
is the primary calendar's id, which is the account's address, as the core's Google reader makes it:
`@` becomes `-at-` and `.` becomes `-`, then its ASCII letters are upper-cased and every character that is not
an ASCII letter or digit becomes `_`; past 60 bytes it is the first 16 characters of that text's
upper-case hex SHA-256. `<D>` is the first 8 characters of the upper-case hex SHA-256 of the
calendar's id. The tables below are named `google`, so `ada@example.test` reads as
`PLUGIN_GOOGLE_ADA_AT_EXAMPLE_TEST`. A calendar list with no primary calendar ends the sync. An item's uid is the event's `iCalUID`, and its occurrence the original start of
the instance, spelt as the iCal reader spells it. An event with no start, or an end that is not
after its start, is left out and said. An attendee is named by Google's `displayName`, and
`ics::item::names` counts the others, so no item names an address.

## What a deployment writes

```toml
[[plugins]]
name = "google"
from = "plugins:<commit>#googlecalendar"
component = "sha256:<hex>"
schema = "sha256:<hex>"
headers = ["Accept"]

# A path is a prefix, which starts and ends with `/`: no other API of the same host (it also
# serves Cloud Storage).
[[plugins.reach]]
origin = "https://www.googleapis.com"
paths = ["/calendar/v3/users/me/", "/calendar/v3/calendars/"]

# The grant `gmail` declares, named with its prefix and no flow: this bundle takes the flow and the
# credential from that table and keeps its own purpose, part and places.
[[plugins.grants]]
name = "PLUGIN_GMAIL_GOOGLE"
purpose = ["read"]
parts = ["calendar"]
origin = "https://www.googleapis.com"
paths = ["/calendar/v3/users/me/", "/calendar/v3/calendars/"]
```

The insert sink, `googlecalendarinsert`, is a bundle of its own, since a component is one world.
Its table names the same grant for sending and declares no flow: the `gmail` table's flow and its
`calendar` part (which already holds `calendar.events.owned`) are the sign-in.

```toml
[[plugins]]
name = "googlecalendarinsert"
from = "plugins:<commit>#googlecalendarinsert"
component = "sha256:<hex>"
schema = "sha256:<hex>"
reaches = "others"
headers = ["Content-Type"]

[[plugins.reach]]
origin = "https://www.googleapis.com"
paths = ["/calendar/v3/calendars/"]

[[plugins.grants]]
name = "PLUGIN_GMAIL_GOOGLE"
purpose = ["send"]
parts = ["calendar"]
origin = "https://www.googleapis.com"
paths = ["/calendar/v3/calendars/"]
```

The deployment's `gmail` table declares the flow, with a `mail` and a `calendar` part (see its README),
so the account signs in once for both. The host asks for this part's scopes only, and refuses a
sign-in whose kept grant lacks it; signing in again mends that.

The prefix `/calendar/v3/calendars/` covers every calendar's events, and also its ACL and settings
reads, which the manifest cannot narrow in the middle of a path; the scopes bound what Google
answers.

## What contract 0.8 does not give it

- **A grant in `[setup]`.** It offers a `secret` step and a `label` only, so Settings cannot
  offer this bundle's grant; the table above is what a deployment writes by hand.

## Tapes

`tapes/*.tape` are core's source tapes, which `suzatary plugin check` replays through the
component at a fixed instant, with the grant, reach and headers as the deployment writes them and
Google's answer to each URL. A tape holds invented names and `example.test` addresses only.

| Tape | Shows |
|---|---|
| `calendar-page` | two pages of events, an instance of a recurring event, an all-day event, and an event with no start left out |
| `calendar-gone` | an event gone from the calendar between two syncs, learned once as cancelled |
| `lapsed-grant` | a grant the token endpoint refuses (`invalid_grant`), which fails the sync |
| `calendar-refused` | a 401 for one calendar's events, which leaves that calendar as it was while the sync goes on |

## Develop

The bundle has no test of its own: `nix flake check` runs `plugin check` over `tapes/`. `nix build .#googlecalendar` builds the bundle.
