# One invented mailbox followed through its history from id 100: a page of three records, each
# of twenty messages. A pull takes whole records while they fit in the window of 50, so the first
# takes two records, and the cursor stops at the second; the next takes the third. Every name and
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
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages?maxResults=50&q=after%3A2026%2F11%2F24%20%2Din%3Adrafts"
status = 200
body = '{"messages":[{"id":"x0","threadId":"t0"}]}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/x0?format=raw"
status = 200
body = '{"id":"x0","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IEhlbGxvCgpCZWZvcmUgdGhlIGhpc3RvcnkuCg"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/history?startHistoryId=100&historyTypes=messageAdded&maxResults=50"
status = 200
body = '{"history":[{"id":"110","messagesAdded":[{"message":{"id":"m01","labelIds":["INBOX"]}},{"message":{"id":"m02","labelIds":["INBOX"]}},{"message":{"id":"m03","labelIds":["INBOX"]}},{"message":{"id":"m04","labelIds":["INBOX"]}},{"message":{"id":"m05","labelIds":["INBOX"]}},{"message":{"id":"m06","labelIds":["INBOX"]}},{"message":{"id":"m07","labelIds":["INBOX"]}},{"message":{"id":"m08","labelIds":["INBOX"]}},{"message":{"id":"m09","labelIds":["INBOX"]}},{"message":{"id":"m10","labelIds":["INBOX"]}},{"message":{"id":"m11","labelIds":["INBOX"]}},{"message":{"id":"m12","labelIds":["INBOX"]}},{"message":{"id":"m13","labelIds":["INBOX"]}},{"message":{"id":"m14","labelIds":["INBOX"]}},{"message":{"id":"m15","labelIds":["INBOX"]}},{"message":{"id":"m16","labelIds":["INBOX"]}},{"message":{"id":"m17","labelIds":["INBOX"]}},{"message":{"id":"m18","labelIds":["INBOX"]}},{"message":{"id":"m19","labelIds":["INBOX"]}},{"message":{"id":"m20","labelIds":["INBOX"]}}]},{"id":"120","messagesAdded":[{"message":{"id":"m21","labelIds":["INBOX"]}},{"message":{"id":"m22","labelIds":["INBOX"]}},{"message":{"id":"m23","labelIds":["INBOX"]}},{"message":{"id":"m24","labelIds":["INBOX"]}},{"message":{"id":"m25","labelIds":["INBOX"]}},{"message":{"id":"m26","labelIds":["INBOX"]}},{"message":{"id":"m27","labelIds":["INBOX"]}},{"message":{"id":"m28","labelIds":["INBOX"]}},{"message":{"id":"m29","labelIds":["INBOX"]}},{"message":{"id":"m30","labelIds":["INBOX"]}},{"message":{"id":"m31","labelIds":["INBOX"]}},{"message":{"id":"m32","labelIds":["INBOX"]}},{"message":{"id":"m33","labelIds":["INBOX"]}},{"message":{"id":"m34","labelIds":["INBOX"]}},{"message":{"id":"m35","labelIds":["INBOX"]}},{"message":{"id":"m36","labelIds":["INBOX"]}},{"message":{"id":"m37","labelIds":["INBOX"]}},{"message":{"id":"m38","labelIds":["INBOX"]}},{"message":{"id":"m39","labelIds":["INBOX"]}},{"message":{"id":"m40","labelIds":["INBOX"]}}]},{"id":"130","messagesAdded":[{"message":{"id":"m41","labelIds":["INBOX"]}},{"message":{"id":"m42","labelIds":["INBOX"]}},{"message":{"id":"m43","labelIds":["INBOX"]}},{"message":{"id":"m44","labelIds":["INBOX"]}},{"message":{"id":"m45","labelIds":["INBOX"]}},{"message":{"id":"m46","labelIds":["INBOX"]}},{"message":{"id":"m47","labelIds":["INBOX"]}},{"message":{"id":"m48","labelIds":["INBOX"]}},{"message":{"id":"m49","labelIds":["INBOX"]}},{"message":{"id":"m50","labelIds":["INBOX"]}},{"message":{"id":"m51","labelIds":["INBOX"]}},{"message":{"id":"m52","labelIds":["INBOX"]}},{"message":{"id":"m53","labelIds":["INBOX"]}},{"message":{"id":"m54","labelIds":["INBOX"]}},{"message":{"id":"m55","labelIds":["INBOX"]}},{"message":{"id":"m56","labelIds":["INBOX"]}},{"message":{"id":"m57","labelIds":["INBOX"]}},{"message":{"id":"m58","labelIds":["INBOX"]}},{"message":{"id":"m59","labelIds":["INBOX"]}},{"message":{"id":"m60","labelIds":["INBOX"]}}]}],"historyId":"200"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/history?startHistoryId=120&historyTypes=messageAdded&maxResults=50"
status = 200
body = '{"history":[{"id":"130","messagesAdded":[{"message":{"id":"m41","labelIds":["INBOX"]}},{"message":{"id":"m42","labelIds":["INBOX"]}},{"message":{"id":"m43","labelIds":["INBOX"]}},{"message":{"id":"m44","labelIds":["INBOX"]}},{"message":{"id":"m45","labelIds":["INBOX"]}},{"message":{"id":"m46","labelIds":["INBOX"]}},{"message":{"id":"m47","labelIds":["INBOX"]}},{"message":{"id":"m48","labelIds":["INBOX"]}},{"message":{"id":"m49","labelIds":["INBOX"]}},{"message":{"id":"m50","labelIds":["INBOX"]}},{"message":{"id":"m51","labelIds":["INBOX"]}},{"message":{"id":"m52","labelIds":["INBOX"]}},{"message":{"id":"m53","labelIds":["INBOX"]}},{"message":{"id":"m54","labelIds":["INBOX"]}},{"message":{"id":"m55","labelIds":["INBOX"]}},{"message":{"id":"m56","labelIds":["INBOX"]}},{"message":{"id":"m57","labelIds":["INBOX"]}},{"message":{"id":"m58","labelIds":["INBOX"]}},{"message":{"id":"m59","labelIds":["INBOX"]}},{"message":{"id":"m60","labelIds":["INBOX"]}}]}],"historyId":"200"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/history?startHistoryId=200&historyTypes=messageAdded&maxResults=50"
status = 200
body = '{"historyId":"200"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m01?format=raw"
status = 200
body = '{"id":"m01","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTAxCgpNZXNzYWdlIG0wMS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m02?format=raw"
status = 200
body = '{"id":"m02","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTAyCgpNZXNzYWdlIG0wMi4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m03?format=raw"
status = 200
body = '{"id":"m03","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTAzCgpNZXNzYWdlIG0wMy4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m04?format=raw"
status = 200
body = '{"id":"m04","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTA0CgpNZXNzYWdlIG0wNC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m05?format=raw"
status = 200
body = '{"id":"m05","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTA1CgpNZXNzYWdlIG0wNS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m06?format=raw"
status = 200
body = '{"id":"m06","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTA2CgpNZXNzYWdlIG0wNi4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m07?format=raw"
status = 200
body = '{"id":"m07","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTA3CgpNZXNzYWdlIG0wNy4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m08?format=raw"
status = 200
body = '{"id":"m08","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTA4CgpNZXNzYWdlIG0wOC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m09?format=raw"
status = 200
body = '{"id":"m09","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTA5CgpNZXNzYWdlIG0wOS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m10?format=raw"
status = 200
body = '{"id":"m10","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTEwCgpNZXNzYWdlIG0xMC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m11?format=raw"
status = 200
body = '{"id":"m11","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTExCgpNZXNzYWdlIG0xMS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m12?format=raw"
status = 200
body = '{"id":"m12","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTEyCgpNZXNzYWdlIG0xMi4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m13?format=raw"
status = 200
body = '{"id":"m13","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTEzCgpNZXNzYWdlIG0xMy4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m14?format=raw"
status = 200
body = '{"id":"m14","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTE0CgpNZXNzYWdlIG0xNC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m15?format=raw"
status = 200
body = '{"id":"m15","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTE1CgpNZXNzYWdlIG0xNS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m16?format=raw"
status = 200
body = '{"id":"m16","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTE2CgpNZXNzYWdlIG0xNi4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m17?format=raw"
status = 200
body = '{"id":"m17","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTE3CgpNZXNzYWdlIG0xNy4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m18?format=raw"
status = 200
body = '{"id":"m18","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTE4CgpNZXNzYWdlIG0xOC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m19?format=raw"
status = 200
body = '{"id":"m19","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTE5CgpNZXNzYWdlIG0xOS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m20?format=raw"
status = 200
body = '{"id":"m20","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTIwCgpNZXNzYWdlIG0yMC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m21?format=raw"
status = 200
body = '{"id":"m21","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTIxCgpNZXNzYWdlIG0yMS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m22?format=raw"
status = 200
body = '{"id":"m22","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTIyCgpNZXNzYWdlIG0yMi4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m23?format=raw"
status = 200
body = '{"id":"m23","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTIzCgpNZXNzYWdlIG0yMy4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m24?format=raw"
status = 200
body = '{"id":"m24","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTI0CgpNZXNzYWdlIG0yNC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m25?format=raw"
status = 200
body = '{"id":"m25","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTI1CgpNZXNzYWdlIG0yNS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m26?format=raw"
status = 200
body = '{"id":"m26","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTI2CgpNZXNzYWdlIG0yNi4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m27?format=raw"
status = 200
body = '{"id":"m27","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTI3CgpNZXNzYWdlIG0yNy4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m28?format=raw"
status = 200
body = '{"id":"m28","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTI4CgpNZXNzYWdlIG0yOC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m29?format=raw"
status = 200
body = '{"id":"m29","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTI5CgpNZXNzYWdlIG0yOS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m30?format=raw"
status = 200
body = '{"id":"m30","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTMwCgpNZXNzYWdlIG0zMC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m31?format=raw"
status = 200
body = '{"id":"m31","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTMxCgpNZXNzYWdlIG0zMS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m32?format=raw"
status = 200
body = '{"id":"m32","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTMyCgpNZXNzYWdlIG0zMi4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m33?format=raw"
status = 200
body = '{"id":"m33","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTMzCgpNZXNzYWdlIG0zMy4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m34?format=raw"
status = 200
body = '{"id":"m34","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTM0CgpNZXNzYWdlIG0zNC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m35?format=raw"
status = 200
body = '{"id":"m35","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTM1CgpNZXNzYWdlIG0zNS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m36?format=raw"
status = 200
body = '{"id":"m36","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTM2CgpNZXNzYWdlIG0zNi4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m37?format=raw"
status = 200
body = '{"id":"m37","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTM3CgpNZXNzYWdlIG0zNy4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m38?format=raw"
status = 200
body = '{"id":"m38","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTM4CgpNZXNzYWdlIG0zOC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m39?format=raw"
status = 200
body = '{"id":"m39","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTM5CgpNZXNzYWdlIG0zOS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m40?format=raw"
status = 200
body = '{"id":"m40","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTQwCgpNZXNzYWdlIG00MC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m41?format=raw"
status = 200
body = '{"id":"m41","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTQxCgpNZXNzYWdlIG00MS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m42?format=raw"
status = 200
body = '{"id":"m42","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTQyCgpNZXNzYWdlIG00Mi4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m43?format=raw"
status = 200
body = '{"id":"m43","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTQzCgpNZXNzYWdlIG00My4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m44?format=raw"
status = 200
body = '{"id":"m44","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTQ0CgpNZXNzYWdlIG00NC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m45?format=raw"
status = 200
body = '{"id":"m45","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTQ1CgpNZXNzYWdlIG00NS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m46?format=raw"
status = 200
body = '{"id":"m46","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTQ2CgpNZXNzYWdlIG00Ni4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m47?format=raw"
status = 200
body = '{"id":"m47","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTQ3CgpNZXNzYWdlIG00Ny4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m48?format=raw"
status = 200
body = '{"id":"m48","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTQ4CgpNZXNzYWdlIG00OC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m49?format=raw"
status = 200
body = '{"id":"m49","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTQ5CgpNZXNzYWdlIG00OS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m50?format=raw"
status = 200
body = '{"id":"m50","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTUwCgpNZXNzYWdlIG01MC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m51?format=raw"
status = 200
body = '{"id":"m51","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTUxCgpNZXNzYWdlIG01MS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m52?format=raw"
status = 200
body = '{"id":"m52","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTUyCgpNZXNzYWdlIG01Mi4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m53?format=raw"
status = 200
body = '{"id":"m53","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTUzCgpNZXNzYWdlIG01My4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m54?format=raw"
status = 200
body = '{"id":"m54","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTU0CgpNZXNzYWdlIG01NC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m55?format=raw"
status = 200
body = '{"id":"m55","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTU1CgpNZXNzYWdlIG01NS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m56?format=raw"
status = 200
body = '{"id":"m56","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTU2CgpNZXNzYWdlIG01Ni4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m57?format=raw"
status = 200
body = '{"id":"m57","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTU3CgpNZXNzYWdlIG01Ny4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m58?format=raw"
status = 200
body = '{"id":"m58","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTU4CgpNZXNzYWdlIG01OC4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m59?format=raw"
status = 200
body = '{"id":"m59","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTU5CgpNZXNzYWdlIG01OS4K"}'

[[answers]]
url = "https://gmail.googleapis.com/gmail/v1/users/me/messages/m60?format=raw"
status = 200
body = '{"id":"m60","labelIds":["INBOX"],"raw":"RnJvbTogYm9AZXhhbXBsZS50ZXN0ClRvOiBhZGFAZXhhbXBsZS50ZXN0ClN1YmplY3Q6IE5vdGUgbTYwCgpNZXNzYWdlIG02MC4K"}'

# From nothing, the pull lists the mailbox and is then caught up with its history id.
[[steps]]
items = 1

# Three records of twenty: the first two fit in the window of 50, and the third would pass it.
[[steps]]
items = 40

# The next pull continues from the second record, takes the third, and is caught up.
[[steps]]
items = 20
