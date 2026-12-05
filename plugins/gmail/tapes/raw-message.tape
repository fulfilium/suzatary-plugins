# One invented mailbox read three ways: the first routine pull, which lists it newest first a page
# at a time and ends caught up with the history the mailbox had when it began; a search of older
# mail; and the spam sweep. Every name and address here is made up.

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

[[steps]]
note = "A search of older mail takes the newest matches, lands them as read and leaves the cursor."
ask = { older = [{ sender = "bo@example.test" }, { subject = "Rota" }] }
answers = [
  { path = "/gmail/v1/users/me/messages?maxResults=50&q=from%3A%22bo%40example%2Etest%22%20subject%3A%22Rota%22", status = 200, body = '{"messages":[{"id":"a1","threadId":"t1"}]}' },
  { path = "/gmail/v1/users/me/messages/a1?format=raw", status = 200, body = '{"id":"a1","labelIds":["INBOX","UNREAD"]}', raw = "From: bo@example.test\nTo: ada@example.test\nSubject: Rota\n\nAre you on the early shift?\n" },
]
takes = [
  { leaf = "INBOX", seen = "seen", raw = "From: bo@example.test\nTo: ada@example.test\nSubject: Rota\n\nAre you on the early shift?\n" },
]
searched = ["1 taken"]
cursor = { state = "caught", history = "100" }

[[steps]]
note = "The spam sweep lists the spam label, and lands a message in the junk folder."
ask = "junk"
answers = [
  { path = "/gmail/v1/users/me/messages?maxResults=50&labelIds=SPAM&includeSpamTrash=true", status = 200, body = '{"messages":[{"id":"s1","threadId":"t9"}]}' },
  { path = "/gmail/v1/users/me/messages/s1?format=raw", status = 200, body = '{"id":"s1","labelIds":["SPAM","UNREAD"]}', raw = "From: win@example.test\nTo: ada@example.test\nSubject: You have won\n\nClaim your prize.\n" },
]
takes = [
  { leaf = "Junk", seen = "seen", raw = "From: win@example.test\nTo: ada@example.test\nSubject: You have won\n\nClaim your prize.\n" },
]
searched = ["1 taken"]
cursor = { state = "caught", history = "100" }
