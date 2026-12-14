//! Suzatary's weather plugin: a `source` that reads one city's forecast from wttr.in and learns
//! one event of the weather store's reading schema, `wit/schemas/weather.schema`, per sync: today's
//! range and hourly slots, under the key `city/day`.
//!
//! The city is the label of the one credential its manifest declares (`PLUGIN_<TABLE>_*`), whose
//! value is the feed's address, so the host makes the request. `guest` is the one module that
//! touches the component model; the rest is plain Rust tested natively.

#![deny(unsafe_code)]

pub mod forecast;
pub mod sync;

/// The component's side: the world's `fetch` and the WASI clock lent to [`sync::sync`].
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
            world: "suzatary:plugin/source@0.8.0",
        });
    }

    use bindings::exports::suzatary::plugin::sync::{Guest, Synced};
    use bindings::suzatary::plugin::fetch::{Request, Target, fetch};

    struct Weather;

    impl Guest for Weather {
        /// The cursor is empty: each sync learns the forecast as it now stands.
        fn sync(
            _cursor: Option<Vec<u8>>,
            credentials: Vec<String>,
            table: String,
        ) -> Result<Synced, String> {
            let now = chrono::DateTime::<chrono::Utc>::from(std::time::SystemTime::now());
            let mut get = |name: &str| {
                let target = Target::Credential(name.to_owned());
                let answer = fetch(&Request {
                    target,
                    headers: Vec::new(),
                });
                answer.map(|response| (response.status, response.body))
            };
            let event = crate::sync::sync(&table, &credentials, now.naive_utc(), &mut get)?;
            Ok(Synced {
                items: vec![event],
                cursor: Vec::new(),
            })
        }
    }

    bindings::export!(Weather with_types_in bindings);
}
