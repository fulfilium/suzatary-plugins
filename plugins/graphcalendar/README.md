# graphcalendar

A `source` component (contract 0.8) that reads each calendar of a Microsoft account over
Microsoft Graph and emits one event of the calendar's reading schema
(`wit/schemas/calendar.schema`, which `graphcalendar.schema` links to) per occurrence in a window
around today. The host signs in with the deployment's `microsoft` calendar grant and attaches the
token to each request, so the component names the grant and never holds a token. It reads only: it
writes no event.

## The sync

`read::calendars` lists the account's calendars (`/v1.0/me/calendars`) and keeps the ones whose
`owner.address` is the owner of the default calendar, which is the account's address. A calendar
another person shared is not read, since what the account attends there is also on a calendar it
owns. An occurrence the account declined (`responseStatus.response` `declined`) is left out; one it
has not answered is read. `read::occurrences` reads
one calendar's `calendarView` over the window, 250 to a page, at most 8 pages, so Graph expands
each recurring event and no rule is read here. A page that ends in `@odata.nextLink` is followed
only if the link is on `https://graph.microsoft.com`. The request asks for times in UTC
(`Prefer: outlook.timezone="UTC"`), and an event in any other zone is left out and said. What the
cursor keeps (each calendar's occurrences in the window) and what counts as learned (new or changed
occurrences, and once, as cancelled, each one that left the calendar while still in the window) is
`ics::sync::sync_with`, the same code that reads a secret iCal link and Google's calendars.
`ics::rest` holds the paged read and the status check this bundle shares with any REST calendar. A
calendar Graph refuses is left as the cursor had it, and the sync goes on; a calendar list it
refuses ends the sync.

The component takes its namespace from `table`, the name of the table the deployment runs it as:
an item's actor is that name, and its calendar is `PLUGIN_<TABLE>_<calendar id>`, the table
upper-cased, which is the only calendar name the host admits. The table below is named `microsoft`,
so the calendars are `PLUGIN_MICROSOFT_<calendar id>`. An item's uid is the event's `transactionId` when it has one (the key `graphcalendarinsert` gave it, which the read-back finds the insert by), and its `iCalUId` otherwise, and its occurrence the
`originalStart` of an occurrence of a series (the start of any other event), spelt as the iCal
reader spells it. An all-day event keeps the dates of its start and end. `isCancelled` is
`cancelled` and wins over the rest; `showAs = tentative` or a `responseStatus` of `tentativelyAccepted`
is `tentative`; every other event is `confirmed`. An event
with no start, or an end that is before its start, is left out and said. An attendee is named by
Graph's `emailAddress.name`, and `ics::item::names` counts the others, so no item names an
address.

## A Microsoft 365 account

The mail of the same account is `imap-mailbox` named `microsoft`, so its grants begin
`PLUGIN_MICROSOFT_`: this bundle's grant is `PLUGIN_MICROSOFT_CALENDAR`, a third device-code grant
beside `PLUGIN_MICROSOFT_IMAP` and `PLUGIN_MICROSOFT_SMTP`, with the Graph calendar scope. The
client id is the deployment's own public client id, written as a literal in the flow: a public
client has no secret. The grant's prefix is the table's, so this table is named `microsoft`.

```toml
[[plugins]]
name = "microsoft"
from = "plugins:<commit>#graphcalendar"
component = "sha256:<hex>"
schema = "sha256:<hex>"
headers = ["Accept", "Prefer"]

# A path is a prefix, which starts and ends with `/`, so the list of calendars,
# `/v1.0/me/calendars`, cannot be named alone: the prefix is `/v1.0/me/`, and the grant's scope
# bounds what Graph answers.
[[plugins.reach]]
origin = "https://graph.microsoft.com"
paths = ["/v1.0/me/"]

[[plugins.grants]]
name = "PLUGIN_MICROSOFT_CALENDAR"
purpose = ["read"]
origin = "https://graph.microsoft.com"
paths = ["/v1.0/me/"]

[plugins.grants.flow]
kind = "device-code"
device = "https://login.microsoftonline.com/organizations/oauth2/v2.0/devicecode"
token = "https://login.microsoftonline.com/organizations/oauth2/v2.0/token"
client-id = "<the app's client id>"
scope = "https://graph.microsoft.com/Calendars.ReadWrite offline_access"
```

The insert sink, `graphcalendarinsert`, is a bundle of its own, since a component is one world.
Its table names the same grant for sending and declares no flow, so the flow above is its sign-in:
the scope is `Calendars.ReadWrite` for that reason, and this bundle still only reads.

```toml
[[plugins]]
name = "graphcalendarinsert"
from = "plugins:<commit>#graphcalendarinsert"
component = "sha256:<hex>"
schema = "sha256:<hex>"
reaches = "others"
headers = ["Content-Type"]

[[plugins.reach]]
origin = "https://graph.microsoft.com"
paths = ["/v1.0/me/"]

[[plugins.grants]]
name = "PLUGIN_MICROSOFT_CALENDAR"
purpose = ["send"]
origin = "https://graph.microsoft.com"
paths = ["/v1.0/me/"]
```

## What contract 0.8 does not give it

- **A path that is not a prefix.** The reach cannot name `/v1.0/me/calendars` alone, so it covers
  all of `/v1.0/me/`, and the `Calendars.Read` scope is what keeps the plugin out of the mail.
- **A grant in `[setup]`.** It offers a `secret` step and a `label` only, so Settings cannot offer
  this bundle's grant; the table above is what a deployment writes by hand.

## Tapes

`tapes/*.tape` are core's source tapes, which `suzatary plugin check` replays through the
component at a fixed instant, with the grant, reach and headers as the deployment writes them and
Graph's answer to each URL. A tape holds invented names and `example.test` addresses only.

| Tape | Shows |
|---|---|
| `events-page` | one page of events: an occurrence of a series, a tentative event (`showAs`), one tentatively accepted (`responseStatus`), an all-day one and a cancelled one, with an event that has no start left out |
| `events-next-page` | a page that ends in `@odata.nextLink`, and the page that link names |
| `transaction-id` | an event with a `transactionId`, which is its uid, and one without |
| `lapsed-grant` | a grant the token endpoint refuses (`invalid_grant`), which fails the sync with "its sign-in has ended" |
| `calendar-refused` | a 403 for one calendar's events, which leaves that calendar as it was while the sync goes on |

`tests/contract.rs` holds one item of each shape to the vendored calendar schema.

## Develop

`cargo test -p graphcalendar`: the contract test. `nix flake check` runs `plugin check` over
`tapes/`. `nix build .#graphcalendar` builds the bundle.
