# One invented account that lists its own calendar and one that Bo shared with it. Only the own
# calendar is read: Bo's calendar has an answer here, and the one item the sync learns is Ada's. Every
# name and address here is made up.
at = "2026-11-30T09:00:00Z"
origins = ["https://oauth2.googleapis.com"]
headers = ["Accept"]

[[reach]]
origin = "https://www.googleapis.com"
paths = ["/calendar/v3/users/me/", "/calendar/v3/calendars/"]

[[grants]]
name = "PLUGIN_GOOGLECALENDAR_ACCOUNT"
purpose = ["read"]
parts = ["calendar"]
origin = "https://www.googleapis.com"
paths = ["/calendar/v3/users/me/", "/calendar/v3/calendars/"]

[grants.flow]
kind = "auth-code"
authorize = "https://accounts.google.com/o/oauth2/v2/auth"
token = "https://oauth2.googleapis.com/token"
client-id = "PLUGIN_GOOGLECALENDAR_CLIENT_ID"
client-secret = "PLUGIN_GOOGLECALENDAR_CLIENT_SECRET"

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
PLUGIN_GOOGLECALENDAR_CLIENT_ID = "example-client-id"
PLUGIN_GOOGLECALENDAR_CLIENT_SECRET = "example-client-secret"
PLUGIN_GOOGLECALENDAR_ACCOUNT = "calendar example-refresh-token"

[[answers]]
url = "https://oauth2.googleapis.com/token"
status = 200
body = '{"access_token":"example-access-token","token_type":"Bearer","expires_in":3600}'

[[answers]]
url = "https://www.googleapis.com/calendar/v3/users/me/calendarList?minAccessRole=reader&maxResults=250"
status = 200
body = '{"items":[{"id":"ada@example.test","summary":"Ada","primary":true,"accessRole":"owner"},{"id":"bo@example.test","summary":"Bo","accessRole":"reader"}]}'

[[answers]]
url = "https://www.googleapis.com/calendar/v3/calendars/ada%40example%2Etest/events?singleEvents=true&orderBy=startTime&maxResults=250&fields=items%28id%2CiCalUID%2Cstatus%2Csummary%2Clocation%2Cstart%28date%2CdateTime%29%2Cend%28date%2CdateTime%29%2CoriginalStartTime%28date%2CdateTime%29%2Cattendees%28displayName%2Cself%2CresponseStatus%29%29%2CnextPageToken&timeMin=2026%2D11%2D22T00%3A00%3A00Z&timeMax=2027%2D03%2D01T00%3A00%3A00Z"
status = 200
body = '{"items":[{"id":"lunch","iCalUID":"lunch@example.test","summary":"Lunch","start":{"date":"2026-12-04"},"end":{"date":"2026-12-05"}}]}'

[[answers]]
url = "https://www.googleapis.com/calendar/v3/calendars/bo%40example%2Etest/events?singleEvents=true&orderBy=startTime&maxResults=250&fields=items%28id%2CiCalUID%2Cstatus%2Csummary%2Clocation%2Cstart%28date%2CdateTime%29%2Cend%28date%2CdateTime%29%2CoriginalStartTime%28date%2CdateTime%29%2Cattendees%28displayName%2Cself%2CresponseStatus%29%29%2CnextPageToken&timeMin=2026%2D11%2D22T00%3A00%3A00Z&timeMax=2027%2D03%2D01T00%3A00%3A00Z"
status = 200
body = '{"items":[{"id":"leave","iCalUID":"leave@example.test","summary":"Bo on leave","start":{"date":"2026-12-07"},"end":{"date":"2026-12-08"}}]}'

# Bo's leave is not read.
[[steps]]
items = 1
