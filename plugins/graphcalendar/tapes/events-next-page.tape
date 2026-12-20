# A calendar read over two pages: the first ends in a link to the next, which is on Graph, and the
# reader follows it as it is. Every name and address here is made up.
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
body = '''{"value":[{"id":"AAMkAdaExample=","owner":{"name":"Ada","address":"ada@example.test"},"isDefaultCalendar":true}]}'''

[[answers]]
url = "https://graph.microsoft.com/v1.0/me/calendars/AAMkAdaExample%3D/calendarView?startDateTime=2026%2D11%2D22T00%3A00%3A00Z&endDateTime=2027%2D03%2D01T00%3A00%3A00Z&$top=250&$select=id,iCalUId,transactionId,subject,location,start,end,isAllDay,isCancelled,showAs,responseStatus,originalStart,attendees"
status = 200
body = '''{"value":[{"id":"choir_1","iCalUId":"choir@example.test","subject":"Choir practice","type":"occurrence","isAllDay":false,"isCancelled":false,"showAs":"busy","location":{"displayName":"Village hall"},"originalStart":"2026-12-02T18:00:00Z","attendees":[{"emailAddress":{"name":"Bo","address":"bo@example.test"}},{"emailAddress":{"name":"cy@example.test","address":"cy@example.test"}}],"start":{"dateTime":"2026-12-02T18:00:00.0000000","timeZone":"UTC"},"end":{"dateTime":"2026-12-02T20:00:00.0000000","timeZone":"UTC"}},
  {"id":"dentist1","iCalUId":"dentist@example.test","subject":"Dentist","isAllDay":false,"showAs":"tentative","start":{"dateTime":"2026-12-03T10:00:00.0000000","timeZone":"UTC"},"end":{"dateTime":"2026-12-03T10:30:00.0000000","timeZone":"UTC"}}],
 "@odata.nextLink":"https://graph.microsoft.com/v1.0/me/calendars/AAMkAdaExample%3D/calendarView?startDateTime=2026%2D11%2D22T00%3A00%3A00Z&endDateTime=2027%2D03%2D01T00%3A00%3A00Z&$top=250&$select=id,iCalUId,transactionId,subject,location,start,end,isAllDay,isCancelled,showAs,responseStatus,originalStart,attendees&$skiptoken=p2"}'''

[[answers]]
url = "https://graph.microsoft.com/v1.0/me/calendars/AAMkAdaExample%3D/calendarView?startDateTime=2026%2D11%2D22T00%3A00%3A00Z&endDateTime=2027%2D03%2D01T00%3A00%3A00Z&$top=250&$select=id,iCalUId,transactionId,subject,location,start,end,isAllDay,isCancelled,showAs,responseStatus,originalStart,attendees&$skiptoken=p2"
status = 200
body = '''{"value":[{"id":"birthday1","iCalUId":"birthday@example.test","subject":"Ada's birthday","isAllDay":true,"showAs":"free","start":{"dateTime":"2026-12-12T00:00:00.0000000","timeZone":"UTC"},"end":{"dateTime":"2026-12-13T00:00:00.0000000","timeZone":"UTC"}}]}'''
