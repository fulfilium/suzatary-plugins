# A Microsoft 365 mailbox signed in by a device-code grant: the host trades the stored refresh
# token at the token endpoint, which answers like any other URL, and one pull lands the messages.
# Every name here is made up.
at = "2026-11-30T09:00:00Z"
servers = ["outlook.office365.com:993"]
origins = ["https://login.microsoftonline.com"]

[[grants]]
name = "PLUGIN_MICROSOFT_MAIL_IMAP"
purpose = ["read"]
server = "outlook.office365.com:993"

[grants.flow]
kind = "device-code"
device = "https://login.microsoftonline.com/organizations/oauth2/v2.0/devicecode"
token = "https://login.microsoftonline.com/organizations/oauth2/v2.0/token"
client-id = "example-client-id"
scope = "https://outlook.office.com/IMAP.AccessAsUser.All offline_access"

[credentials]
PLUGIN_MICROSOFT_MAIL_IMAP = "example-refresh-token"

[[answers]]
url = "https://login.microsoftonline.com/organizations/oauth2/v2.0/token"
status = 200
body = '{"access_token":"example-access-token","refresh_token":"example-rotated-token","token_type":"Bearer","expires_in":3600}'

[mailbox]
user = "ada@example.test"
ask = { routine = "2026-11-24" }

[[mailbox.folders]]
name = "INBOX"
role = "inbox"
messages = [
  "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Rota\r\n\r\nAre you on the early shift?\r\n",
  "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Your order\r\n\r\nIt has shipped.\r\n",
]

[[steps]]
ask = { routine = "2026-11-24" }
items = 2
