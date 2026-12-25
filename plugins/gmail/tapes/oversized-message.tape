# One invented mailbox whose first message is too big for the host to carry in one answer: its raw read
# is lost, its minimal read gives a size past the cap, and the pull skips it and reads the next. A
# second pull finds a message whose raw read is lost but whose size is small, and fails. Every name
# and address here is made up.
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
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages?maxResults=50&q=after%3A2026%2F11%2F24%20%2Din%3Adrafts"
status = 200
body = '{"messages":[{"id":"big1","threadId":"t1"},{"id":"big2","threadId":"t2"}]}'

# The host cannot carry this message's raw answer; its size, past the 6 MiB one answer carries, says why.
[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/big1?format=raw"
lost = true

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/big1?format=minimal"
status = 200
body = '{"id":"big1","threadId":"t1","labelIds":["INBOX"],"sizeEstimate":9000000}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/big2?format=raw"
status = 200
body = '{"id":"big2","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IFJvdGEKCkFyZSB5b3Ugb24gdGhlIGVhcmx5IHNoaWZ0Pwo"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/history?startHistoryId=100&historyTypes=messageAdded&maxResults=50"
status = 200
body = '{"historyId":"100"}'

# The big message is skipped, and the one after it is read.
[[steps]]
items = 1

# A raw read that is lost for a message of 1200 bytes is not a size problem, so the search fails.
[[steps]]
ask = { older = [{ from = "bo@example.test" }, { subject = "Rota" }] }
fails = "reading a message"

[[steps.answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages?maxResults=50&q=from%3A%22bo%40example%2Etest%22%20subject%3A%22Rota%22%20%2Din%3Adrafts"
status = 200
body = '{"messages":[{"id":"small1","threadId":"t3"}]}'

[[steps.answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/small1?format=raw"
lost = true

[[steps.answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/small1?format=minimal"
status = 200
body = '{"id":"small1","threadId":"t3","labelIds":["INBOX"],"sizeEstimate":1200}'
