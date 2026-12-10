# ics

The calendar plugin: a `source` component that reads each calendar's secret iCal link through
the host and emits one event of the calendar's reading schema (`wit/schemas/calendar.schema`,
which `ics.schema` links to) per occurrence in a window around today.

## Use

The host loads it as a component; the binary's `suzatary plugin sync` runs it. The manifest
lists each calendar as a credential (`PLUGIN_ICS_*`), so the link never enters the plugin's
memory. An item's actor is `table`, the name of the table the deployment runs it as; a calendar is
named by its credential, which the host holds to `PLUGIN_<TABLE>_*`. `item` is the event it emits, and `sync` the pure step from a feed to items.

## Depends on

The Prodrome's data crate, published crates, and `wit-bindgen` for the component glue in
`guest`. `src/attendee_name.rs` is a copy of core's check that an attendee is a name, never an
address, so the plugin emits no item the host's door refuses.

## Develop

`cargo test -p ics` tests the plain Rust natively: the provider-shaped feeds in `tests/feeds/`,
each item against the vendored schema, and each tape under `tapes/` replayed through the pure
step. `nix build .#ics` builds the bundle: `plugin.toml`, `ics.wasm`, `ics.schema` and `tapes/`.
`nix run .#check -- plugins/ics` holds it to the host's laws over its tapes.
