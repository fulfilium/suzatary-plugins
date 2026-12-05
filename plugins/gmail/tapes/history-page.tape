# One invented mailbox followed through its history from id 100: a page with more behind it
# (spam and a repeated add left out), the last page, and a history id Gmail no longer keeps.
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
note = "A history id Gmail has dropped starts the listing again."
ask = { routine = "2026-11-24" }
answers = [
  { path = "/gmail/v1/users/me/history?startHistoryId=150&historyTypes=messageAdded&maxResults=50", status = 404, body = '{"error":{"code":404}}' },
]
takes = []
searched = ["history 150 is older than Gmail keeps: starting again", "0 taken"]
cursor = { state = "fresh" }
