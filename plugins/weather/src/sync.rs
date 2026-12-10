//! One sync as a function: the credential it reads, the time and the feed's answer, to the
//! event learned.

use chrono::NaiveDateTime;
use prodrome_data::instant::datetime_of;

use crate::forecast::Forecast;

/// The actor of every event: the plugin.
pub const ACTOR: &str = "weather";

/// What a credential's name starts with: `PLUGIN_WEATHER_`, then the city.
const PREFIX: &str = "PLUGIN_WEATHER_";

/// What one request came back as: a status and a body, or the host's refusal.
pub type Fetched = Result<(u16, Vec<u8>), String>;

/// The city a credential names: the words of its label, each capitalised, so `ADA_TOWN` is
/// `Ada Town`. The host stores a label in upper case with `_` for spaces, so this is the nearest
/// spelling of the place that the key can be made from.
///
/// # Errors
/// The name is not `PLUGIN_WEATHER_` and a city.
pub fn place(credential: &str) -> Result<String, String> {
    let words = |city: &str| {
        let capitalised = city.split('_').map(|word| {
            let mut letters = word.chars();
            let first = letters.next().into_iter().flat_map(char::to_uppercase);
            first
                .chain(letters.flat_map(char::to_lowercase))
                .collect::<String>()
        });
        capitalised.collect::<Vec<_>>().join(" ")
    };
    match credential.strip_prefix(PREFIX) {
        Some(city) if !city.is_empty() => Ok(words(city)),
        _ => Err(format!("{credential} does not name a city")),
    }
}

/// The event that learns today's forecast of the one city `credentials` names, read through
/// `get`, as of `now`.
///
/// # Errors
/// Not exactly one credential, the request refused, the answer not a success or not a forecast,
/// or `now` outside the years the store holds.
pub fn sync(
    credentials: &[String],
    now: NaiveDateTime,
    get: &mut dyn FnMut(&str) -> Fetched,
) -> Result<Vec<u8>, String> {
    let [credential] = credentials else {
        return Err(format!(
            "expected the one city to read, got {credentials:?}"
        ));
    };
    let place = place(credential)?;
    let at = datetime_of(now).map_err(|refused| refused.to_string())?;
    let (status, body) = get(credential)?;
    if !(200..300).contains(&status) {
        return Err(format!("the feed answered HTTP {status}"));
    }
    Ok(Forecast::parse(&body)?.event(&place, ACTOR, at))
}
