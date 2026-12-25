# One invented mailbox followed through its history from id 100: a page with more behind it (spam,
# a draft and a repeated add left out), the last page, a page of several records, and a history id Gmail
# no longer keeps. Every name and address here is made up.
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
body = '{"messages":[{"id":"x0","threadId":"t0"},{"id":"b1","threadId":"t1"},{"id":"e1","threadId":"t2"}]}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/x0?format=raw"
status = 200
body = '{"id":"x0","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IEhlbGxvCgpCZWZvcmUgdGhlIGhpc3RvcnkuCg"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/b1?format=raw"
status = 200
body = '{"id":"b1","labelIds":["INBOX","UNREAD"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IEx1bmNoCgpOb29uIG9uIEZyaWRheT8K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/history?startHistoryId=100&historyTypes=messageAdded&maxResults=50"
status = 200
body = '{"history":[{"id":"110","messagesAdded":[{"message":{"id":"b1","labelIds":["INBOX","UNREAD"]}}]},{"id":"115","messagesAdded":[{"message":{"id":"b2","labelIds":["SPAM"]}}]},{"id":"120","messagesAdded":[{"message":{"id":"b1","labelIds":["INBOX","UNREAD"]}}]},{"id":"125","messagesAdded":[{"message":{"id":"e1","labelIds":["SENT"]}},{"message":{"id":"d1","labelIds":["DRAFT"]}}]}],"nextPageToken":"more","historyId":"150"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/e1?format=raw"
status = 200
body = '{"id":"e1","labelIds":["SENT"],"raw":"RnJvbTogYWRhQGV4YW1wbGUudGVzdApUbzogYm9AZXhhbXBsZS50ZXN0ClN1YmplY3Q6IFJlOiBMdW5jaAoKWWVzLCBhdCBub29uLgo"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/history?startHistoryId=125&historyTypes=messageAdded&maxResults=50"
status = 200
body = '{"historyId":"150"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/c1?format=raw"
status = 200
body = '{"id":"c1","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE9uZQoKRmlyc3QuCg"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/c2?format=raw"
status = 200
body = '{"id":"c2","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IFR3bwoKU2Vjb25kLgo"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/c3?format=raw"
status = 200
body = '{"id":"c3","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IFRocmVlCgpUaGlyZC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/c4?format=raw"
status = 200
body = '{"id":"c4","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IEZvdXIKCkZvdXJ0aC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/history?startHistoryId=150&historyTypes=messageAdded&maxResults=50"
status = 200
body = '{"history":[{"id":"160","messagesAdded":[{"message":{"id":"c1","labelIds":["INBOX"]}},{"message":{"id":"c2","labelIds":["INBOX"]}}]},{"id":"170","messagesAdded":[{"message":{"id":"c3","labelIds":["INBOX"]}}]},{"id":"180","messagesAdded":[{"message":{"id":"c4","labelIds":["INBOX"]}}]}],"historyId":"200"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/history?startHistoryId=200&historyTypes=messageAdded&maxResults=50"
status = 404
body = '{"error":{"code":404}}'

# From nothing, the pull lists the mailbox and is then caught up with its history id.
[[steps]]
items = 3

# A page of records gives each added message once and leaves out spam and a draft. The draft has
# no answer, so reading it would fail the pull.
[[steps]]
items = 2

# The last page, with no record, moves the cursor to the mailbox's own history id.
[[steps]]
items = 0

# A page of three records is taken whole.
[[steps]]
items = 4

# A history id Gmail has dropped starts the listing again.
[[steps]]
items = 0
