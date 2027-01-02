# gmail

A `mailbox` component (contract 0.8) that pulls a Gmail account over Google's REST API and
returns each message as the bytes Google sent (`format=raw`). The host signs in with the
deployment's `google` grant and attaches the token to each request, so the component names the
grant and never holds a token.

## The pull

`pull::pull` is the whole component as a function over `get`, which takes a path under
`https://gmail.googleapis.com` and returns a status and a body. A pull makes at most one request
for the profile, one for a page of ids (or of history records) and one for each message. A listing page holds 50
ids at most. A history page holds 50 records, and the pull takes whole records in order while the
messages they add stay within 50, so it stays under the host's cap of 64 requests; the first
record is always taken, so a pull never stands still.

| Ask | Takes | Cursor |
|---|---|---|
| `routine(day)` | the messages added to the history since the cursor, not in spam, trash or drafts; the first time, a listing from `day`, newest first, a page at a time | moves |
| `older(keys)` | the newest page of the matches | as it came |
| `junk` | the newest page of the messages labelled `SPAM` | as it came |

Drafts are not pulled: the history leaves out a message labelled `DRAFT`, and the first listing and
an older search ask `-in:drafts`.

A routine message lands unseen when Google labels it `UNREAD`, and an older or junk one lands
seen. Its folder is `Junk` for `SPAM`, else `INBOX`, else `Sent`, else `All Mail`. The search keys
become Gmail's search operators (`from:`, `to:`, `subject:`, `after:`, `before:`, or a bare
phrase).

## The cursor

JSON, one of `{"state": "fresh"}`, `{"state": "backfill", "history": "<id>", "page": "<token>" or null, "read": <n>}`
and `{"state": "caught", "history": "<id>"}`. A first pull reads the profile's history id, lists
the mailbox from the day asked, and keeps the page to read next (null for the first) and how many of its ids were read, with that history id. When the
listing is spent, the cursor is `caught` at that id, and each later pull reads one page of
`history.list` and moves to the last record taken, or, once the last page is spent, to the mailbox's own history
id. Google answers 404 for a history id it no longer keeps: the pull then says so in `searched`
and the cursor is `fresh` again, which the host's hash check makes harmless. Google's rate limit
(a 429, or a 403 whose reason is `rateLimitExceeded` or `userRateLimitExceeded`) ends a pull that has
read a message with the messages read so far, and says so in `searched`: the cursor is after the last history
record read whole, or, in a listing, on the same page after the ids read, so the next pull lists the page again and skips them.
A rate limit before any message was read fails the pull with Google's status and reason, so an empty answer
always means the ask is spent. See `src/cursor.rs`.

## What a deployment writes

The bundle's `plugin.toml` names the component and the schema. What the component may reach is
the deployment's `[[plugins]]` table. Settings writes it from the bundle's `[setup]`, all but the
`calendar` part, which you add by hand where a `googlecalendar` table uses this grant:

```toml
[[plugins]]
name = "gmail"
from = "plugins:<commit>#gmail"
component = "sha256:<hex>"
schema = "sha256:<hex>"
headers = ["Accept"]

# A path is a prefix, which starts and ends with `/`. This one reaches the profile, the history
# and the messages, and also settings and drafts: the scopes bound what Google answers.
[[plugins.reach]]
origin = "https://gmail.googleapis.com"
paths = ["/gmail/v1/users/me/"]

[[plugins.grants]]
name = "PLUGIN_GMAIL_GOOGLE"
purpose = ["read", "send"]
parts = ["mail"]
origin = "https://gmail.googleapis.com"
paths = ["/gmail/v1/users/me/"]

[plugins.grants.flow]
kind = "auth-code"
authorize = "https://accounts.google.com/o/oauth2/v2/auth"
token = "https://oauth2.googleapis.com/token"
client-id = "PLUGIN_GMAIL_CLIENT_ID"
client-secret = "PLUGIN_GMAIL_CLIENT_SECRET"

[plugins.grants.flow.extra]
access_type = "offline"
prompt = "consent"

[[plugins.grants.flow.parts]]
name = "mail"
sentence = "its mail (read and send)"
# lieer's own three; gmail.modify also sends.
scopes = [
  "https://www.googleapis.com/auth/gmail.readonly",
  "https://www.googleapis.com/auth/gmail.labels",
  "https://www.googleapis.com/auth/gmail.modify",
]

# The part `googlecalendar` names. The flow declares it here because a grant shared by two
# bundles has one flow, the declarer's.
[[plugins.grants.flow.parts]]
name = "calendar"
sentence = "its calendars (view and edit)"
scopes = [
  "https://www.googleapis.com/auth/calendar.readonly",
  "https://www.googleapis.com/auth/calendar.events.owned",
]

[plugins.submission]
kind = "raw-post"
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/send"
field = "raw"
encoding = "base64url"
grant = "PLUGIN_GMAIL_GOOGLE"
```

