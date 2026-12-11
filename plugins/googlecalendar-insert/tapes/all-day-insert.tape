# One all-day event with no place and no guests: the span's two days become `date`s, the end
# the day after the last. Every name here is made up.
at = "2026-10-01T09:00:00Z"
origins = ["https://oauth2.googleapis.com"]
headers = ["Content-Type"]

[[reach]]
origin = "https://www.googleapis.com"
paths = ["/calendar/v3/calendars/"]

[[grants]]
name = "PLUGIN_GMAIL_GOOGLE"
purpose = ["send"]
parts = ["calendar"]
origin = "https://www.googleapis.com"
paths = ["/calendar/v3/calendars/"]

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
name = "calendar"
sentence = "its calendars (view and edit)"
scopes = [
  "https://www.googleapis.com/auth/calendar.readonly",
  "https://www.googleapis.com/auth/calendar.events.owned",
]

[credentials]
PLUGIN_GMAIL_CLIENT_ID = "example-client-id"
PLUGIN_GMAIL_CLIENT_SECRET = "example-client-secret"
PLUGIN_GMAIL_GOOGLE = "calendar example-refresh-token"

[sink]
object = "Inserted(event='ev-ada-2', at=datetime(2026, 10, 1, 9, 0, 0), actor='suzatary', title='Retreat', when='2026-10-09/2026-10-11', place='', attendees=())"

[[sink.sends]]
method = "post"
url = "https://www.googleapis.com/calendar/v3/calendars/primary/events"
grant = "PLUGIN_GMAIL_GOOGLE"
body = '{"end":{"date":"2026-10-11"},"id":"ev-ada-2","start":{"date":"2026-10-09"},"summary":"Retreat"}'

[sink.sends.headers]
Content-Type = "application/json"

[[answers]]
url = "https://oauth2.googleapis.com/token"
status = 200
body = '{"access_token":"example-access-token","token_type":"Bearer","expires_in":3600}'

[[answers]]
url = "https://www.googleapis.com/calendar/v3/calendars/primary/events"
status = 200
body = '{}'
