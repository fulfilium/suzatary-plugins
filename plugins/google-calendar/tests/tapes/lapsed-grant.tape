# A grant that has lapsed: the host cannot sign in and refuses the request in its own words, or
# Google refuses the token, and the sync fails without the calendar list. core's tape cannot have
# the host refuse a grant, and cannot make a run fail. Every name here is made up.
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
