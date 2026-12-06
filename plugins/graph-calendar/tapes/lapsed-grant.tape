# A grant that has lapsed: the token endpoint refuses the stored refresh token, so the host cannot
# sign in and the sync gets no calendar list. Every name here is made up.
at = "2026-11-30T09:00:00Z"
origins = ["https://login.microsoftonline.com"]
headers = ["Accept", "Prefer"]

[[reach]]
origin = "https://graph.microsoft.com"
paths = ["/v1.0/me/"]

[[grants]]
name = "PLUGIN_MICROSOFT_CALENDAR"
purpose = ["read"]
origin = "https://graph.microsoft.com"
paths = ["/v1.0/me/"]

[grants.flow]
kind = "device-code"
token = "https://login.microsoftonline.com/organizations/oauth2/v2.0/token"
client-id = "example-client-id"
scope = "https://graph.microsoft.com/Calendars.Read offline_access"

[credentials]
PLUGIN_MICROSOFT_CALENDAR = "example-refresh-token"

[[answers]]
url = "https://login.microsoftonline.com/organizations/oauth2/v2.0/token"
status = 400
body = '''{"error":"invalid_grant","error_description":"The refresh token has expired."}'''

[[steps]]
fails = "could not sign in"
