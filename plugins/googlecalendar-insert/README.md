# googlecalendar-insert

A `sink` component (contract 0.7) that renders one event object, `wit/schemas/event.schema` (which
`googlecalendar-insert.schema` links to), as one insert into the signed-in Google account's default
calendar. Its table is written beside the reader's, in [`../googlecalendar/README.md`](../googlecalendar/README.md).

## The render

The object is one `Inserted` event. `ics::insert::read` (the reader the Microsoft insert sink
shares) parses it once with the Prodrome's `parse_literal` over a closed table of that constructor,
and `when` into a timed span (two UTC instants, the end not before the start) or an all-day one
(two days, the end after the start). The component answers one request:

| Part | Is |
|---|---|
| method | `post` |
| url | `https://www.googleapis.com/calendar/v3/calendars/primary/events`, and with attendees `?conferenceDataVersion=1&sendUpdates=all` |
| `Content-Type` | `application/json` |
| body | `id` the object's `event`, `summary` its `title`, `start` and `end` as `{"dateTime"}` or `{"date"}`, `location` when `place` is not empty; with attendees also `attendees` and `conferenceData.createRequest` keyed by `event` |
| grant | `PLUGIN_GMAIL_GOOGLE` |

The `event` is the event's `id`, so Google refuses a second insert of the same object and writes
no second event. The object holds no address of the calendar: the token signs as the account and
the URL reaches that account's calendar alone. The deployment's table says `reaches = "others"`, because the
attendees get an invitation.

The render fails, and sends nothing, when the bytes are not an inserted event or `when` is neither
kind of span. The words of a failure never quote the object.

## Tapes

| Tape | Shows |
|---|---|
| `timed-insert` | a timed event with a place and no guests |
| `all-day-insert` | an all-day event, its two days as `date`s |
| `guest-insert` | a guest: the URL's query, the `attendees` and the `conferenceData` |
| `not-an-event` | a `when` that is not a span, which renders nothing |

## Develop

`cargo test -p googlecalendar-insert` holds an object to the vendored event schema and the request
it renders to its exact bytes. `nix build .#googlecalendar-insert` builds the bundle, and
`nix run .#check -- plugins/googlecalendar-insert` holds it to the host's laws over its tapes.
