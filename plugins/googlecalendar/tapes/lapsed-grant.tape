# A grant Google refuses: the token endpoint answers invalid_grant, the host cannot sign in, and
# the sync fails before it has the calendar list. Every name here is made up.
fails = "could not sign in: invalid_grant"
at = "2026-11-30T09:00:00Z"
origins = ["https://oauth2.googleapis.com"]
headers = ["Accept"]

[[reach]]
origin = "https://www.googleapis.com"
paths = ["/calendar/v3/users/me/", "/calendar/v3/calendars/"]

[[grants]]
name = "PLUGIN_GOOGLE_GOOGLE"
purpose = ["read"]
parts = ["calendar"]
origin = "https://www.googleapis.com"
paths = ["/calendar/v3/users/me/", "/calendar/v3/calendars/"]

[grants.flow]
kind = "auth-code"
authorize = "https://accounts.google.com/o/oauth2/v2/auth"
token = "https://oauth2.googleapis.com/token"
client-id = "PLUGIN_GOOGLE_CLIENT_ID"
client-secret = "PLUGIN_GOOGLE_CLIENT_SECRET"

[grants.flow.extra]
access_type = "offline"
prompt = "consent"

[[grants.flow.parts]]
name = "calendar"
sentence = "its calendars (view and edit)"
# Every calendar read; events written only into a calendar the account owns.
scopes = [
  "https://www.googleapis.com/auth/calendar.readonly",
  "https://www.googleapis.com/auth/calendar.events.owned",
]

[credentials]
PLUGIN_GOOGLE_CLIENT_ID = "example-client-id"
PLUGIN_GOOGLE_CLIENT_SECRET = "example-client-secret"
PLUGIN_GOOGLE_GOOGLE = "calendar example-refresh-token"

[[answers]]
url = "https://oauth2.googleapis.com/token"
status = 400
body = '{"error":"invalid_grant"}'
