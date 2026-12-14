//! The contract as `wit/` vendors it: what an event must be for the host to admit it, and the
//! registers core reads the store by.

use chrono::NaiveDateTime;
use prodrome_data::event::{canonical, parse_event};
use prodrome_data::schema::Schema as _;
use prodrome_declared::{Declaration, Declared};
use weather::sync::sync;

/// The weather store's reading schema.
const WEATHER: &str = include_str!("../../../wit/schemas/weather.schema");

/// The table the host runs the component as.
const TABLE: &str = "weather";

/// The registers core reads a weather store by.
const REGISTERS: [&str; 7] = [
    "descs",
    "high_c",
    "hours",
    "low_c",
    "precip_mm",
    "rain_pct",
    "temps_c",
];

/// A feed's day, with the dry slot's precipitation as a feed can spell it: `-0.0`.
const FEED: &str = r#"{"weather": [{"date": "2026-12-01", "mintempC": "3", "maxtempC": "9",
    "hourly": [{"time": "0", "tempC": "3", "chanceofrain": "10", "precipMM": "-0.0",
    "weatherDesc": [{"value": "Clear "}]}]}]}"#;

/// The event a sync learns is one of the weather schema, prints back to its own bytes, says the
/// plugin wrote it, and writes a feed's `-0.0` as `0.0`.
#[test]
fn the_event_is_one_the_host_admits() {
    let schema = Declaration::admit(WEATHER).unwrap_or_else(|refused| panic!("{refused}"));
    for name in REGISTERS {
        assert!(schema.register(name).is_some(), "no register {name}");
    }
    let now = NaiveDateTime::parse_from_str("2026-12-01 09:00", "%Y-%m-%d %H:%M").expect("a time");
    let credentials = ["PLUGIN_WEATHER_ADA_TOWN".to_owned()];
    let bytes = sync(TABLE, &credentials, now, &mut |_| {
        Ok((200, FEED.as_bytes().to_vec()))
    })
    .unwrap_or_else(|refused| panic!("{refused}"));
    let text = String::from_utf8(bytes).expect("an event is text");
    let event: Declared = parse_event(&schema, &text).unwrap_or_else(|refused| panic!("{refused}"));
    assert_eq!(canonical(&event), text);
    assert_eq!(event.actor().as_str(), TABLE);
    assert_eq!(event.key().as_ref(), "Ada Town/2026-12-01");
    assert!(text.contains("precip_mm=(0.0,)"), "{text}");
}

/// A component run as another table takes that table's name for its actor and its credential's
/// namespace, and refuses a credential of the bundle's own name.
#[test]
fn the_table_gives_the_actor_and_the_namespace() {
    let now = NaiveDateTime::parse_from_str("2026-12-01 09:00", "%Y-%m-%d %H:%M").expect("a time");
    let mut feed = |_: &str| Ok((200, FEED.as_bytes().to_vec()));
    let own = ["PLUGIN_FORECAST_ADA_TOWN".to_owned()];
    let bytes =
        sync("forecast", &own, now, &mut feed).unwrap_or_else(|refused| panic!("{refused}"));
    let text = String::from_utf8(bytes).expect("an event is text");
    assert!(text.contains("actor='forecast'"), "{text}");
    let bundles = ["PLUGIN_WEATHER_ADA_TOWN".to_owned()];
    assert!(sync("forecast", &bundles, now, &mut feed).is_err());
}
