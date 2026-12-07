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

## A Microsoft 365 account

The same component serves Microsoft 365 mail. There is no `plugins/microsoft/` directory: a bundle
is a component, and a provider is a deployment's `[[plugins]]` table, as the other READMEs give it.
This one is named `microsoft`, so its grants begin `PLUGIN_MICROSOFT_`. The client id is the
deployment's own public client id, written as a literal in each flow: a public client has no secret.

```toml
[[plugins]]
name = "microsoft"
from = "plugins:<commit>"
component = "sha256:<hex>"
schema = "sha256:<hex>"
servers = ["outlook.office365.com:993"]

[[plugins.grants]]
name = "PLUGIN_MICROSOFT_IMAP"
purpose = ["read"]
server = "outlook.office365.com:993"

[plugins.grants.flow]
kind = "device-code"
device = "https://login.microsoftonline.com/organizations/oauth2/v2.0/devicecode"
token = "https://login.microsoftonline.com/organizations/oauth2/v2.0/token"
client-id = "<the app's client id>"
scope = "https://outlook.office.com/IMAP.AccessAsUser.All offline_access"

[[plugins.grants]]
name = "PLUGIN_MICROSOFT_SMTP"
purpose = ["send"]
server = "smtp.office365.com:587"

[plugins.grants.flow]
kind = "device-code"
device = "https://login.microsoftonline.com/organizations/oauth2/v2.0/devicecode"
token = "https://login.microsoftonline.com/organizations/oauth2/v2.0/token"
client-id = "<the app's client id>"
scope = "https://outlook.office.com/SMTP.Send offline_access"

[plugins.submission]
kind = "smtp"
endpoint = "smtp.office365.com:587"
security = "starttls"
grant = "PLUGIN_MICROSOFT_SMTP"
```

Microsoft's device code gives a token for one resource, and the IMAP and SMTP scopes name two,
so the account signs in once for each. The host trades each stored refresh token for an access
token and writes a rotated one back under the grant's own name. The component opens only the
read grant; the host sends mail under the other, and the component has no code for it.

`tapes/microsoft-device-code.tape` shows the read grant: the token endpoint answers like any other
URL and one pull lands two messages.

Gaps:

- **The authority.** The token endpoint uses `organizations`, as the core does today. A personal
  Microsoft account needs `consumers`, which the contract does not let a deployment choose yet.
- **A third consent.** The Graph calendar will need a third grant, for the same reason.

## Tapes

`tapes/*.tape` are core's mailbox tapes, which `suzatary plugin check` replays through the
component: a `[mailbox]` of folders and messages, and `[[steps]]` that pull again from the cursor
the run before left. `junk-and-older` shows a routine pull, the junk sweep and a search of older
mail, which core's scripted server filters by its key. `windows-and-arrivals` drains a backlog of
120 messages in windows of 50, with the junk sweep and an older search between two pulls, mail that
arrives between two pulls, and a folder replaced under a new UIDVALIDITY. A tape holds invented names and `example.test` addresses only.

## Develop

`cargo test -p imap-mailbox`: the laws (`tests/laws.rs`) and the bundle's schema. `nix flake check` runs `plugin check` over `tapes/`.
`nix build .#imap-mailbox` builds the bundle.