The plugin reads with GET alone and pushes nothing back: `gmi sync` pushed changed notmuch tags
to Gmail as labels, and this plugin does not.

The grant is the one Google sign-in for the account: the `googlecalendar` bundle names it (see its
README) and takes the `calendar` part, so the account consents once. A `googlecalendar` table with a
sign-in of its own names no grant of this one. The host asks Google for a
part's scopes only, on each refresh, and refuses a sign-in whose kept grant lacks a part a bundle
names; signing in again mends that. `include_granted_scopes` is left out, because one sign-in asks
for both parts' scopes together.

Sending is the host's: the `[plugins.submission]` above posts the message to Gmail's `messages.send`,
in the field `raw`, base64url, under this grant, which is declared in this table and is for `send`.
The component has no code for it, so no tape does either.

## What contract 0.8 does not give it

- **A name for each file.** A `message` is `{leaf, seen, raw}`. The plugin cannot name a file by
  its Gmail id, as lieer does, and it cannot see which files the maildir holds, so it cannot skip
  one it holds. The cursor keeps it from reading a message twice, and the host's hash check
  keeps a repeat from landing; the first pull over an account lieer already filled reads each
  message again.
- **The account's declared folders.** The plugin chooses `INBOX`, `Sent`, `Junk` and `All Mail`
  from the labels; the host refuses a pull that names a leaf the account does not declare.

## Tapes

`tapes/*.tape` are core's mailbox tapes, which `suzatary plugin check` replays through the
component: the account's `[mailbox]`, the grant, reach and headers as the deployment writes them,
what Google answers to each URL, and `[[steps]]` that pull again from the cursor the run before
left. A message's `raw` is base64url in the answer's body. A tape holds invented names and
`example.test` addresses only.

| Tape | Shows |
|---|---|
| `raw-message` | a first listing, a message read as raw bytes, one gone before it was read, an older search and the spam sweep |
| `history-page` | a page of history with spam, a draft and a repeat left out, the last page, a page of several records, a history id Google dropped (the first step lists the mailbox again) |
| `junk-refused` | Google's 401 for the spam sweep, and a 403 `insufficientPermissions`, which end the pull; the failure names the reason Google gives |
| `lapsed-grant` | a grant the token endpoint refuses (`invalid_grant`), which fails the first pull |
| `backfill-pages` | a first listing that ends on a next page, one message gone before it was read, and the next pull that ends it |
| `rate-limited` | a listing page of three messages and a 403 `userRateLimitExceeded` on the second: the pull returns the first, and the next lists the page again, skips it and takes the other two |
| `rate-limited-first` | a 403 `userRateLimitExceeded` on the first message read: the pull fails and names the reason |
| `history-window` | a page of three records of twenty messages: a pull takes whole records while they fit in its window of 50, and the next takes the rest |

## Develop

`cargo test -p gmail`: the bundle's schema. `nix flake check` runs `plugin check` over `tapes/`. `nix build .#gmail` builds the bundle.
