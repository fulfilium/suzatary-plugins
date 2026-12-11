# One all-day event with no place and no guests: `isAllDay`, and the span's two days at
# midnight, the end the day after the last. Every name here is made up.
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
object = "Inserted(event='ev-ada-2', at=datetime(2026, 10, 1, 9, 0, 0), actor='suzatary', title='Retreat', when='2026-10-09/2026-10-11', place='', attendees=())"

[[sink.sends]]
method = "post"
url = "https://graph.microsoft.com/v1.0/me/calendar/events"
grant = "PLUGIN_MICROSOFT_CALENDAR"
body = '{"end":{"dateTime":"2026-10-11T00:00:00","timeZone":"UTC"},"isAllDay":true,"start":{"dateTime":"2026-10-09T00:00:00","timeZone":"UTC"},"subject":"Retreat","transactionId":"ev-ada-2"}'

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
