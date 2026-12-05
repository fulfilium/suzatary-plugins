//! The laws of a pull, over a scripted server: dividing a pull into windows changes nothing, a new
//! UIDVALIDITY restarts only its folder, a cursor never passes a UID that was not returned, and a
//! cursor reads back as it was written.

use std::collections::BTreeSet;
use std::num::NonZeroUsize;

use imap_mailbox::cursor::{Cursor, Frontier, Uid, Validity};
use imap_mailbox::pull::{Ask, Pulled, Seen, pull};
use proptest::prelude::*;

use super::scripted::{Held, Key, Mailbox, Scripted};

const WHOLE: NonZeroUsize = NonZeroUsize::new(1_000).unwrap();

fn mail(folder: &str, uid: u32) -> Held {
    Held {
        uid,
        date: format!("2026-11-{:02}", 1 + uid % 9),
        raw: format!("Message-Id: <{folder}.{uid}@example.test>\r\n\r\nHello from {folder}\r\n"),
    }
}

fn folder(name: &str, validity: &str, uids: impl IntoIterator<Item = u32>) -> Mailbox {
    Mailbox {
        name: name.to_owned(),
        uidvalidity: validity.to_owned(),
        junk: false,
        messages: uids.into_iter().map(|uid| mail(name, uid)).collect(),
    }
}

fn since(day: u32) -> Ask<Key> {
    Ask::Routine(Key::Since(format!("2026-11-{day:02}")))
}

fn taken(cursor: &[u8], folder: &str, validity: &str) -> Option<u32> {
    let cursor = Cursor::parse(cursor).expect("a cursor this plugin wrote");
    cursor.taken(folder, &Validity::new(validity)).map(Uid::get)
}

/// What a pull returned, as each message's folder and UID.
fn uids_of(server: &Scripted, pulled: &Pulled) -> Vec<(String, u32)> {
    let places = pulled.messages.iter();
    places
        .map(|message| {
            (
                message.leaf.clone(),
                server.locate(&message.leaf, &message.raw),
            )
        })
        .collect()
}

/// Pull until a pull has nothing left to fetch, each from the cursor the last returned, and check after
/// each that every folder's frontier is the highest UID that pull returned from it, or what it
/// was when the pull returned none from it. Returns what was taken, in order.
fn drained(server: &mut Scripted, ask: &Ask<Key>, window: NonZeroUsize) -> Vec<(String, u32)> {
    let mut all = Vec::new();
    let mut cursor: Option<Vec<u8>> = None;
    for _ in 0..500 {
        let fetched = server.fetches.len();
        let pulled = pull(server, ask, cursor.as_deref(), window).expect("a pull");
        let returned = uids_of(server, &pulled);
        for held in server.folders.clone() {
            let from_it = returned.iter().filter(|(leaf, _)| *leaf == held.name);
            let before = cursor
                .as_deref()
                .and_then(|cursor| taken(cursor, &held.name, &held.uidvalidity));
            let expected = from_it.map(|(_, uid)| *uid).max().or(before);
            let after = taken(&pulled.cursor, &held.name, &held.uidvalidity);
            assert_eq!(after, expected, "{}'s frontier", held.name);
        }
        if server.fetches.len() == fetched {
            return all;
        }
        all.extend(returned);
        cursor = Some(pulled.cursor);
    }
    panic!("a pull never ran dry");
}

fn mailboxes() -> impl Strategy<Value = Vec<Mailbox>> {
    let uids = proptest::collection::btree_set(1_u32..60, 0..25);
    proptest::collection::vec(uids, 1..=3).prop_map(|folders| {
        let names = ["INBOX", "Sent", "Archive"];
        (names.into_iter().zip(folders))
            .map(|(name, uids)| folder(name, "7", uids))
            .collect()
    })
}

