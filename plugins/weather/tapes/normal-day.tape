# One invented city, "Ada Town", read once: wttr.in's answer for the day, with three slots, the dry
# one's precipitation spelt `-0.0`, and a second day the plugin leaves unread. Every name here is
# made up.
at = "2026-12-01T09:00:00Z"
origins = ["https://wttr.in"]

[credentials]
PLUGIN_WEATHER_ADA_TOWN = "https://wttr.in/Ada%20Town?format=j1"

[[answers]]
url = "https://wttr.in/Ada%20Town?format=j1"
status = 200
body = '''
{"weather": [
  {"date": "2026-12-01", "mintempC": "3", "maxtempC": "9", "hourly": [
    {"time": "0", "tempC": "3", "chanceofrain": "10", "precipMM": "-0.0",
     "weatherDesc": [{"value": "Clear "}]},
    {"time": "900", "tempC": "6", "chanceofrain": "35", "precipMM": "0.1",
     "weatherDesc": [{"value": "Cloudy"}]},
    {"time": "1800", "tempC": "9", "chanceofrain": "70", "precipMM": "1.4",
     "weatherDesc": [{"value": "Light rain"}]}
  ]},
  {"date": "2026-12-02", "hourly": []}
]}
'''
