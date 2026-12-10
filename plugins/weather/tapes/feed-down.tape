# The feed answers 503: the sync fails and learns nothing. Every name here is made up.
fails = "the feed answered HTTP 503"
at = "2026-12-01T09:00:00Z"
origins = ["https://wttr.in"]

[credentials]
PLUGIN_WEATHER_Ada_Town = "https://wttr.in/Ada%20Town?format=j1"

[[answers]]
url = "https://wttr.in/Ada%20Town?format=j1"
status = 503
body = "Service Unavailable"
