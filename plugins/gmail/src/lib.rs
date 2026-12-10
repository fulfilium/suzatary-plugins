//! Suzatary's Gmail plugin: a `mailbox` that pulls an account over Google's REST API. A routine
//! pull follows the mailbox's history; a first one lists it newest first. Each message is read
//! as `format=raw`, so the bytes the host lands are the ones Google sent.
//!
//! The host signs in and attaches the token to each request: this component names the grant and
//! never holds a token. `guest` is the one module that touches the component model; the rest is
//! plain Rust tested natively.

#![deny(unsafe_code)]

pub mod cursor;
pub mod pull;

/// The component's side: the world's `fetch`, lent to [`pull::pull`].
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
            path: "../../wit/v0.6",
            world: "suzatary:plugin/mailbox@0.6.0",
        });
    }

    use bindings::exports::suzatary::plugin::pull::{self as wit, Guest, Pulled};
    use bindings::suzatary::plugin::fetch::{Granted, Header, Request, Target, fetch};
    use bindings::suzatary::plugin::imap::{Date, Key};

    use crate::pull::{self, Ask, Day, ORIGIN, Seen, Term};

    struct Mailbox;

    fn day(Date { year, month, day }: Date) -> Day {
        Day { year, month, day }
    }

    fn term(key: Key) -> Term {
        match key {
            Key::Since(at) => Term::Since(day(at)),
            Key::Before(at) => Term::Before(day(at)),
            Key::Sender(text) => Term::Sender(text),
            Key::Recipient(text) => Term::Recipient(text),
            Key::Subject(text) => Term::Subject(text),
            Key::Body(text) => Term::Body(text),
        }
    }

    impl Guest for Mailbox {
        fn pull(
            ask: wit::Ask,
            cursor: Option<Vec<u8>>,
            credentials: Vec<String>,
        ) -> Result<Pulled, String> {
            let [grant] = credentials.as_slice() else {
                return Err(format!(
                    "expected the one grant to read, got {credentials:?}"
                ));
            };
            let ask = match ask {
                wit::Ask::Routine(at) => Ask::Routine(day(at)),
                wit::Ask::Older(keys) => Ask::Older(keys.into_iter().map(term).collect()),
                wit::Ask::Junk => Ask::Junk,
            };
            let mut get = |path: &str| {
                let target = Target::Granted(Granted {
                    url: format!("{ORIGIN}{path}"),
                    grant: grant.clone(),
                });
                let accept = Header {
                    name: "Accept".to_owned(),
                    value: "application/json".to_owned(),
                };
                let request = Request {
                    target,
                    headers: vec![accept],
                };
                fetch(&request).map(|response| (response.status, response.body))
            };
            let pulled = pull::pull(&mut get, &ask, cursor.as_deref(), pull::WINDOW)
                .map_err(|failed| failed.to_string())?;
            Ok(Pulled {
                messages: pulled
                    .messages
                    .into_iter()
                    .map(|message| wit::Message {
                        leaf: message.leaf.to_owned(),
                        seen: match message.seen {
                            Seen::Unseen => wit::Seen::Unseen,
                            Seen::Seen => wit::Seen::Seen,
                        },
                        raw: message.raw,
                    })
                    .collect(),
                cursor: pulled.cursor,
                searched: pulled.searched,
            })
        }
    }

    bindings::export!(Mailbox with_types_in bindings);
}
