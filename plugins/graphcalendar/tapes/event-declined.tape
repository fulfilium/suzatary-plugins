# One invented account with one calendar of two events: one the account declined, which is left out,
# and one it has not answered, which is read. Every name and address here is made up.
at = "2026-11-30T09:00:00Z"
origins = ["https://login.microsoftonline.com"]
headers = ["Accept", "Prefer"]

[[reach]]
origin = "https://graph.microsoft.com"
paths = ["/v1.0/me/"]

[[grants]]
name = "PLUGIN_MICROSOFT_CALENDAR"
purpose = ["read"]
origin = "https://graph.microsoft.com"
paths = ["/v1.0/me/"]

[grants.flow]
kind = "device-code"
device = "https://login.microsoftonline.com/organizations/oauth2/v2.0/devicecode"
token = "https://login.microsoftonline.com/organizations/oauth2/v2.0/token"
client-id = "example-client-id"
scope = "https://graph.microsoft.com/Calendars.Read offline_access"

[credentials]
PLUGIN_MICROSOFT_CALENDAR = "example-refresh-token"

[[answers]]
url = "https://login.microsoftonline.com/organizations/oauth2/v2.0/token"
status = 200
body = '{"access_token":"example-access-token","refresh_token":"example-rotated-token","token_type":"Bearer","expires_in":3600}'

[[answers]]
url = "https://graph.microsoft.com/v1.0/me/calendars?$select=id,name,owner,isDefaultCalendar&$top=100"
status = 200
body = '{"value":[{"id":"AAMkAdaExample=","owner":{"name":"Ada","address":"ada@example.test"},"isDefaultCalendar":true}]}'

[[answers]]
url = "https://graph.microsoft.com/v1.0/me/calendars/AAMkAdaExample%3D/calendarView?startDateTime=2026%2D11%2D22T00%3A00%3A00Z&endDateTime=2027%2D03%2D01T00%3A00%3A00Z&$top=250&$select=id,iCalUId,transactionId,subject,location,start,end,isAllDay,isCancelled,showAs,responseStatus,originalStart,attendees"
status = 200
body = '''{"value":[{"id":"quiz","iCalUId":"quiz@example.test","subject":"Quiz night","isAllDay":false,"responseStatus":{"response":"declined"},"start":{"dateTime":"2026-12-04T12:00:00.0000000","timeZone":"UTC"},"end":{"dateTime":"2026-12-04T13:00:00.0000000","timeZone":"UTC"}},
  {"id":"choir","iCalUId":"choir@example.test","subject":"Choir practice","isAllDay":false,"responseStatus":{"response":"notResponded"},"start":{"dateTime":"2026-12-05T12:00:00.0000000","timeZone":"UTC"},"end":{"dateTime":"2026-12-05T13:00:00.0000000","timeZone":"UTC"}}]}'''

# The declined quiz is left out.
[[steps]]
items = 1
