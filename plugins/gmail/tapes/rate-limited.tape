# One listing page of three messages, and Google's rate limit (403 userRateLimitExceeded) on the
# second read. The pull returns the first message and its cursor stays on the page after it; the
# next pull lists the page again, skips the message read and takes the other two. Every name and
# address here is made up.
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
url = "https://gmail.googleapis.com/gmail/v1/users/me/profile"
status = 200
body = '{"emailAddress":"ada@example.test","historyId":"100"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages?maxResults=50&q=after%3A2026%2F11%2F24"
status = 200
body = '{"messages":[{"id":"r1","threadId":"t1"},{"id":"r2","threadId":"t2"},{"id":"r3","threadId":"t3"}]}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/r1?format=raw"
status = 200
body = '{"id":"r1","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgcjEKCkJvZHkgb2YgTm90ZSByMS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/r2?format=raw"
status = 403
body = '{"error":{"code":403,"message":"User-rate limit exceeded.","status":"PERMISSION_DENIED","errors":[{"reason":"userRateLimitExceeded"}]}}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/r3?format=raw"
status = 200
body = '{"id":"r3","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgcjMKCkJvZHkgb2YgTm90ZSByMy4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/history?startHistoryId=100&historyTypes=messageAdded&maxResults=50"
status = 200
body = '{"historyId":"100"}'

# From nothing, the pull lists the page and reads the first message; the second is rate limited.
[[steps]]
items = 1

# The next pull lists the page again, skips the first message and takes the other two.
[[steps]]
items = 2

[[steps.answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/r2?format=raw"
status = 200
body = '{"id":"r2","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgcjIKCkJvZHkgb2YgTm90ZSByMi4K"}'

# The listing is spent, so the next pull follows the history and finds nothing.
[[steps]]
items = 0
