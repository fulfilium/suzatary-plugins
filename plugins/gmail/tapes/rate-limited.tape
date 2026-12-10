# Two new messages in the history, each in a record of its own, and Google's rate limit
# (403 userRateLimitExceeded) on the second read. The pull returns the first message and its cursor
# stops at that record; the next pull takes the second. Every name and address here is made up.
fixpoint = "last"
at = "2026-11-30T09:00:00Z"
origins = ["https://oauth2.googleapis.com"]
headers = ["Accept"]

[[reach]]
origin = "https://gmail.googleapis.com"
paths = ["/gmail/v1/users/me/"]

[[grants]]
name = "PLUGIN_GMAIL_GOOGLE"
purpose = ["read"]
parts = ["mail"]
origin = "https://gmail.googleapis.com"
paths = ["/gmail/v1/users/me/"]

[grants.flow]
kind = "auth-code"
authorize = "https://accounts.google.com/o/oauth2/v2/auth"
token = "https://oauth2.googleapis.com/token"
client-id = "PLUGIN_GMAIL_CLIENT_ID"
client-secret = "PLUGIN_GMAIL_CLIENT_SECRET"

[grants.flow.extra]
access_type = "offline"
prompt = "consent"

[[grants.flow.parts]]
name = "mail"
sentence = "its mail (read and send)"
# lieer's own three; gmail.modify also sends.
scopes = [
  "https://www.googleapis.com/auth/gmail.readonly",
  "https://www.googleapis.com/auth/gmail.labels",
  "https://www.googleapis.com/auth/gmail.modify",
]

[mailbox]
user = "ada@example.test"
ask = { routine = "2026-11-24" }

[[mailbox.folders]]
name = "INBOX"
role = "inbox"

[[mailbox.folders]]
name = "Sent"
role = "kept"

[[mailbox.folders]]
name = "Junk"
role = "kept"
attributes = "\\Junk"

[[mailbox.folders]]
name = "All Mail"
role = "kept"

[credentials]
PLUGIN_GMAIL_CLIENT_ID = "example-client-id"
PLUGIN_GMAIL_CLIENT_SECRET = "example-client-secret"
PLUGIN_GMAIL_GOOGLE = "mail example-refresh-token"

[[answers]]
url = "https://oauth2.googleapis.com/token"
status = 200
body = '{"access_token":"example-access-token","token_type":"Bearer","expires_in":3600}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/profile"
status = 200
body = '{"emailAddress":"ada@example.test","historyId":"100"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages?maxResults=50&q=after%3A2026%2F11%2F24"
status = 200
body = '{"messages":[{"id":"x0","threadId":"t0"}]}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/x0?format=raw"
status = 200
body = '{"id":"x0","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IEhlbGxvCgpCZWZvcmUgdGhlIGhpc3RvcnkuCg"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/history?startHistoryId=100&historyTypes=messageAdded&maxResults=50"
status = 200
body = '{"history":[{"id":"110","messagesAdded":[{"message":{"id":"m01","labelIds":["INBOX"]}}]},{"id":"120","messagesAdded":[{"message":{"id":"m02","labelIds":["INBOX"]}}]}],"historyId":"120"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/history?startHistoryId=110&historyTypes=messageAdded&maxResults=50"
status = 200
body = '{"history":[{"id":"120","messagesAdded":[{"message":{"id":"m02","labelIds":["INBOX"]}}]}],"historyId":"120"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/history?startHistoryId=120&historyTypes=messageAdded&maxResults=50"
status = 200
body = '{"historyId":"120"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m01?format=raw"
status = 200
body = '{"id":"m01","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTAxCgpNZXNzYWdlIG0wMS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m02?format=raw"
status = 403
body = '{"error":{"code":403,"message":"User-rate limit exceeded.","status":"PERMISSION_DENIED","errors":[{"reason":"userRateLimitExceeded"}]}}'

# From nothing, the pull lists the mailbox and is then caught up with its history id.
[[steps]]
items = 1

# The second message is rate limited: the first is taken, and the cursor stays at its record.
[[steps]]
items = 1

# The next pull follows the history from that record and takes the second message.
[[steps]]
items = 1

[[steps.answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m02?format=raw"
status = 200
body = '{"id":"m02","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTAyCgpNZXNzYWdlIG0wMi4K"}'
