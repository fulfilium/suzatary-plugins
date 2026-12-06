# One invented mailbox read three ways: a routine pull from a day, the junk sweep, and a search
# of older mail. Every name and address here is made up.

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
messages = [
  "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Rota\r\n\r\nAre you on the early shift?\r\n",
  "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Re: Rota\r\n\r\nThen I will take the late one.\r\n",
  "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Your order\r\n\r\nIt has shipped.\r\n",
  "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Your invoice\r\n\r\nThe invoice is attached.\r\n",
]

[[mailbox.folders]]
name = "Archive"
role = "kept"
messages = [
  "From: bo@example.test\r\nTo: ada@example.test\r\nSubject: Last month\r\n\r\nA note from before.\r\n",
  "From: shop@example.test\r\nTo: ada@example.test\r\nSubject: Receipt\r\n\r\nThank you for your order.\r\n",
]

[[mailbox.folders]]
name = "Junk"
role = "kept"
attributes = "\\Junk"
messages = [
  "From: win@example.test\r\nTo: ada@example.test\r\nSubject: You have won\r\n\r\nClaim your prize.\r\n",
  "From: win@example.test\r\nTo: ada@example.test\r\nSubject: Last chance\r\n\r\nClaim your prize now.\r\n",
]

# The junk sweep takes the junk folder and leaves the cursor as it was.
[[steps]]
ask = "junk"
items = 2

# A search of older mail reaches the plugin, and core's scripted server filters it by its key: the
# shop sent one message in the inbox and one in the archive, and the invoice and the order are in
# the inbox.
[[steps]]
ask = { older = [{ from = "shop@example.test" }] }
items = 3
