# One invented account with two calendars, the first read in one page of events: an occurrence of a series, a
# tentative event, an all-day event and a cancelled one, with an event that has no start left out. The second calendar, "Rota", has one all-day event.
# Graph's times arrive in UTC without an offset, and its calendar list is one page. Every name and
# address here is made up.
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
body = '''{"value":[{"id":"AAMkAdaExample=","owner":{"name":"Ada","address":"ada@example.test"},"name":"Ada","isDefaultCalendar":true},{"id":"AAMkRotaExample=","owner":{"name":"Ada","address":"ada@example.test"},"name":"Rota"}]}'''

[[answers]]
url = "https://graph.microsoft.com/v1.0/me/calendars/AAMkAdaExample%3D/calendarView?startDateTime=2026%2D11%2D22T00%3A00%3A00Z&endDateTime=2027%2D03%2D01T00%3A00%3A00Z&$top=250&$select=id,iCalUId,transactionId,subject,location,start,end,isAllDay,isCancelled,showAs,responseStatus,originalStart,attendees"
status = 200
body = '''{"value":[{"id":"choir_1","iCalUId":"choir@example.test","subject":"Choir practice","type":"occurrence","isAllDay":false,"isCancelled":false,"showAs":"busy","location":{"displayName":"Village hall"},"originalStart":"2026-12-02T18:00:00Z","attendees":[{"emailAddress":{"name":"Bo","address":"bo@example.test"}},{"emailAddress":{"name":"cy@example.test","address":"cy@example.test"}}],"start":{"dateTime":"2026-12-02T18:00:00.0000000","timeZone":"UTC"},"end":{"dateTime":"2026-12-02T20:00:00.0000000","timeZone":"UTC"}},
  {"id":"dentist1","iCalUId":"dentist@example.test","subject":"Dentist","isAllDay":false,"showAs":"tentative","start":{"dateTime":"2026-12-03T10:00:00.0000000","timeZone":"UTC"},"end":{"dateTime":"2026-12-03T10:30:00.0000000","timeZone":"UTC"}},
  {"id":"birthday1","iCalUId":"birthday@example.test","subject":"Ada's birthday","isAllDay":true,"showAs":"free","start":{"dateTime":"2026-12-12T00:00:00.0000000","timeZone":"UTC"},"end":{"dateTime":"2026-12-13T00:00:00.0000000","timeZone":"UTC"}},
  {"id":"bake1","iCalUId":"bake@example.test","subject":"Bake sale","isAllDay":false,"isCancelled":true,"showAs":"tentative","start":{"dateTime":"2026-12-05T09:00:00.0000000","timeZone":"UTC"},"end":{"dateTime":"2026-12-05T11:00:00.0000000","timeZone":"UTC"}},
  {"id":"quiz1","iCalUId":"quiz@example.test","subject":"Quiz night","isAllDay":false,"showAs":"busy","responseStatus":{"response":"tentativelyAccepted"},"start":{"dateTime":"2026-12-06T19:00:00.0000000","timeZone":"UTC"},"end":{"dateTime":"2026-12-06T21:00:00.0000000","timeZone":"UTC"}},
  {"id":"nostart1","iCalUId":"nostart@example.test","subject":"No start"}]}'''

[[answers]]
url = "https://graph.microsoft.com/v1.0/me/calendars/AAMkRotaExample%3D/calendarView?startDateTime=2026%2D11%2D22T00%3A00%3A00Z&endDateTime=2027%2D03%2D01T00%3A00%3A00Z&$top=250&$select=id,iCalUId,transactionId,subject,location,start,end,isAllDay,isCancelled,showAs,responseStatus,originalStart,attendees"
status = 200
body = '''{"value":[{"id":"bins1","iCalUId":"bins@example.test","subject":"Bins out","isAllDay":true,"showAs":"free","start":{"dateTime":"2026-12-08T00:00:00.0000000","timeZone":"UTC"},"end":{"dateTime":"2026-12-09T00:00:00.0000000","timeZone":"UTC"}}]}'''
