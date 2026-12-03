//! A copy of suzatary-core's `app/address/src/attendee_name.rs`, with the `holds_address` of its `email.rs`, at the commit `wit/contract.lock` names.

use std::sync::LazyLock;

use regex::Regex;

/// The most characters of one attendee's name.
pub const MAX_NAME: usize = 200;

/// Trimmed text that is not empty, at most [`MAX_NAME`] characters, holding nothing the application
/// reads as an email address: an attendee's name and never a way to reach them.
#[derive(Debug, Clone, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct AttendeeName(String);

/// Why a text is not an attendee's name.
#[derive(Debug, Clone, Copy, PartialEq, Eq, thiserror::Error)]
pub enum NotAName {
    #[error("an attendee's name is empty")]
    Empty,
    #[error("an attendee's name holds an email address")]
    Address,
    #[error("an attendee's name is longer than {MAX_NAME} characters")]
    TooLong,
}

impl AttendeeName {
    pub fn parse(text: &str) -> Result<Self, NotAName> {
        let text = text.trim();
        if text.is_empty() {
            return Err(NotAName::Empty);
        }
        if holds_address(text) {
            return Err(NotAName::Address);
        }
        if text.chars().count() > MAX_NAME {
            return Err(NotAName::TooLong);
        }
        Ok(Self(text.to_owned()))
    }

    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }
}

static EMAIL: LazyLock<Regex> = LazyLock::new(|| {
    let word = r"\p{L}\p{M}\p{N}";
    let atext = format!(r"{word}!#$%&'*+=?^_`{{|}}~.\-．");
    let invisible = r"\p{Cf}";
    let white = r"\p{Z}\p{Cc}";
    let gap = format!("[{white}{invisible}]");
    let at = "[@＠﹫]";
    let local = format!(r#""(?:[^"\\]|\\(?s:.))*"|[{atext}][{atext}{invisible}]*"#);
    let label = format!(r"{invisible}*[{word}\-][{word}\-{invisible}]*");
    let names = format!(r"{label}(?:[.．。｡]{label})+");
    let literal = r"\[(?:[Ii][Pp][Vv]6:)?[0-9A-Fa-f]*[.:][0-9A-Fa-f:.]*\]";
    Regex::new(&format!(
        "(?:{local})(?:(?P<tight>{at})|(?P<spaced>{gap}*[{white}]{invisible}*{at}{gap}*|{at}{invisible}*[{white}]{gap}*))(?P<domain>{names}|{literal})"
    ))
    .expect("a literal pattern")
});

/// Whether `text` holds an address. The pattern has no anchor, so a text that holds none has no
/// part that holds one.
fn holds_address(text: &str) -> bool {
    EMAIL.is_match(text)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_name_is_trimmed_and_bounded_in_characters() {
        let parsed = |text: &str| AttendeeName::parse(text).map(|name| name.as_str().len());
        assert_eq!(
            AttendeeName::parse("  Ada ").map(|name| name.as_str().to_owned()),
            Ok("Ada".to_owned())
        );
        assert_eq!(parsed(&"a".repeat(MAX_NAME)), Ok(MAX_NAME));
        assert_eq!(parsed(&format!("{} ", "a".repeat(MAX_NAME))), Ok(MAX_NAME));
        assert_eq!(parsed(&"a".repeat(MAX_NAME + 1)), Err(NotAName::TooLong));
        assert_eq!(parsed(&"é".repeat(MAX_NAME)), Ok(2 * MAX_NAME));
        assert_eq!(parsed(&"é".repeat(MAX_NAME + 1)), Err(NotAName::TooLong));
        assert_eq!(parsed(" \t "), Err(NotAName::Empty));
        let address = format!("{}@{}", "mira", "example.invalid");
        assert_eq!(parsed(&format!("Mira <{address}>")), Err(NotAName::Address));
    }
}
