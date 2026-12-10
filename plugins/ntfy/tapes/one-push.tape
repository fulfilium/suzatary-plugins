# One push to Ada's topic: one POST to the relay's origin plus the topic, the title, link and tag
# in headers and the body as the text. Every name here is made up.
at = "2026-12-01T07:30:00Z"
origins = ["https://ntfy.sh"]
headers = ["Title", "Click", "Tags"]

[sink]
object = "Pushed(to='topic-ada', at=datetime(2026, 12, 1, 7, 30, 0), actor='suzatary', title='Suzatary', body='2 new todos', click='https://box.example.test/#/', tag='bell')"

[[sink.sends]]
method = "post"
url = "https://ntfy.sh/topic-ada"
body = "2 new todos"

[sink.sends.headers]
Title = "Suzatary"
Click = "https://box.example.test/#/"
Tags = "bell"

[[answers]]
url = "https://ntfy.sh/topic-ada"
status = 200
body = "{}"
