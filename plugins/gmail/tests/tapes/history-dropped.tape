# A history id Gmail no longer keeps starts the listing again; core's tape checks the count only,
# not what is said or the cursor. Every name here is made up.

from = { state = "caught", history = "200" }

[[steps]]
note = "A history id Gmail has dropped starts the listing again."
ask = { routine = "2026-11-24" }
answers = [
  { path = "/gmail/v1/users/me/history?startHistoryId=200&historyTypes=messageAdded&maxResults=50", status = 404, body = '{"error":{"code":404}}' },
]
takes = []
searched = ["history 200 is older than Gmail keeps: starting again", "0 taken"]
cursor = { state = "fresh" }
