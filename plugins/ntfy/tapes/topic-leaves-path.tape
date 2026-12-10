# A topic that holds a slash would end the path segment and reach another place of the relay: the
# sink renders nothing. Every name here is made up.
at = "2026-12-01T07:30:00Z"
origins = ["https://ntfy.sh"]
headers = ["Title", "Click", "Tags"]

[sink]
object = "Pushed(to='topic-ada/other', at=datetime(2026, 12, 1, 7, 30, 0), actor='suzatary', title='Suzatary', body='2 new todos', click='https://box.example.test/#/', tag='bell')"
refuses = "`to` is not a ntfy topic"
