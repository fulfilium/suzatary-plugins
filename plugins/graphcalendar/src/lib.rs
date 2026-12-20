//! Suzatary's Microsoft calendar plugin: a `source` that reads each calendar of an account over
//! Microsoft Graph and emits one item per event occurrence in a window around today, each an
//! event of the calendar's reading schema, `wit/schemas/calendar.schema`.
//!
//! The host signs in and attaches the token to each request: this component names the grant and
//! never holds a token. What the cursor keeps and what counts as learned is the `ics` plugin's
//! (`ics::sync::sync_with`); only the reading of a calendar is Graph's. `guest` is the one module
//! that touches the component model; the rest is plain Rust tested natively.

#![deny(unsafe_code)]

pub mod read;

/// The component's side: the world's `fetch`, the WASI clock and standard error lent to
/// [`ics::sync::sync_with`].
///
/// wit-bindgen's generated lifting and its `export!` expand to `unsafe` where they are written,
/// so this module, and only this one, allows it.
#[allow(unsafe_code)]
mod guest {
    // The generated lifting rebuilds each list from the pointer and length its own allocator
    // handed out, which this lint cannot see.
    #[allow(clippy::same_length_and_capacity)]
    mod bindings {
        wit_bindgen::generate!({
            path: "../../wit",
            world: "suzatary:plugin/source@0.8.1",
        });
    }

    use std::io::Write as _;

    use bindings::exports::suzatary::plugin::sync::{Guest, Synced};
    use bindings::suzatary::plugin::fetch::{Granted, Header, Request, Target, fetch};

    use ics::item::Table;

    use crate::read::{self, ORIGIN};

    struct Calendar;

    impl Guest for Calendar {
        fn sync(
            cursor: Option<Vec<u8>>,
            credentials: Vec<String>,
            table: String,
        ) -> Result<Synced, String> {
            let table = Table::new(&table);
            let grant = ics::rest::one_grant(&credentials)?;
            let now = chrono::DateTime::<chrono::Utc>::from(std::time::SystemTime::now());
            let at = ics::item::at(now.naive_utc()).map_err(|refused| refused.to_string())?;
            let mut get = |path: &str| {
                let target = Target::Granted(Granted {
                    url: format!("{ORIGIN}{path}"),
                    grant: grant.clone(),
                });
                // Graph answers in UTC, which the reader requires of every time.
                let header = |name: &str, value: &str| Header {
                    name: name.to_owned(),
                    value: value.to_owned(),
                };
                let headers = vec![
                    header("Accept", "application/json"),
                    header("Prefer", "outlook.timezone=\"UTC\""),
                ];
                fetch(&Request { target, headers }).map(|response| (response.status, response.body))
            };
            let calendars = read::calendars(&mut get, &table)?;
            let mut log = |line: String| drop(writeln!(std::io::stderr(), "{line}"));
            let mut read = |name: &str, window, said: &mut dyn FnMut(String)| {
                read::occurrences(&mut get, &calendars, name, window, said)
            };
            let cursor = cursor.as_deref();
            let learned = ics::sync::sync_with(
                cursor,
                &calendars.names(),
                now.naive_utc(),
                &mut read,
                &mut log,
            );
            let items = learned
                .items
                .iter()
                .map(|item| item.event(at, &table))
                .collect();
            Ok(Synced {
                items,
                cursor: learned.cursor,
            })
        }
    }

    bindings::export!(Calendar with_types_in bindings);
}
