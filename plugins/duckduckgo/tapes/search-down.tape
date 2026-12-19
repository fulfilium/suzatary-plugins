# DuckDuckGo answers 503: the lookup fails and answers nothing. Every name here is made up.
at = "2026-10-05T10:00:00Z"
origins = ["https://html.duckduckgo.com"]

[lookup]
query = "ada lovelace"
fetches = 1
refuses = "the search answered HTTP 503"

[[answers]]
url = "https://html.duckduckgo.com/html/?q=ada%20lovelace"
status = 503
body = "Service Unavailable"