proptest! {
    /// A pull over any division into windows takes the messages one whole pull takes, each once,
    /// including when the server no longer holds some UIDs its search listed.
    #[test]
    fn windows_take_what_one_whole_pull_takes(
        folders in mailboxes(),
        expunged in proptest::collection::btree_set(1_u32..60, 0..10),
        window in 1_usize..9,
        day in 1_u32..10,
    ) {
        let mut server = Scripted::of(folders);
        server.expunged = expunged;
        let window = NonZeroUsize::new(window).expect("above zero");
        let mut divided = drained(&mut server, &since(day), window);
        let mut whole = drained(&mut server, &since(day), WHOLE);
        divided.sort();
        whole.sort();
        prop_assert_eq!(divided, whole);
    }

    /// A cursor reads back as it was written, whatever the folders are called.
    #[test]
    fn a_cursor_reads_back_as_written(
        held in proptest::collection::btree_map(
            any::<String>(),
            (any::<String>(), 1_u32..).prop_map(|(validity, taken)| Frontier {
                validity: Validity::new(validity),
                taken: Uid::new(taken).expect("above zero"),
            }),
            0..6,
        ),
    ) {
        let mut cursor = Cursor::default();
        for (name, frontier) in held {
            cursor.set(&name, Some(frontier));
        }
        let bytes = cursor.to_bytes().expect("a cursor prints");
        prop_assert_eq!(Cursor::parse(&bytes).expect("a cursor reads"), cursor);
    }
}

#[test]
fn a_changed_uidvalidity_restarts_only_its_folder() {
    let mut server = Scripted::of(vec![
        folder("Archive", "7", 1..=4),
        folder("INBOX", "7", 1..=4),
    ]);
    let first = pull(&mut server, &since(1), None, WHOLE).expect("a pull");
    assert_eq!(taken(&first.cursor, "Archive", "7"), Some(4));
    assert_eq!(taken(&first.cursor, "INBOX", "7"), Some(4));

    // The server renumbers Archive from 1 under a new generation, and holds new mail in INBOX.
    server.folders[0] = folder("Archive", "8", 1..=2);
    server.folders[1].messages.push(mail("INBOX", 5));
    server.fetches.clear();
    let second = pull(&mut server, &since(1), Some(&first.cursor), WHOLE).expect("a pull");

    assert_eq!(
        uids_of(&server, &second),
        [
            ("Archive".to_owned(), 1),
            ("Archive".to_owned(), 2),
            ("INBOX".to_owned(), 5)
        ],
        "Archive is read again from its start, INBOX only from its frontier"
    );
    assert_eq!(server.fetches[1], ("INBOX".to_owned(), vec![5]));
    assert_eq!(taken(&second.cursor, "Archive", "8"), Some(2));
    assert_eq!(
        taken(&second.cursor, "Archive", "7"),
        None,
        "the old generation is gone"
    );
    assert_eq!(taken(&second.cursor, "INBOX", "7"), Some(5));
}

#[test]
fn a_new_generation_with_nothing_to_take_leaves_no_frontier() {
    let mut server = Scripted::of(vec![folder("INBOX", "7", 1..=3)]);
    let first = pull(&mut server, &since(1), None, WHOLE).expect("a pull");
    server.folders[0] = folder("INBOX", "8", []);
    let second = pull(&mut server, &since(1), Some(&first.cursor), WHOLE).expect("a pull");
    assert_eq!(second.messages, []);
    assert_eq!(
        Cursor::parse(&second.cursor).expect("a cursor"),
        Cursor::default()
    );
}

#[test]
fn the_cursor_stops_at_the_last_uid_returned_not_the_end_of_the_window() {
    let mut server = Scripted::of(vec![folder("INBOX", "7", 1..=6)]);
    server.expunged = BTreeSet::from([4, 5, 6]);
    let pulled = pull(&mut server, &since(1), None, NonZeroUsize::new(5).unwrap()).expect("a pull");
    assert_eq!(uids_of(&server, &pulled).len(), 3);
    assert_eq!(
        taken(&pulled.cursor, "INBOX", "7"),
        Some(3),
        "UIDs 4 and 5 were in the window"
    );
}

#[test]
fn a_uid_the_call_did_not_ask_for_is_not_taken() {
    let mut server = Scripted::of(vec![folder("INBOX", "7", 1..=6)]);
    server.extra = vec![6];
    let pulled = pull(&mut server, &since(1), None, NonZeroUsize::new(2).unwrap()).expect("a pull");
    assert_eq!(
        uids_of(&server, &pulled),
        [("INBOX".to_owned(), 1), ("INBOX".to_owned(), 2)]
    );
    assert_eq!(taken(&pulled.cursor, "INBOX", "7"), Some(2));
}

