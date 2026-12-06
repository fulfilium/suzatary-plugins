# One invented mailbox followed through its history from id 150: a page that adds more than a
# window, taken in two pulls. core's tape cannot set the window a pull may take. Every name and
# address here is made up.

from = { state = "caught", history = "150" }

[[steps]]
note = "A page that adds more than the window takes whole records up to it, and the cursor stops at the last record taken."
ask = { routine = "2026-11-24" }
window = 2
answers = [
  { path = "/gmail/v1/users/me/history?startHistoryId=150&historyTypes=messageAdded&maxResults=2", status = 200, body = '''{"history":[
    {"id":"160","messagesAdded":[{"message":{"id":"c1","labelIds":["INBOX"]}},{"message":{"id":"c2","labelIds":["INBOX"]}}]},
    {"id":"170","messagesAdded":[{"message":{"id":"c3","labelIds":["INBOX"]}}]},
    {"id":"180","messagesAdded":[{"message":{"id":"c4","labelIds":["INBOX"]}}]}],
    "historyId":"200"}''' },
  { path = "/gmail/v1/users/me/messages/c1?format=raw", status = 200, body = '{"id":"c1","labelIds":["INBOX"]}', raw = "From: bo@example.test\nTo: ada@example.test\nSubject: One\n\nFirst.\n" },
  { path = "/gmail/v1/users/me/messages/c2?format=raw", status = 200, body = '{"id":"c2","labelIds":["INBOX"]}', raw = "From: bo@example.test\nTo: ada@example.test\nSubject: Two\n\nSecond.\n" },
]
takes = [
  { leaf = "INBOX", seen = "seen", raw = "From: bo@example.test\nTo: ada@example.test\nSubject: One\n\nFirst.\n" },
  { leaf = "INBOX", seen = "seen", raw = "From: bo@example.test\nTo: ada@example.test\nSubject: Two\n\nSecond.\n" },
]
searched = ["history from 150: 1 records, 2 more on the page", "2 taken"]
cursor = { state = "caught", history = "160" }

[[steps]]
note = "The next pull continues from that record and takes the rest; the page was the last, so the cursor moves to the mailbox's own history id."
ask = { routine = "2026-11-24" }
window = 2
answers = [
  { path = "/gmail/v1/users/me/history?startHistoryId=160&historyTypes=messageAdded&maxResults=2", status = 200, body = '''{"history":[
    {"id":"170","messagesAdded":[{"message":{"id":"c3","labelIds":["INBOX"]}}]},
    {"id":"180","messagesAdded":[{"message":{"id":"c4","labelIds":["INBOX"]}}]}],
    "historyId":"200"}''' },
  { path = "/gmail/v1/users/me/messages/c3?format=raw", status = 200, body = '{"id":"c3","labelIds":["INBOX"]}', raw = "From: bo@example.test\nTo: ada@example.test\nSubject: Three\n\nThird.\n" },
  { path = "/gmail/v1/users/me/messages/c4?format=raw", status = 200, body = '{"id":"c4","labelIds":["INBOX"]}', raw = "From: bo@example.test\nTo: ada@example.test\nSubject: Four\n\nFourth.\n" },
]
takes = [
  { leaf = "INBOX", seen = "seen", raw = "From: bo@example.test\nTo: ada@example.test\nSubject: Three\n\nThird.\n" },
  { leaf = "INBOX", seen = "seen", raw = "From: bo@example.test\nTo: ada@example.test\nSubject: Four\n\nFourth.\n" },
]
searched = ["history from 160: 2 records", "2 taken"]
cursor = { state = "caught", history = "200" }
