//! Suzatary's mail plugin: a `mailbox` that pulls an IMAP account folder by folder, in windows of
//! UIDs, and returns a cursor that holds each folder's UIDVALIDITY and the highest UID taken.
//!
//! The host signs in, sends every command and lands every message: this component asks its
//! read-only session for folders, searches and messages, and hands back the bytes the server
//! sent. `guest` is the one module that touches the component model; the rest is plain Rust
//! tested natively.

#![deny(unsafe_code)]

pub mod cursor;
pub mod pull;

/// The component's side: the world's `imap` session lent to [`pull::pull`].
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
    use bindings::suzatary::plugin::imap::{self, Key, Session};

    use crate::cursor::{Uid, Validity};
    use crate::pull::{self, Ask, Folder, Seen, Server};

    struct Mailbox;

    /// The host's session, as the pure pull reads it.
    struct Open(Session);

    impl Server for Open {
        type Key = Key;

        fn folders(&mut self) -> Result<Vec<Folder>, String> {
            let listed = self.0.list_folders()?;
            Ok(listed
                .into_iter()
                .map(|folder| Folder {
                    name: folder.name,
                    junk: folder.junk,
                })
                .collect())
        }

        fn examine(&mut self, folder: &str) -> Result<Validity, String> {
            Ok(Validity::new(self.0.examine(folder)?.uidvalidity))
        }

        fn search(&mut self, criteria: &[Key]) -> Result<Vec<u32>, String> {
            self.0.search(criteria)
        }

        fn fetch(&mut self, uids: &[Uid]) -> Result<Vec<(u32, Vec<u8>)>, String> {
            let uids: Vec<u32> = uids.iter().map(|uid| uid.get()).collect();
            let fetched = self.0.fetch_peek(&uids)?;
            Ok(fetched
                .into_iter()
                .map(|message| (message.uid, message.bytes))
                .collect())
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
                wit::Ask::Routine(day) => Ask::Routine(Key::Since(day)),
                wit::Ask::Older(keys) => Ask::Older(keys),
                wit::Ask::Junk => Ask::Junk,
            };
            let mut open = Open(imap::open(grant)?);
            let pulled = pull::pull(&mut open, &ask, cursor.as_deref(), pull::WINDOW)
                .map_err(|failed| failed.to_string())?;
            Ok(Pulled {
                messages: pulled
                    .messages
                    .into_iter()
                    .map(|message| wit::Message {
                        leaf: message.leaf,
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
