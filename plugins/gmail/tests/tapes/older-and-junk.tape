# One invented mailbox pulled for older mail and for spam from a first pull's cursor: each takes
# its messages and leaves the cursor as it was. core's tape checks that the asks run, not what
# they take, say or leave. Every name and address here is made up.

from = { state = "caught", history = "100" }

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
