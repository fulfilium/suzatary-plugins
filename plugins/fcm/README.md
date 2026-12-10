# fcm

A `sink` component (contract 0.7) that renders one push object, `wit/schemas/push.schema` (which
`fcm.schema` links to), as one FCM v1 message.

## The render

The object is one push to one device. Core composes its `to` as `<project>/<registration token>`:
a registration token belongs to one sender project, so the pair is the device's address, and core
reads the project from the service account that signs the grant. The component reads the object
with the Prodrome's `parse_literal` over a closed table of the one constructor, `Pushed`, and
answers one request:

| Part | Is |
|---|---|
| method | `post` |
| url | `https://fcm.googleapis.com/v1/projects/<project>/messages:send` |
| `Content-Type` | `application/json` |
| body | `{"message": {"token", "data": {"title", "body", "click", "tag"}, "android": {"priority": "HIGH"}}}` |
| grant | `PLUGIN_FCM_GOOGLE` |

The message is a data message with no `notification` block, as core's old FCM sender sent it, so
Google's service draws nothing the app did not compose.

The render fails, and sends nothing, when the bytes are not a push, a field is missing, or `to` is
not `<project>/<token>`: the project is 6 to 30 lower-case letters, digits and `-`, starts with a
letter and does not end in `-`, and the token is not empty and holds no `/` and no white space.
The words of a failure never quote the object.

## What a deployment writes

The deployment's `[[plugins]]` table declares the prefix, the header the component sets, and a
JWT-bearer grant for the service account, declared for sending. The grant's value is the service
account's key:

```toml
[[plugins]]
name = "fcm"
from = "plugins:<commit>#fcm"
component = "sha256:<hex>"
schema = "sha256:<hex>"
headers = ["Content-Type"]

[[plugins.reach]]
origin = "https://fcm.googleapis.com"
paths = ["/v1/projects/"]

[[plugins.grants]]
name = "PLUGIN_FCM_GOOGLE"
purpose = ["send"]
origin = "https://fcm.googleapis.com"
paths = ["/v1/projects/"]

[plugins.grants.flow]
kind = "jwt-bearer"
token = "https://oauth2.googleapis.com/token"
scope = "https://www.googleapis.com/auth/firebase.messaging"
```

The manifest has no `reaches`, so it is `owner`: a push goes to the owner's own devices.

## Tapes

`tapes/*.tape` are core's sink tapes. A tape holds invented names only.

| Tape | Shows |
|---|---|
| `address-without-project` | a `to` that is not `<project>/<token>`, which renders nothing |

A tape for the message itself would declare the grant, and the host signs in with it, so the tape
would hold a service account's private key. We have none; `tests/contract.rs` holds the exact
request instead.

## Develop

`cargo test -p fcm` holds an object to the vendored push schema and the request it renders to its
exact bytes. `nix build .#fcm` builds the bundle, and `nix run .#check -- plugins/fcm` holds it to
the host's laws over its tapes.
