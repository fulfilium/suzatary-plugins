# One invented mailbox followed through its history from id 100: a page with more behind it
# (spam and a repeated add left out), the last page, a page that adds more than a window, taken
# in two pulls, and a history id Gmail no longer keeps.
# Every name and address here is made up.

from = { state = "caught", history = "100" }

[[steps]]
note = "A page of records gives each added message once, leaves out spam, and stops at its last record."
ask = { routine = "2026-11-24" }
answers = [
  { path = "/gmail/v1/users/me/history?startHistoryId=100&historyTypes=messageAdded&maxResults=50", status = 200, body = '''{"history":[
    {"id":"110","messagesAdded":[{"message":{"id":"b1","labelIds":["INBOX","UNREAD"]}}]},
    {"id":"115","messagesAdded":[{"message":{"id":"b2","labelIds":["SPAM"]}}]},
    {"id":"120","messagesAdded":[{"message":{"id":"b1","labelIds":["INBOX","UNREAD"]}}]}],
    "nextPageToken":"more","historyId":"150"}''' },
  { path = "/gmail/v1/users/me/messages/b1?format=raw", status = 200, body = '{"id":"b1","labelIds":["INBOX","UNREAD"]}', raw = "From: bo@example.test\nTo: ada@example.test\nSubject: Lunch\n\nNoon on Friday?\n" },
]
takes = [
  { leaf = "INBOX", seen = "unseen", raw = "From: bo@example.test\nTo: ada@example.test\nSubject: Lunch\n\nNoon on Friday?\n" },
]
searched = ["history from 100: 3 records", "1 taken"]
cursor = { state = "caught", history = "120" }

[[steps]]
note = "The last page, with no record, moves the cursor to the mailbox's own history id."
ask = { routine = "2026-11-24" }
answers = [
  { path = "/gmail/v1/users/me/history?startHistoryId=120&historyTypes=messageAdded&maxResults=50", status = 200, body = '{"historyId":"150"}' },
]
takes = []
searched = ["history from 120: 0 records", "0 taken"]
cursor = { state = "caught", history = "150" }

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

[[steps]]
note = "A history id Gmail has dropped starts the listing again."
ask = { routine = "2026-11-24" }
answers = [
  { path = "/gmail/v1/users/me/history?startHistoryId=200&historyTypes=messageAdded&maxResults=50", status = 404, body = '{"error":{"code":404}}' },
]
takes = []
searched = ["history 200 is older than Gmail keeps: starting again", "0 taken"]
cursor = { state = "fresh" }