#[test]
fn a_cursor_that_is_not_this_plugins_starts_every_folder_again_and_says_so() {
    let mut server = Scripted::of(vec![folder("INBOX", "7", 1..=2)]);
    let pulled = pull(&mut server, &since(1), Some(b"not json"), WHOLE).expect("a pull");
    assert_eq!(uids_of(&server, &pulled).len(), 2);
    assert!(
        pulled.searched[0].contains("every folder starts again"),
        "{:?}",
        pulled.searched
    );
}

#[test]
fn a_folder_that_fails_keeps_its_cursor_and_the_others_go_on() {
    let mut server = Scripted::of(vec![
        folder("Archive", "7", 1..=2),
        folder("INBOX", "7", 1..=2),
    ]);
    let first = pull(&mut server, &since(1), None, WHOLE).expect("a pull");
    server.folders[0].messages.push(mail("Archive", 3));
    server.folders[1].messages.push(mail("INBOX", 3));
    server.broken.insert("Archive".to_owned());
    let second = pull(&mut server, &since(1), Some(&first.cursor), WHOLE).expect("a pull");
    assert_eq!(uids_of(&server, &second), [("INBOX".to_owned(), 3)]);
    assert_eq!(taken(&second.cursor, "Archive", "7"), Some(2));
    assert_eq!(second.searched[0], "Archive: not read: the server refused");
}

#[test]
fn each_ask_reads_its_own_folders_and_only_a_routine_pull_moves_the_cursor() {
    let mut junk = folder("Junk", "7", 1..=3);
    junk.junk = true;
    let mut server = Scripted::of(vec![folder("INBOX", "7", 1..=3), junk]);
    let routine = pull(&mut server, &since(1), None, WHOLE).expect("a pull");
    assert!(
        routine
            .messages
            .iter()
            .all(|m| m.leaf == "INBOX" && m.seen == Seen::Unseen)
    );
    assert_eq!(taken(&routine.cursor, "Junk", "7"), None);

    // The newest two of the junk folder, and the cursor as it came.
    let junk = pull(
        &mut server,
        &Ask::Junk,
        Some(&routine.cursor),
        NonZeroUsize::new(2).unwrap(),
    )
    .expect("a pull");
    assert_eq!(
        uids_of(&server, &junk),
        [("Junk".to_owned(), 2), ("Junk".to_owned(), 3)]
    );
    assert!(
        junk.messages
            .iter()
            .all(|message| message.seen == Seen::Seen)
    );
    assert_eq!(junk.cursor, routine.cursor);

    // A search finds what the routine pull already took, since it has no cursor to continue from.
    let older = Ask::Older(vec![Key::Text("Hello from INBOX".to_owned())]);
    let older = pull(&mut server, &older, Some(&routine.cursor), WHOLE).expect("a pull");
    assert_eq!(uids_of(&server, &older).len(), 3);
    assert_eq!(older.cursor, routine.cursor);
}

#[test]
fn a_search_that_lists_uid_zero_fails_its_folder() {
    struct Zero;
    impl imap_mailbox::pull::Server for Zero {
        type Key = Key;
        fn folders(&mut self) -> Result<Vec<imap_mailbox::pull::Folder>, String> {
            Ok(vec![imap_mailbox::pull::Folder {
                name: "INBOX".to_owned(),
                junk: false,
            }])
        }
        fn examine(&mut self, _: &str) -> Result<Validity, String> {
            Ok(Validity::new("7"))
        }
        fn search(&mut self, _: &[Key]) -> Result<Vec<u32>, String> {
            Ok(vec![0, 1])
        }
        fn fetch(&mut self, _: &[Uid]) -> Result<Vec<(u32, Vec<u8>)>, String> {
            Err("not reached".to_owned())
        }
    }
    let pulled = pull(&mut Zero, &since(1), None, WHOLE).expect("a pull");
    assert_eq!(
        pulled.searched,
        ["INBOX: not read: the search listed UID 0"]
    );
}
