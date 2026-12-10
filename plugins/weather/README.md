# weather

A `source` component (contract 0.6) that reads one city's forecast from wttr.in and learns one
event of the weather store's reading schema (`wit/schemas/weather.schema`, which `weather.schema`
links to) per sync: today's low and high, and each three-hourly slot's hour, temperature, chance
of rain, precipitation and words for the sky.

## The sync

One GET of the credential's address, which is wttr.in's JSON (`?format=j1`). The first day of the
answer is learned under the key `city/day`, the day being the answer's own `date`, the city's
calendar day. A feed's `-0.0` of precipitation is written `0.0`. The cursor is empty: each sync
learns the forecast as it now stands, and the newest answer for a day is the one core reads.

The sync fails, and learns nothing, when the host refuses the request, the feed does not answer
with a 2xx status, or the answer is not a forecast: no first day, or a missing or misshapen field.

## What the city is

Contract 0.6 hands a plugin no settings, only the names of its credentials. So the city is the
label of the one credential, `PLUGIN_WEATHER_<city>`, with `_` for each space, and the credential's
value is the address `https://wttr.in/<city>?format=j1`, with `%20` for each space. Spell the label
as the instance's city: core reads the store by that exact text. The actor of every event is
`weather`.

The manifest has no `[setup]`: the host's overview has no group for a forecast, so Settings does
not offer this bundle, and a deployment writes its credential by hand.

## Tapes

`tapes/*.tape` are core's source tapes, which `suzatary plugin check` replays through the
component at a fixed instant. A tape holds invented names only.

| Tape | Shows |
|---|---|
| `normal-day` | one day's answer for "Ada Town", with a `-0.0` and a second day left unread |
| `feed-down` | a 503, which fails the sync |

## Develop

`cargo test -p weather` holds an event the plugin learns to the vendored schema. `nix build .#weather`
builds the bundle, and `nix run .#check -- plugins/weather` holds it to the host's laws over its tapes.
