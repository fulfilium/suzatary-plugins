# microsoft-mail

The Microsoft 365 mail bundle. It runs the `imap-mailbox` component (the same bytes, listed under
`microsoft-mail/` in `SHA256SUMS`) and has no crate of its own: the flake builds it from the bundle its
manifest's `component` names. A deployment names it as `from = "plugins:<commit>#microsoft-mail"`, and
the core reads the account as Microsoft's from that bundle name.

`plugins/graph-calendar` (manifest name `microsoft`) is a separate source for the same account's calendars and is not part of
this bundle.

## A Microsoft 365 account

A deployment's `[[plugins]]` table gives one server, the IMAP and SMTP device-code grants and the
SMTP submission. The table's name is its namespace, so a table named `microsoft-mail` has grants that
begin `PLUGIN_MICROSOFT_MAIL_`, and a second account is a table named `microsoft-mail2`, with grants
`PLUGIN_MICROSOFT_MAIL2_…`. The client id is the deployment's own public client id, written as a literal
in each flow: a public client has no secret.

```toml
[[plugins]]
name = "microsoft-mail"
from = "plugins:<commit>#microsoft-mail"
component = "sha256:<hex>"
schema = "sha256:<hex>"
servers = ["outlook.office365.com:993"]

[[plugins.grants]]
name = "PLUGIN_MICROSOFT_MAIL_IMAP"
purpose = ["read"]
server = "outlook.office365.com:993"

[plugins.grants.flow]
kind = "device-code"
device = "https://login.microsoftonline.com/organizations/oauth2/v2.0/devicecode"
token = "https://login.microsoftonline.com/organizations/oauth2/v2.0/token"
client-id = "<the app's client id>"
scope = "https://outlook.office.com/IMAP.AccessAsUser.All offline_access"

[[plugins.grants]]
name = "PLUGIN_MICROSOFT_MAIL_SMTP"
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
grant = "PLUGIN_MICROSOFT_MAIL_SMTP"
```

Microsoft's device code gives a token for one resource, and the IMAP and SMTP scopes name two,
so the account signs in once for each. The host trades each stored refresh token for an access
token and writes a rotated one back under the grant's own name. The component opens only the
read grant; the host sends mail under the other, and the component has no code for it.

## The setup

The manifest's `[setup]` lets Settings offer the account: its address, the `authority` choice
(`organizations` for work and school accounts, `consumers` for personal ones, filled into each
grant's `token` and `device` URLs as `{authority}`), and one consent each for the IMAP and SMTP
grants, with the server and the SMTP submission. Both consents sign in with the public client id the
core's own mail sign-in uses, so grants carried over from the core refresh under it. The Graph calendar's consent is not here, because
this bundle runs only the mail component.

## Tapes

`tapes/microsoft-device-code.tape` shows the read grant: the token endpoint answers like any other
URL and one pull lands two messages. The component's other tapes are in `plugins/imap-mailbox`,
where its laws are tested; this bundle holds the one tape that is Microsoft's. A tape holds invented
names and `example.test` addresses only.

## Develop

`nix build .#microsoft-mail` builds the bundle, and `nix run .#check -- plugins/microsoft-mail` runs core's
`plugin-check` over it.
