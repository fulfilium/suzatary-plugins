# A `when` that is neither two instants nor two days: the sink renders nothing. Every name here is
# made up.
at = "2026-10-01T09:00:00Z"
headers = ["Content-Type"]

[[reach]]
origin = "https://www.googleapis.com"
paths = ["/calendar/v3/calendars/"]

[sink]
object = "Inserted(event='ev-ada-4', at=datetime(2026, 10, 1, 9, 0, 0), actor='suzatary', title='Standup', when='next week', place='Room 1', attendees=())"
refuses = "`when` is not a span"
