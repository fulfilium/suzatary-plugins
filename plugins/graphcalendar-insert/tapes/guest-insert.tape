# One timed event with a guest: the body holds the guest as a required attendee. Every name
# here is made up.
at = "2026-10-01T09:00:00Z"
origins = ["https://login.microsoftonline.com"]
headers = ["Content-Type"]

[[reach]]
origin = "https://graph.microsoft.com"
paths = ["/v1.0/me/"]

[[grants]]
name = "PLUGIN_MICROSOFT_CALENDAR"
purpose = ["send"]
origin = "https://graph.microsoft.com"
paths = ["/v1.0/me/"]

[grants.flow]
kind = "device-code"
device = "https://login.microsoftonline.com/organizations/oauth2/v2.0/devicecode"
token = "https://login.microsoftonline.com/organizations/oauth2/v2.0/token"
client-id = "example-client-id"
scope = "https://graph.microsoft.com/Calendars.ReadWrite offline_access"

[credentials]
PLUGIN_MICROSOFT_CALENDAR = "example-refresh-token"

[sink]
object = "Inserted(event='ev-ada-3', at=datetime(2026, 10, 1, 9, 0, 0), actor='suzatary', title='Standup', when='2026-10-05T13:00:00Z/2026-10-05T13:30:00Z', place='Room 1', attendees=('ada@example.test',))"

[[sink.sends]]
method = "post"
url = "https://graph.microsoft.com/v1.0/me/calendar/events"
grant = "PLUGIN_MICROSOFT_CALENDAR"
body = '{"attendees":[{"emailAddress":{"address":"ada@example.test"},"type":"required"}],"end":{"dateTime":"2026-10-05T13:30:00","timeZone":"UTC"},"isAllDay":false,"location":{"displayName":"Room 1"},"start":{"dateTime":"2026-10-05T13:00:00","timeZone":"UTC"},"subject":"Standup","transactionId":"ev-ada-3"}'

[sink.sends.headers]
Content-Type = "application/json"

[[answers]]
url = "https://login.microsoftonline.com/organizations/oauth2/v2.0/token"
status = 200
body = '{"access_token":"example-access-token","refresh_token":"example-rotated-token","token_type":"Bearer","expires_in":3600}'

[[answers]]
url = "https://graph.microsoft.com/v1.0/me/calendar/events"
status = 201
body = '{}'
