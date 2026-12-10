# A device address that is not `<project>/<token>`, here a project id with a capital and a space:
# the sink renders nothing. Every name here is made up.
at = "2026-12-01T07:30:00Z"
headers = ["Content-Type"]

[[reach]]
origin = "https://fcm.googleapis.com"
paths = ["/v1/projects/"]

[sink]
object = "Pushed(to='Ada Push/token-ada', at=datetime(2026, 12, 1, 7, 30, 0), actor='suzatary', title='Suzatary', body='2 new todos', click='https://box.example.test/#/', tag='bell')"
refuses = "`to` is not <project>/<token>"
