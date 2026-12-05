# A grant that has lapsed: the host cannot sign in and refuses the request in its own words, or
# Google refuses the token. Without the calendar list the sync fails; with it, a calendar whose
# events are refused is left as the cursor had it. Every name here is made up.
at = "2026-11-30T09:00:00Z"

[[steps]]
note = "The host's refusal, which names the grant and never a token, ends the sync."
answers = [
  { path = "/calendar/v3/users/me/calendarList?minAccessRole=reader&maxResults=250", refused = "the grant google has lapsed: sign in again" },
]
fails = "the grant google has lapsed: sign in again"

[[steps]]
note = "Google's own 401 for the calendar list ends the sync too."
answers = [
  { path = "/calendar/v3/users/me/calendarList?minAccessRole=reader&maxResults=250", status = 401, body = '{"error":{"code":401}}' },
]
fails = "Google answered 401"

[[steps]]
note = "A refused calendar learns nothing and the sync goes on."
answers = [
  { path = "/calendar/v3/users/me/calendarList?minAccessRole=reader&maxResults=250", status = 200, body = '{"items":[{"id":"ada@example.test","summary":"Ada"}]}' },
  { path = "/calendar/v3/calendars/ada%40example%2Etest/events?singleEvents=true&orderBy=startTime&maxResults=250&timeMin=2026%2D11%2D22T00%3A00%3A00Z&timeMax=2027%2D01%2D30T00%3A00%3A00Z", status = 401, body = '{"error":{"code":401}}' },
]
learned = []
