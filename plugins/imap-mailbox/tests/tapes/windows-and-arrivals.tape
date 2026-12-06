# One invented mailbox, pulled in windows of two: a backlog drained over three pulls, new mail,
# a folder the server renumbers (its UIDVALIDITY changes), and the junk sweep and a search of older
# mail, which leave the cursor as it was. core's tape cannot set the window,
# let mail arrive between two runs, or replace a folder between them. Every name and address here
# is made up.

[[folders]]
name = "INBOX"
uidvalidity = "7"
messages = [
  { uid = 1, date = "2026-11-24", raw = "From: bo@example.test\nTo: ada@example.test\nSubject: Rota\n\nAre you on the early shift?\n" },
  { uid = 2, date = "2026-11-25", raw = "From: bo@example.test\nTo: ada@example.test\nSubject: Re: Rota\n\nThen I will take the late one.\n" },
  { uid = 4, date = "2026-11-27", raw = "From: shop@example.test\nTo: ada@example.test\nSubject: Your order\n\nIt has shipped.\n" },
  { uid = 5, date = "2026-11-28", raw = "From: shop@example.test\nTo: ada@example.test\nSubject: Your invoice\n\nThe invoice is attached.\n" },
  { uid = 6, date = "2026-11-29", raw = "From: bo@example.test\nTo: ada@example.test\nSubject: Lunch\n\nNoon on Friday?\n" },
]

[[folders]]
name = "Archive"
uidvalidity = "3"
messages = [
  { uid = 1, date = "2026-11-20", raw = "From: bo@example.test\nTo: ada@example.test\nSubject: Last month\n\nA note from before.\n" },
  { uid = 2, date = "2026-11-26", raw = "From: shop@example.test\nTo: ada@example.test\nSubject: Receipt\n\nThank you for your order.\n" },
]

[[folders]]
name = "Junk"
uidvalidity = "5"
junk = true
messages = [
  { uid = 1, date = "2026-11-26", raw = "From: win@example.test\nTo: ada@example.test\nSubject: You have won\n\nClaim your prize.\n" },
  { uid = 2, date = "2026-11-27", raw = "From: win@example.test\nTo: ada@example.test\nSubject: Last chance\n\nClaim your prize now.\n" },
  { uid = 3, date = "2026-11-28", raw = "From: win@example.test\nTo: ada@example.test\nSubject: Final notice\n\nClaim your prize today.\n" },
]

[[steps]]
note = "The first pull takes a window of two from each folder, from the day asked."
ask = { routine = "2026-11-24" }
window = 2
takes = ["INBOX 1", "INBOX 2", "Archive 2"]
searched = [
  "INBOX (uidvalidity 7): 2 taken, UIDs 1-2, 3 more matching",
  "Archive (uidvalidity 3): 1 taken, UIDs 2-2, 0 more matching",
]
cursor = { folders = { INBOX = { validity = "7", taken = 2 }, Archive = { validity = "3", taken = 2 } } }

[[steps]]
note = "The next pull goes on from each frontier, past a UID the server never had."
ask = { routine = "2026-11-24" }
window = 2
takes = ["INBOX 4", "INBOX 5"]
searched = [
  "INBOX (uidvalidity 7): 2 taken, UIDs 4-5, 1 more matching",
  "Archive (uidvalidity 3): nothing",
]
cursor = { folders = { INBOX = { validity = "7", taken = 5 }, Archive = { validity = "3", taken = 2 } } }

[[steps]]
note = "Mail arrives while the backlog drains; the last window holds the old and the new."
arrive = [{ folder = "INBOX", uid = 7, date = "2026-11-30", raw = "From: bo@example.test\nTo: ada@example.test\nSubject: Friday\n\nFriday suits me.\n" }]
ask = { routine = "2026-11-24" }
window = 2
takes = ["INBOX 6", "INBOX 7"]
searched = [
  "INBOX (uidvalidity 7): 2 taken, UIDs 6-7, 0 more matching",
  "Archive (uidvalidity 3): nothing",
]
cursor = { folders = { INBOX = { validity = "7", taken = 7 }, Archive = { validity = "3", taken = 2 } } }

[[steps]]
note = "Archive is renumbered under a new UIDVALIDITY: only it starts again, and its old frontier goes."
reset = [
  { name = "Archive", uidvalidity = "4", messages = [
    { uid = 1, date = "2026-11-26", raw = "From: shop@example.test\nTo: ada@example.test\nSubject: Receipt\n\nThank you for your order.\n" },
  ] },
]
ask = { routine = "2026-11-24" }
window = 2
takes = ["Archive 1"]
searched = [
  "INBOX (uidvalidity 7): nothing",
  "Archive (uidvalidity 4): 1 taken, UIDs 1-1, 0 more matching",
]
cursor = { folders = { INBOX = { validity = "7", taken = 7 }, Archive = { validity = "4", taken = 1 } } }

[[steps]]
note = "The junk sweep takes the newest window of the junk folder and leaves the cursor as it was."
ask = "junk"
window = 2
takes = ["Junk 2", "Junk 3"]
searched = ["Junk (uidvalidity 5): 2 taken, UIDs 2-3, 1 more matching"]
cursor = { folders = { INBOX = { validity = "7", taken = 7 }, Archive = { validity = "4", taken = 1 } } }

[[steps]]
note = "A search of older mail finds what an earlier pull took, and leaves the cursor as it was."
ask = { older = ["invoice"] }
window = 2
takes = ["INBOX 5"]
searched = [
  "INBOX (uidvalidity 7): 1 taken, UIDs 5-5, 0 more matching",
  "Archive (uidvalidity 4): nothing",
]
cursor = { folders = { INBOX = { validity = "7", taken = 7 }, Archive = { validity = "4", taken = 1 } } }
