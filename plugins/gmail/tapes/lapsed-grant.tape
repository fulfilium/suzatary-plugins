# A grant that has lapsed: the host cannot sign in, and refuses the request in its own words, or
# Google refuses the token. Either way the pull fails and the cursor stays as it was. Every name
# here is made up.

from = { state = "caught", history = "100" }

[[steps]]
note = "The host's refusal, which names the grant and never a token, ends the pull."
ask = { routine = "2026-11-24" }
answers = [
  { path = "/gmail/v1/users/me/history?startHistoryId=100&historyTypes=messageAdded&maxResults=50", refused = "the grant google has lapsed: sign in again" },
]
fails = "following the history: the grant google has lapsed: sign in again"

[[steps]]
note = "Google's own 401 ends the pull too."
ask = { routine = "2026-11-24" }
answers = [
  { path = "/gmail/v1/users/me/history?startHistoryId=100&historyTypes=messageAdded&maxResults=50", status = 401, body = '{"error":{"code":401}}' },
]
fails = "following the history: Google answered 401"
