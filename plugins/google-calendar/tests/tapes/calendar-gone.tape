# One invented account with one calendar, read over two pages of events: a recurring event's
# instance, a tentative one in another offset, and an all-day one, with one event that has no
# start left out. The second sync finds one event gone from the window, which core's tape cannot
# show: it answers a request the same way in every run. Every name and address
# here is made up.
at = "2026-11-30T09:00:00Z"

[[steps]]
note = "The first sync lists the calendars, reads both pages and learns each occurrence once."
answers = [
  { path = "/calendar/v3/users/me/calendarList?minAccessRole=reader&maxResults=250", status = 200, body = '{"items":[{"id":"ada@example.test","summary":"Ada"}]}' },
  { path = "/calendar/v3/calendars/ada%40example%2Etest/events?singleEvents=true&orderBy=startTime&maxResults=250&timeMin=2026%2D11%2D22T00%3A00%3A00Z&timeMax=2027%2D01%2D30T00%3A00%3A00Z", status = 200, body = '''{"items":[
    {"id":"choir_20261202T180000Z","iCalUID":"choir@example.test","status":"confirmed","summary":"Choir practice","location":"Village hall",
     "start":{"dateTime":"2026-12-02T18:00:00Z"},"end":{"dateTime":"2026-12-02T20:00:00Z"},
     "originalStartTime":{"dateTime":"2026-12-02T18:00:00Z"},
     "attendees":[{"displayName":"Bo"},{"email":"cy@example.test"}]},
    {"id":"dentist1","iCalUID":"dentist@example.test","status":"tentative","summary":"Dentist",
     "start":{"dateTime":"2026-12-03T10:00:00+00:00","timeZone":"Europe/London"},"end":{"dateTime":"2026-12-03T10:30:00+00:00"}}],
  "nextPageToken":"p2"}''' },
  { path = "/calendar/v3/calendars/ada%40example%2Etest/events?singleEvents=true&orderBy=startTime&maxResults=250&timeMin=2026%2D11%2D22T00%3A00%3A00Z&timeMax=2027%2D01%2D30T00%3A00%3A00Z&pageToken=p2", status = 200, body = '''{"items":[
    {"id":"birthday1","iCalUID":"birthday@example.test","summary":"Ada's birthday","start":{"date":"2026-12-12"},"end":{"date":"2026-12-13"}},
    {"id":"nostart1","iCalUID":"nostart@example.test","summary":"No start"}]}''' },
]
learned = [
  "Ada's birthday 2026-12-12/2026-12-13 confirmed",
  "Choir practice 2026-12-02T18:00:00Z/2026-12-02T20:00:00Z confirmed",
  "Dentist 2026-12-03T10:00:00Z/2026-12-03T10:30:00Z tentative",
]

[[steps]]
note = "The next sync learns only what changed: the dentist is gone from the calendar, so it is cancelled once."
answers = [
  { path = "/calendar/v3/users/me/calendarList?minAccessRole=reader&maxResults=250", status = 200, body = '{"items":[{"id":"ada@example.test","summary":"Ada"}]}' },
  { path = "/calendar/v3/calendars/ada%40example%2Etest/events?singleEvents=true&orderBy=startTime&maxResults=250&timeMin=2026%2D11%2D22T00%3A00%3A00Z&timeMax=2027%2D01%2D30T00%3A00%3A00Z", status = 200, body = '''{"items":[
    {"id":"choir_20261202T180000Z","iCalUID":"choir@example.test","status":"confirmed","summary":"Choir practice","location":"Village hall",
     "start":{"dateTime":"2026-12-02T18:00:00Z"},"end":{"dateTime":"2026-12-02T20:00:00Z"},
     "originalStartTime":{"dateTime":"2026-12-02T18:00:00Z"},
     "attendees":[{"displayName":"Bo"},{"email":"cy@example.test"}]}],
  "nextPageToken":"p2"}''' },
  { path = "/calendar/v3/calendars/ada%40example%2Etest/events?singleEvents=true&orderBy=startTime&maxResults=250&timeMin=2026%2D11%2D22T00%3A00%3A00Z&timeMax=2027%2D01%2D30T00%3A00%3A00Z&pageToken=p2", status = 200, body = '''{"items":[
    {"id":"birthday1","iCalUID":"birthday@example.test","summary":"Ada's birthday","start":{"date":"2026-12-12"},"end":{"date":"2026-12-13"}},
    {"id":"nostart1","iCalUID":"nostart@example.test","summary":"No start"}]}''' },
]
learned = ["Dentist 2026-12-03T10:00:00Z/2026-12-03T10:30:00Z cancelled"]
