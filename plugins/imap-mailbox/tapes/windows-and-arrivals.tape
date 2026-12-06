# One invented mailbox of a hundred and twenty messages, pulled in windows of 50: the backlog
# drained over three pulls with a UID the server never had in it, the junk sweep and a search of
# older mail between two of them, mail that arrives while it drains, and a folder the server
# renumbers (its UIDVALIDITY changes). Every name and address here is made up.
fixpoint = "last"
at = "2026-11-30T09:00:00Z"
servers = ["imap.example.test:993"]
credentials = { PLUGIN_IMAPMAILBOX_PASSWORD = "not-a-password" }

[[grants]]
name = "PLUGIN_IMAPMAILBOX_PASSWORD"
flow = "password"
purpose = ["read"]
server = "imap.example.test:993"

[mailbox]
user = "ada@example.test"
ask = { routine = "2026-11-24" }

[[mailbox.folders]]
name = "INBOX"
role = "inbox"
uidvalidity = "7"
messages = [
  { uid = 1, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 1\r\n\r\nMessage 1.\r\n" },
  { uid = 2, date = "2026-11-26", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 2\r\n\r\nMessage 2.\r\n" },
  { uid = 4, date = "2026-11-28", raw = "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Note 4\r\n\r\nMessage 4.\r\n" },
  { uid = 5, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 5\r\n\r\nMessage 5.\r\n" },
  { uid = 6, date = "2026-11-24", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 6\r\n\r\nMessage 6.\r\n" },
  { uid = 7, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 7\r\n\r\nMessage 7.\r\n" },
  { uid = 8, date = "2026-11-26", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 8\r\n\r\nMessage 8.\r\n" },
  { uid = 9, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 9\r\n\r\nMessage 9.\r\n" },
  { uid = 10, date = "2026-11-28", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 10\r\n\r\nMessage 10.\r\n" },
  { uid = 11, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 11\r\n\r\nMessage 11.\r\n" },
  { uid = 12, date = "2026-11-24", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 12\r\n\r\nMessage 12.\r\n" },
  { uid = 13, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 13\r\n\r\nMessage 13.\r\n" },
  { uid = 14, date = "2026-11-26", raw = "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Note 14\r\n\r\nMessage 14.\r\n" },
  { uid = 15, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 15\r\n\r\nMessage 15.\r\n" },
  { uid = 16, date = "2026-11-28", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 16\r\n\r\nMessage 16.\r\n" },
  { uid = 17, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 17\r\n\r\nMessage 17.\r\n" },
  { uid = 18, date = "2026-11-24", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 18\r\n\r\nMessage 18.\r\n" },
  { uid = 19, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 19\r\n\r\nMessage 19.\r\n" },
  { uid = 20, date = "2026-11-26", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 20\r\n\r\nMessage 20.\r\n" },
  { uid = 21, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 21\r\n\r\nMessage 21.\r\n" },
  { uid = 22, date = "2026-11-28", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 22\r\n\r\nMessage 22.\r\n" },
  { uid = 23, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 23\r\n\r\nMessage 23.\r\n" },
  { uid = 24, date = "2026-11-24", raw = "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Note 24\r\n\r\nMessage 24.\r\n" },
  { uid = 25, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 25\r\n\r\nMessage 25.\r\n" },
  { uid = 26, date = "2026-11-26", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 26\r\n\r\nMessage 26.\r\n" },
  { uid = 27, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 27\r\n\r\nMessage 27.\r\n" },
  { uid = 28, date = "2026-11-28", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 28\r\n\r\nMessage 28.\r\n" },
  { uid = 29, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 29\r\n\r\nMessage 29.\r\n" },
  { uid = 30, date = "2026-11-24", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 30\r\n\r\nMessage 30.\r\n" },
  { uid = 31, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 31\r\n\r\nMessage 31.\r\n" },
  { uid = 32, date = "2026-11-26", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 32\r\n\r\nMessage 32.\r\n" },
  { uid = 33, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 33\r\n\r\nMessage 33.\r\n" },
  { uid = 34, date = "2026-11-28", raw = "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Note 34\r\n\r\nMessage 34.\r\n" },
  { uid = 35, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 35\r\n\r\nMessage 35.\r\n" },
  { uid = 36, date = "2026-11-24", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 36\r\n\r\nMessage 36.\r\n" },
  { uid = 37, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 37\r\n\r\nMessage 37.\r\n" },
  { uid = 38, date = "2026-11-26", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 38\r\n\r\nMessage 38.\r\n" },
  { uid = 39, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 39\r\n\r\nMessage 39.\r\n" },
  { uid = 40, date = "2026-11-28", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 40\r\n\r\nMessage 40.\r\n" },
  { uid = 41, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 41\r\n\r\nMessage 41.\r\n" },
  { uid = 42, date = "2026-11-24", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 42\r\n\r\nMessage 42.\r\n" },
  { uid = 43, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 43\r\n\r\nMessage 43.\r\n" },
  { uid = 44, date = "2026-11-26", raw = "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Note 44\r\n\r\nMessage 44.\r\n" },
  { uid = 45, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 45\r\n\r\nMessage 45.\r\n" },
  { uid = 46, date = "2026-11-28", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 46\r\n\r\nMessage 46.\r\n" },
  { uid = 47, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 47\r\n\r\nMessage 47.\r\n" },
  { uid = 48, date = "2026-11-24", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 48\r\n\r\nMessage 48.\r\n" },
  { uid = 49, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 49\r\n\r\nMessage 49.\r\n" },
  { uid = 50, date = "2026-11-26", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 50\r\n\r\nMessage 50.\r\n" },
  { uid = 51, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 51\r\n\r\nMessage 51.\r\n" },
  { uid = 52, date = "2026-11-28", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 52\r\n\r\nMessage 52.\r\n" },
  { uid = 53, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 53\r\n\r\nMessage 53.\r\n" },
  { uid = 54, date = "2026-11-24", raw = "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Note 54\r\n\r\nMessage 54.\r\n" },
  { uid = 55, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 55\r\n\r\nMessage 55.\r\n" },
  { uid = 56, date = "2026-11-26", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 56\r\n\r\nMessage 56.\r\n" },
  { uid = 57, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 57\r\n\r\nMessage 57.\r\n" },
  { uid = 58, date = "2026-11-28", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 58\r\n\r\nMessage 58.\r\n" },
  { uid = 59, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 59\r\n\r\nMessage 59.\r\n" },
  { uid = 60, date = "2026-11-24", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 60\r\n\r\nMessage 60.\r\n" },
  { uid = 61, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 61\r\n\r\nMessage 61.\r\n" },
  { uid = 62, date = "2026-11-26", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 62\r\n\r\nMessage 62.\r\n" },
  { uid = 63, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 63\r\n\r\nMessage 63.\r\n" },
  { uid = 64, date = "2026-11-28", raw = "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Note 64\r\n\r\nMessage 64.\r\n" },
  { uid = 65, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 65\r\n\r\nMessage 65.\r\n" },
  { uid = 66, date = "2026-11-24", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 66\r\n\r\nMessage 66.\r\n" },
  { uid = 67, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 67\r\n\r\nMessage 67.\r\n" },
  { uid = 68, date = "2026-11-26", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 68\r\n\r\nMessage 68.\r\n" },
  { uid = 69, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 69\r\n\r\nMessage 69.\r\n" },
  { uid = 70, date = "2026-11-28", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 70\r\n\r\nMessage 70.\r\n" },
  { uid = 71, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 71\r\n\r\nMessage 71.\r\n" },
  { uid = 72, date = "2026-11-24", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 72\r\n\r\nMessage 72.\r\n" },
  { uid = 73, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 73\r\n\r\nMessage 73.\r\n" },
  { uid = 74, date = "2026-11-26", raw = "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Note 74\r\n\r\nMessage 74.\r\n" },
  { uid = 75, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 75\r\n\r\nMessage 75.\r\n" },
  { uid = 76, date = "2026-11-28", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 76\r\n\r\nMessage 76.\r\n" },
  { uid = 77, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 77\r\n\r\nMessage 77.\r\n" },
  { uid = 78, date = "2026-11-24", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 78\r\n\r\nMessage 78.\r\n" },
  { uid = 79, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 79\r\n\r\nMessage 79.\r\n" },
  { uid = 80, date = "2026-11-26", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 80\r\n\r\nMessage 80.\r\n" },
  { uid = 81, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 81\r\n\r\nMessage 81.\r\n" },
  { uid = 82, date = "2026-11-28", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 82\r\n\r\nMessage 82.\r\n" },
  { uid = 83, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 83\r\n\r\nMessage 83.\r\n" },
  { uid = 84, date = "2026-11-24", raw = "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Note 84\r\n\r\nMessage 84.\r\n" },
  { uid = 85, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 85\r\n\r\nMessage 85.\r\n" },
  { uid = 86, date = "2026-11-26", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 86\r\n\r\nMessage 86.\r\n" },
  { uid = 87, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 87\r\n\r\nMessage 87.\r\n" },
  { uid = 88, date = "2026-11-28", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 88\r\n\r\nMessage 88.\r\n" },
  { uid = 89, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 89\r\n\r\nMessage 89.\r\n" },
  { uid = 90, date = "2026-11-24", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 90\r\n\r\nMessage 90.\r\n" },
  { uid = 91, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 91\r\n\r\nMessage 91.\r\n" },
  { uid = 92, date = "2026-11-26", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 92\r\n\r\nMessage 92.\r\n" },
  { uid = 93, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 93\r\n\r\nMessage 93.\r\n" },
  { uid = 94, date = "2026-11-28", raw = "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Note 94\r\n\r\nMessage 94.\r\n" },
  { uid = 95, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 95\r\n\r\nMessage 95.\r\n" },
  { uid = 96, date = "2026-11-24", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 96\r\n\r\nMessage 96.\r\n" },
  { uid = 97, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 97\r\n\r\nMessage 97.\r\n" },
  { uid = 98, date = "2026-11-26", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 98\r\n\r\nMessage 98.\r\n" },
  { uid = 99, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 99\r\n\r\nMessage 99.\r\n" },
  { uid = 100, date = "2026-11-28", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 100\r\n\r\nMessage 100.\r\n" },
  { uid = 101, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 101\r\n\r\nMessage 101.\r\n" },
  { uid = 102, date = "2026-11-24", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 102\r\n\r\nMessage 102.\r\n" },
  { uid = 103, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 103\r\n\r\nMessage 103.\r\n" },
  { uid = 104, date = "2026-11-26", raw = "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Note 104\r\n\r\nMessage 104.\r\n" },
  { uid = 105, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 105\r\n\r\nMessage 105.\r\n" },
  { uid = 106, date = "2026-11-28", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 106\r\n\r\nMessage 106.\r\n" },
  { uid = 107, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 107\r\n\r\nMessage 107.\r\n" },
  { uid = 108, date = "2026-11-24", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 108\r\n\r\nMessage 108.\r\n" },
  { uid = 109, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 109\r\n\r\nMessage 109.\r\n" },
  { uid = 110, date = "2026-11-26", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 110\r\n\r\nMessage 110.\r\n" },
  { uid = 111, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 111\r\n\r\nMessage 111.\r\n" },
  { uid = 112, date = "2026-11-28", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 112\r\n\r\nMessage 112.\r\n" },
  { uid = 113, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 113\r\n\r\nMessage 113.\r\n" },
  { uid = 114, date = "2026-11-24", raw = "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Note 114\r\n\r\nMessage 114.\r\n" },
  { uid = 115, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 115\r\n\r\nMessage 115.\r\n" },
  { uid = 116, date = "2026-11-26", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 116\r\n\r\nMessage 116.\r\n" },
  { uid = 117, date = "2026-11-27", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 117\r\n\r\nMessage 117.\r\n" },
  { uid = 118, date = "2026-11-28", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 118\r\n\r\nMessage 118.\r\n" },
  { uid = 119, date = "2026-11-29", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 119\r\n\r\nMessage 119.\r\n" },
  { uid = 120, date = "2026-11-24", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 120\r\n\r\nMessage 120.\r\n" },
  { uid = 121, date = "2026-11-25", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Note 121\r\n\r\nMessage 121.\r\n" },
]

[[mailbox.folders]]
name = "Archive"
role = "kept"
uidvalidity = "3"
messages = [
  { uid = 1, date = "2026-11-20", raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Last month\r\n\r\nA note from before.\r\n" },
  { uid = 2, date = "2026-11-26", raw = "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Receipt\r\n\r\nThank you for your order.\r\n" },
]

[[mailbox.folders]]
name = "Junk"
role = "kept"
attributes = "\\Junk"
uidvalidity = "5"
messages = [
  { uid = 1, date = "2026-11-26", raw = "From: win@example.test\r\nTo: ada@example.test\r\nSubject: You have won\r\n\r\nClaim your prize.\r\n" },
  { uid = 2, date = "2026-11-27", raw = "From: win@example.test\r\nTo: ada@example.test\r\nSubject: Last chance\r\n\r\nClaim your prize.\r\n" },
  { uid = 3, date = "2026-11-28", raw = "From: win@example.test\r\nTo: ada@example.test\r\nSubject: Final notice\r\n\r\nClaim your prize.\r\n" },
]

# The first pull takes a window of 50 from the inbox and what matches in the archive.
[[steps]]
items = 51

# The junk sweep takes the junk folder and leaves the cursor as it was.
[[steps]]
ask = "junk"
items = 3

# A search of older mail takes what the shop sent, in the inbox and the archive.
[[steps]]
ask = { older = [{ from = "shop@example.test" }] }
items = 13

# The next routine pull goes on from each frontier, past the UID the server never had.
[[steps]]
items = 50

# Mail arrives while the backlog drains: the last window holds the old and the new.
[[steps]]
items = 21

[[steps.arrivals]]
folder = "INBOX"
uid = 200
date = "2026-11-30"
raw = "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Friday\r\n\r\nFriday suits me.\r\n"

# The archive is renumbered under a new UIDVALIDITY: only it starts again.
[[steps]]
items = 1

[[steps.folders]]
name = "Archive"
uidvalidity = "4"
messages = [
  { uid = 1, date = "2026-11-26", raw = "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Receipt\r\n\r\nThank you for your order.\r\n" },
]
