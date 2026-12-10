# ntfy

A `sink` component (contract 0.7) that renders one push object, `wit/schemas/push.schema` (which
`ntfy.schema` links to), as one POST to a ntfy relay.

## The render

The object is one push to one address: `to` holds the topic. The component reads it with the
Prodrome's `parse_literal` over a closed table of the one constructor, `Pushed`, and answers one
request:

| Part | Is |
|---|---|
| method | `post` |
| url | `https://ntfy.sh/` and `to` |
| `Title`, `Click`, `Tags` | the object's `title`, `click` and `tag` |
| body | the object's `body` |
| grant | none: a topic is the only secret, and it is in the url |

The render fails, and sends nothing, when the bytes are not a push, a field is missing, or `to` is
not a ntfy topic (letters, digits, `_` and `-`, at most 64): any other `to` could end the path
segment and reach another place of the relay. The words of a failure never quote the object,
because its `to` is a secret.

The relay is the component's own constant. A deployment that uses another relay builds another
bundle.

## What a deployment writes

The topic travels in the object, so no table holds it. The deployment's `[[plugins]]` table
declares the relay's origin as the prefix, and the three headers the component sets:

```toml
[[plugins]]
name = "ntfy"
from = "plugins:<commit>#ntfy"
component = "sha256:<hex>"
schema = "sha256:<hex>"
origins = ["https://ntfy.sh"]
headers = ["Title", "Click", "Tags"]
```

The manifest has no `reaches`, so it is `owner`: a push goes to the owner's own devices.

## Tapes

`tapes/*.tape` are core's sink tapes: each has the object the sink renders and the requests the
host must admit, or the words of its refusal. A tape holds invented names only.

| Tape | Shows |
|---|---|
| `one-push` | one push to a topic, the POST it renders and the relay's answer |
| `topic-leaves-path` | a topic with a `/`, which renders nothing |

## Develop

`cargo test -p ntfy` holds an object to the vendored push schema and reads it as the sink does.
`nix build .#ntfy` builds the bundle, and `nix run .#check -- plugins/ntfy` holds it to the host's
laws over its tapes.
