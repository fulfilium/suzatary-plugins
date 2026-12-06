# imap-mailbox

A `mailbox` component (contract 0.6) that pulls an IMAP account through the host's read-only
session, folder by folder, and returns the bytes the server sent. The host signs in, sends every
command and lands every message. A provider's bundle names this component and gives the
server's address and the account that signs in.

## The pull

`pull::pull` is the whole component as a function over a `Server`, the four calls of the host's
session (`list-folders`, `examine`, `search`, `fetch-peek`). For each folder the ask covers, the plugin takes these steps:

1. `examine` it, which gives its UIDVALIDITY.
2. `search` with the ask's keys.
3. Drop every UID up to the folder's frontier, if the cursor holds one for this UIDVALIDITY.
4. Take the first `WINDOW` (50) of the rest and `fetch-peek` them.
5. Move the folder's frontier to the highest UID the server returned.

| Ask | Folders | Takes | Cursor |
|---|---|---|---|
| `routine(day)` | every folder but junk | the next window above each frontier | moves |
| `older(keys)` | every folder but junk | the newest window of the matches | as it came |
| `junk` | the folder marked `\Junk` | the newest window | as it came |

A routine message lands unseen, an older or junk one seen: the session reports no flags.

A pull takes one window from a folder, and `searched` shows how many matches wait; the host's
next call continues. A folder that fails is named in `searched`, and its frontier does not move; the
other folders go on. If the cursor was not written by this plugin, the plugin starts every folder again; the
host's hash check makes that harmless.

## The cursor

JSON, `{"folders": {"<name>": {"validity": "<UIDVALIDITY>", "taken": <UID>}}}`. A folder that
has returned nothing has no entry. See `src/cursor.rs`.

## What contract 0.6 does not give it

- **The grant's name.** `imap.open` takes the name of a grant, and the host lends a plugin only
  its link credentials. The component opens the one name in `credentials`, and refuses a call
  that lends none or several.
- **The account's declared folders.** The host refuses a pull that names a leaf its account does
  not declare, and the plugin cannot see them. It reads every folder the server lists but junk
  (`Ask::reads`). A server with a folder the account does not declare gets its pull refused.

## Tapes

`tapes/*.tape` are core's mailbox tapes, which `suzatary plugin check` replays through the
component: a `[mailbox]` of folders and messages, and `[[steps]]` that pull again from the cursor
the run before left. `junk-and-older` shows a routine pull, the junk sweep and a search of older
mail. A tape holds invented names and `example.test` addresses only.

`tests/tapes/windows-and-arrivals.tape` is the one tape core's format cannot say, replayed by
`tests/tapes.rs`: a backlog drained in windows of two, mail that arrives between two pulls, and a
folder replaced under a new UIDVALIDITY, then the junk sweep and an older search, whose filter
core's scripted server does not apply.

## Develop

`cargo test -p imap-mailbox`: the laws (`tests/laws.rs`), the tape under `tests/tapes/`, and the bundle's schema. `nix flake check` runs `plugin check` over `tapes/`.
`nix build .#imap-mailbox` builds the bundle.
