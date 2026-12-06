# google-calendar

A `source` component (contract 0.6) that reads each calendar of a Google account over Google's
REST API and emits one event of the calendar's reading schema (`wit/schemas/calendar.schema`,
which `google-calendar.schema` links to) per occurrence in a window around today. The host signs
in with the deployment's `google` grant and attaches the token to each request, so the component
names the grant and never holds a token.

## The sync

`read::calendars` lists the account's calendars (`calendarList`, readable ones). `read::occurrences`
reads one calendar's events in the window, 250 to a page, at most 8 pages, with `singleEvents=true`
so Google expands each recurring event and no rule is read here. What the cursor keeps (each
calendar's occurrences in the window) and what counts as learned (new or changed occurrences, and
once, as cancelled, each one that left the calendar while still in the window) is
`ics::sync::sync_with`, the same code that reads a secret iCal link. A calendar Google refuses is
left as the cursor had it, and the sync goes on; a calendar list it refuses ends the sync.

An item's calendar is `PLUGIN_GOOGLE_<calendar id>`, so its actor is `google`: a deployment names
this plugin `google`. Its uid is the event's `iCalUID`, and its occurrence the original start of
the instance, spelt as the iCal reader spells it. An event with no start, or an end that is not
after its start, is left out and said. An attendee is named by Google's `displayName`, and
`ics::item::names` counts the others, so no item names an address.

## What a deployment writes

```toml
[[plugins]]
name = "google"
from = "plugins:<commit>"
component = "sha256:<hex>"
schema = "sha256:<hex>"
headers = ["Accept"]

# A path is a prefix, which starts and ends with `/`: no other API of the same host (it also
# serves Cloud Storage).
[[plugins.reach]]
origin = "https://www.googleapis.com"
paths = ["/calendar/v3/users/me/", "/calendar/v3/calendars/"]

[[plugins.grants]]
name = "PLUGIN_GOOGLE_GOOGLE"
purpose = ["read"]
origin = "https://www.googleapis.com"
paths = ["/calendar/v3/users/me/", "/calendar/v3/calendars/"]

[plugins.grants.flow]
kind = "auth-code"
authorize = "https://accounts.google.com/o/oauth2/v2/auth"
token = "https://oauth2.googleapis.com/token"
client-id = "PLUGIN_GOOGLE_CLIENT_ID"
client-secret = "PLUGIN_GOOGLE_CLIENT_SECRET"

[plugins.grants.flow.extra]
access_type = "offline"
include_granted_scopes = "true"
prompt = "consent"

[[plugins.grants.flow.parts]]
name = "calendar"
sentence = "its calendars (view and edit)"
# Every calendar read; events written only into a calendar the account owns.
scopes = [
  "https://www.googleapis.com/auth/calendar.readonly",
  "https://www.googleapis.com/auth/calendar.events.owned",
]
```

The prefix `/calendar/v3/calendars/` covers every calendar's events, and also its ACL and settings
reads, which the manifest cannot narrow in the middle of a path; the scopes bound what Google
answers.

## What contract 0.6 does not give it

- **A grant shared by two bundles.** `gmail` declares the same grant with its own part, so an
  account signs in once for each bundle.
- **A grant in `[setup]`.** It offers a `secret` step and a `label` only, so Settings cannot
  offer this bundle's grant; the table above is what a deployment writes by hand.

## Tapes

`tapes/*.tape` are core's source tapes, which `suzatary plugin check` replays through the
component at a fixed instant, with the grant, reach and headers as the deployment writes them and
Google's answer to each URL. A tape holds invented names and `example.test` addresses only.

| Tape | Shows |
|---|---|
| `calendar-page` | two pages of events, an instance of a recurring event, an all-day event, and an event with no start left out |
| `calendar-refused` | a 401 for one calendar's events, which leaves that calendar as it was while the sync goes on |

`tests/tapes/` holds the two tapes core's format cannot say, replayed by `tests/tapes.rs`:
`calendar-gone` (an event gone from the calendar between two syncs, learned once as cancelled) and
`lapsed-grant` (the host's refusal and Google's 401 for the calendar list, which fail a sync).

## Develop

`cargo test -p google-calendar`: the tapes under `tests/tapes/`. `nix flake check` runs `plugin check` over `tapes/`. `nix build .#google-calendar` builds the bundle.
