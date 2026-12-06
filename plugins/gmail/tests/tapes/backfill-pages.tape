# One invented mailbox listed newest first a page at a time, the first pull ending on a next page
# and the second ending caught up. A first pull that stops part-way has a second pull that learns
# more, which the idempotent law of core's `plugin check` refuses. Every name and address here
# is made up.

[[steps]]
note = "The first pull lists a page, reads each message as raw bytes, and keeps the next page."
ask = { routine = "2026-11-24" }
answers = [
  { path = "/gmail/v1/users/me/profile", status = 200, body = '{"emailAddress":"ada@example.test","historyId":"100"}' },
  { path = "/gmail/v1/users/me/messages?maxResults=50&q=after%3A2026%2F11%2F24", status = 200, body = '{"messages":[{"id":"a1","threadId":"t1"},{"id":"a2","threadId":"t2"},{"id":"a3","threadId":"t3"}],"nextPageToken":"page2"}' },
  { path = "/gmail/v1/users/me/messages/a1?format=raw", status = 200, body = '{"id":"a1","labelIds":["INBOX","UNREAD"]}', raw = "From: bo@example.test\nTo: ada@example.test\nSubject: Rota\n\nAre you on the early shift?\n" },
  { path = "/gmail/v1/users/me/messages/a2?format=raw", status = 200, body = '{"id":"a2","labelIds":["SENT"]}', raw = "From: ada@example.test\nTo: bo@example.test\nSubject: Re: Rota\n\nThen I will take the late one.\n" },
  { path = "/gmail/v1/users/me/messages/a3?format=raw", status = 404, body = '{"error":{"code":404}}' },
]
takes = [
  { leaf = "INBOX", seen = "unseen", raw = "From: bo@example.test\nTo: ada@example.test\nSubject: Rota\n\nAre you on the early shift?\n" },
  { leaf = "Sent", seen = "seen", raw = "From: ada@example.test\nTo: bo@example.test\nSubject: Re: Rota\n\nThen I will take the late one.\n" },
]
searched = ["message a3: gone before it was read", "2 taken"]
cursor = { state = "backfill", history = "100", page = "page2" }

[[steps]]
note = "The next pull reads the next page with the history id it began with, and is then caught up."
ask = { routine = "2026-11-24" }
answers = [
  { path = "/gmail/v1/users/me/messages?maxResults=50&q=after%3A2026%2F11%2F24&pageToken=page2", status = 200, body = '{"messages":[{"id":"a4","threadId":"t4"}]}' },
  { path = "/gmail/v1/users/me/messages/a4?format=raw", status = 200, body = '{"id":"a4","labelIds":["CATEGORY_UPDATES"]}', raw = "From: shop@example.test\nTo: ada@example.test\nSubject: Your order\n\nIt has shipped.\n" },
]
takes = [
  { leaf = "All Mail", seen = "seen", raw = "From: shop@example.test\nTo: ada@example.test\nSubject: Your order\n\nIt has shipped.\n" },
]
searched = ["1 taken"]
cursor = { state = "caught", history = "100" }
