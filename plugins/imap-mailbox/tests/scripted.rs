//! A scripted IMAP server: folders held in memory, answering as the host's read-only session does.
//! Its search keys are the three the tests need, and a message is found by its place and bytes.

use std::collections::BTreeSet;

use imap_mailbox::cursor::{Uid, Validity};
use imap_mailbox::pull::{Folder, Server};
use serde::Deserialize;

/// What a scripted search is asked.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Key {
    /// Held on or after this day, `YYYY-MM-DD`.
    Since(String),
    /// The message's text holds this.
    Text(String),
}

#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Held {
    pub uid: u32,
    /// The day the server received it, `YYYY-MM-DD`.
    pub date: String,
    pub raw: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Mailbox {
    pub name: String,
    pub uidvalidity: String,
    #[serde(default)]
    pub junk: bool,
    pub messages: Vec<Held>,
}

/// The server, and what a test did to it.
#[derive(Debug, Clone, Default)]
pub struct Scripted {
    pub folders: Vec<Mailbox>,
    /// UIDs the server expunges as a fetch asks for them: a search listed them, the fetch does
    /// not find them, and no later search lists them.
    pub expunged: BTreeSet<u32>,
    /// UIDs a fetch returns although it was not asked for them.
    pub extra: Vec<u32>,
    /// The folders whose `examine` the server refuses.
    pub broken: BTreeSet<String>,
    /// Every fetch, as the folder and the UIDs asked for.
    pub fetches: Vec<(String, Vec<u32>)>,
    opened: Option<usize>,
}

impl Scripted {
    #[must_use]
    pub fn of(folders: Vec<Mailbox>) -> Self {
        Self {
            folders,
            ..Self::default()
        }
    }

    fn open(&self) -> &Mailbox {
        &self.folders[self.opened.expect("a folder is examined first")]
    }

    /// The UID `raw` has in `leaf`.
    #[must_use]
    pub fn locate(&self, leaf: &str, raw: &[u8]) -> u32 {
        let folder = self.folders.iter().find(|folder| folder.name == leaf);
        let held = folder.and_then(|folder| {
            folder
                .messages
                .iter()
                .find(|held| held.raw.as_bytes() == raw)
        });
        held.unwrap_or_else(|| panic!("{leaf} holds no such message"))
            .uid
    }
}

impl Server for Scripted {
    type Key = Key;

    fn folders(&mut self) -> Result<Vec<Folder>, String> {
        Ok(self
            .folders
            .iter()
            .map(|folder| Folder {
                name: folder.name.clone(),
                junk: folder.junk,
            })
            .collect())
    }

    fn examine(&mut self, folder: &str) -> Result<Validity, String> {
        if self.broken.contains(folder) {
            return Err("the server refused".to_owned());
        }
        let at = self.folders.iter().position(|held| held.name == folder);
        self.opened = Some(at.ok_or("no such folder")?);
        Ok(Validity::new(self.open().uidvalidity.clone()))
    }

    fn search(&mut self, criteria: &[Key]) -> Result<Vec<u32>, String> {
        let matches = |held: &Held| {
            criteria.iter().all(|key| match key {
                Key::Since(day) => held.date >= *day,
                Key::Text(text) => held.raw.contains(text.as_str()),
            })
        };
        Ok(self
            .open()
            .messages
            .iter()
            .filter(|held| matches(held))
            .map(|held| held.uid)
            .collect())
    }

    fn fetch(&mut self, uids: &[Uid]) -> Result<Vec<(u32, Vec<u8>)>, String> {
        if uids.is_empty() {
            return Err("an empty set of UIDs is a protocol error".to_owned());
        }
        let asked: Vec<u32> = uids.iter().map(|uid| uid.get()).collect();
        let name = self.open().name.clone();
        self.fetches.push((name, asked.clone()));
        let gone = self.expunged.clone();
        let at = self.opened.expect("a folder is examined first");
        self.folders[at]
            .messages
            .retain(|held| !gone.contains(&held.uid));
        let wanted = |held: &&Held| asked.contains(&held.uid) || self.extra.contains(&held.uid);
        Ok(self
            .open()
            .messages
            .iter()
            .filter(wanted)
            .map(|held| (held.uid, held.raw.clone().into_bytes()))
            .collect())
    }
}
