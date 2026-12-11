# graphcalendar-insert

A `sink` component (contract 0.7) that renders one event object, `wit/schemas/event.schema` (which
`graphcalendar-insert.schema` links to), as one event in the signed-in Microsoft account's default
calendar. Its table is written beside the reader's, in [`../graphcalendar/README.md`](../graphcalendar/README.md).

## The render

The object is one `Inserted` event, read by `ics::insert::read` (the reader the Google insert sink
shares): a closed table of that constructor, and `when` parsed once into a timed span or an all-day
one. The component answers one request:

| Part | Is |
|---|---|
| method | `post` |
| url | `https://graph.microsoft.com/v1.0/me/calendar/events` |
| `Content-Type` | `application/json` |
| body | `transactionId` the object's `event`, `subject` its `title`, `isAllDay`, `start` and `end` as `{"dateTime": "%Y-%m-%dT%H:%M:%S", "timeZone": "UTC"}` (an all-day span at midnight of its two days), `location.displayName` when `place` is not empty, `attendees` as required attendees when there are any |
| grant | `PLUGIN_MICROSOFT_CALENDAR` |

The `transactionId` is the insert's key: Graph answers a second insert of it with the event it
already made. The object holds no address of the calendar: the token signs as the account and the
URL reaches that account's calendar alone. The deployment's table says `reaches = "others"`, because the
attendees get an invitation.

The render fails, and sends nothing, when the bytes are not an inserted event or `when` is neither
kind of span. The words of a failure never quote the object.

## Tapes

| Tape | Shows |
|---|---|
| `timed-insert` | a timed event with a place and no guests |
| `all-day-insert` | an all-day event: `isAllDay` and two midnights |
| `guest-insert` | a guest, as a required attendee |
| `not-an-event` | a `when` that is not a span, which renders nothing |

## Develop

`cargo test -p graphcalendar-insert` holds an object to the vendored event schema and the request it
renders to its exact bytes. `nix build .#graphcalendar-insert` builds the bundle, and
`nix run .#check -- plugins/graphcalendar-insert` holds it to the host's laws over its tapes.
