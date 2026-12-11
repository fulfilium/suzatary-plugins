# One timed event with a place and no guests: one insert, keyed by the event, with no
# conference and no invitation. Every name here is made up.
at = "2026-10-01T09:00:00Z"
origins = ["https://login.example.test"]
credentials = { PLUGIN_GMAIL_GOOGLE = "refresh-token" }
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

[sink]
object = "Inserted(event='ev-ada-1', at=datetime(2026, 10, 1, 9, 0, 0), actor='suzatary', title='Standup', when='2026-10-05T13:00:00Z/2026-10-05T13:30:00Z', place='Room 1', attendees=())"

[[sink.sends]]
method = "post"
url = "https://www.googleapis.com/calendar/v3/calendars/primary/events"
grant = "PLUGIN_GMAIL_GOOGLE"
body = '{"end":{"dateTime":"2026-10-05T13:30:00Z"},"id":"ev-ada-1","location":"Room 1","start":{"dateTime":"2026-10-05T13:00:00Z"},"summary":"Standup"}'

[sink.sends.headers]
Content-Type = "application/json"

[[answers]]
url = "https://login.example.test/token"
status = 200
body = '{"access_token":"example-access-token","token_type":"Bearer","expires_in":3600}'

[[answers]]
url = "https://www.googleapis.com/calendar/v3/calendars/primary/events"
status = 200
body = '{}'
