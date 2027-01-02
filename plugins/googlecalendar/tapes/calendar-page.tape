# One invented account with two calendars, Ada and Rota. Ada's is read over two pages of events: a
# recurring event's instance, a tentative one in another offset, and an all-day one, with one event
# that has no start left out. Rota's has one all-day event. Every name and address here is made up.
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
body = '{"items":[{"id":"ada@example.test","summary":"Ada","primary":true,"accessRole":"owner"},{"id":"rota@example.test","summary":"Rota","accessRole":"owner"}]}'

[[answers]]
url = "https://www.googleapis.com/calendar/v3/calendars/ada%40example%2Etest/events?singleEvents=true&orderBy=startTime&maxResults=250&fields=items%28id%2CiCalUID%2Cstatus%2Csummary%2Clocation%2Cstart%28date%2CdateTime%29%2Cend%28date%2CdateTime%29%2CoriginalStartTime%28date%2CdateTime%29%2Cattendees%28displayName%2Cself%2CresponseStatus%29%29%2CnextPageToken&timeMin=2026%2D11%2D22T00%3A00%3A00Z&timeMax=2027%2D03%2D01T00%3A00%3A00Z"
status = 200
body = '''{"items":[
    {"id":"choir_20261202T180000Z","iCalUID":"choir@example.test","status":"confirmed","summary":"Choir practice","location":"Village hall",
     "start":{"dateTime":"2026-12-02T18:00:00Z"},"end":{"dateTime":"2026-12-02T20:00:00Z"},
     "originalStartTime":{"dateTime":"2026-12-02T18:00:00Z"},
     "attendees":[{"displayName":"Bo"},{"email":"cy@example.test"}]},
    {"id":"dentist1","iCalUID":"dentist@example.test","status":"tentative","summary":"Dentist",
     "start":{"dateTime":"2026-12-03T10:00:00+00:00","timeZone":"Europe/London"},"end":{"dateTime":"2026-12-03T10:30:00+00:00"}}],
  "nextPageToken":"p2"}'''

[[answers]]
url = "https://www.googleapis.com/calendar/v3/calendars/ada%40example%2Etest/events?singleEvents=true&orderBy=startTime&maxResults=250&fields=items%28id%2CiCalUID%2Cstatus%2Csummary%2Clocation%2Cstart%28date%2CdateTime%29%2Cend%28date%2CdateTime%29%2CoriginalStartTime%28date%2CdateTime%29%2Cattendees%28displayName%2Cself%2CresponseStatus%29%29%2CnextPageToken&timeMin=2026%2D11%2D22T00%3A00%3A00Z&timeMax=2027%2D03%2D01T00%3A00%3A00Z&pageToken=p2"
status = 200
body = '''{"items":[
    {"id":"birthday1","iCalUID":"birthday@example.test","summary":"Ada's birthday","start":{"date":"2026-12-12"},"end":{"date":"2026-12-13"}},
    {"id":"nostart1","iCalUID":"nostart@example.test","summary":"No start"}]}'''

[[answers]]
url = "https://www.googleapis.com/calendar/v3/calendars/rota%40example%2Etest/events?singleEvents=true&orderBy=startTime&maxResults=250&fields=items%28id%2CiCalUID%2Cstatus%2Csummary%2Clocation%2Cstart%28date%2CdateTime%29%2Cend%28date%2CdateTime%29%2CoriginalStartTime%28date%2CdateTime%29%2Cattendees%28displayName%2Cself%2CresponseStatus%29%29%2CnextPageToken&timeMin=2026%2D11%2D22T00%3A00%3A00Z&timeMax=2027%2D03%2D01T00%3A00%3A00Z"
status = 200
body = '''{"items":[
    {"id":"bins1","iCalUID":"bins@example.test","summary":"Bins out","start":{"date":"2026-12-08"},"end":{"date":"2026-12-09"}}]}'''
