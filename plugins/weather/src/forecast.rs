//! wttr.in's `j1` answer, read into today's range and slots, and the event that learns it.

use std::fmt::Display;
use std::str::FromStr;

use chrono::NaiveDate;
use prodrome_data::literal::{Datetime, Finite, Value, print_literal};
use serde::{Deserialize, Deserializer, de::Error as _};

/// Today at the forecast's place: its calendar day, range and three-hourly slots.
///
/// The feed spells each number as a string.
#[derive(Debug, Deserialize)]
pub struct Forecast {
    /// The day in the place's own calendar.
    date: NaiveDate,
    #[serde(rename = "mintempC", deserialize_with = "number")]
    low_c: i32,
    #[serde(rename = "maxtempC", deserialize_with = "number")]
    high_c: i32,
    hourly: Vec<Slot>,
}

#[derive(Debug, Deserialize)]
struct Slot {
    /// The feed spells the hour `0`, `300`, `600` and so on.
    #[serde(rename = "time", deserialize_with = "hour")]
    hour: u32,
    #[serde(rename = "tempC", deserialize_with = "number")]
    temp_c: i32,
    #[serde(rename = "chanceofrain", deserialize_with = "number")]
    rain_pct: u32,
    #[serde(rename = "precipMM", deserialize_with = "millimetres")]
    precip_mm: Finite,
    /// The feed's own words for the sky, none if it gave none.
    #[serde(rename = "weatherDesc", default)]
    desc: Vec<Words>,
}

#[derive(Debug, Deserialize)]
struct Words {
    #[serde(default)]
    value: String,
}

fn number<'de, D: Deserializer<'de>, T: FromStr<Err: Display>>(from: D) -> Result<T, D::Error> {
    let text = String::deserialize(from)?;
    text.trim().parse().map_err(D::Error::custom)
}

fn hour<'de, D: Deserializer<'de>>(from: D) -> Result<u32, D::Error> {
    number::<_, u32>(from).map(|time| time / 100)
}

/// A feed's `-0.0` is read as the zero a store prints.
fn millimetres<'de, D: Deserializer<'de>>(from: D) -> Result<Finite, D::Error> {
    let mm: f64 = number(from)?;
    Finite::new(mm + 0.0).map_err(D::Error::custom)
}

impl Forecast {
    /// The first day of the feed's answer.
    ///
    /// # Errors
    /// The body is not JSON, has no first day, or a field of it is missing or misshapen.
    pub fn parse(body: &[u8]) -> Result<Self, String> {
        #[derive(Deserialize)]
        struct Payload {
            weather: Vec<serde_json::Value>,
        }
        let unreadable = |why: &dyn Display| format!("the forecast could not be read: {why}");
        let payload: Payload = serde_json::from_slice(body).map_err(|why| unreadable(&why))?;
        let today =
            (payload.weather.into_iter().next()).ok_or_else(|| unreadable(&"no weather[0]"))?;
        serde_json::from_value(today).map_err(|why| unreadable(&why))
    }

    /// The key a place's forecast is stored under: `place/day`.
    #[must_use]
    pub fn key(&self, place: &str) -> String {
        format!("{place}/{}", self.date)
    }

    /// The event that learns it under `place`, at `at`, by `actor`, in the schema's field order.
    #[must_use]
    pub fn event(&self, place: &str, actor: &str, at: Datetime) -> Vec<u8> {
        let column =
            |cell: &dyn Fn(&Slot) -> Value| Value::Tuple(self.hourly.iter().map(cell).collect());
        let fields = [
            ("forecast", Value::str(self.key(place))),
            ("at", Value::Datetime(at)),
            ("actor", Value::str(actor)),
            ("low_c", Value::int(self.low_c.into())),
            ("high_c", Value::int(self.high_c.into())),
            ("hours", column(&|slot| Value::int(slot.hour.into()))),
            ("temps_c", column(&|slot| Value::int(slot.temp_c.into()))),
            ("rain_pct", column(&|slot| Value::int(slot.rain_pct.into()))),
            ("precip_mm", column(&|slot| Value::Float(slot.precip_mm))),
            (
                "descs",
                column(&|slot| {
                    let first = slot.desc.first();
                    Value::str(first.map_or("", |words| words.value.trim()))
                }),
            ),
        ];
        let fields = fields.map(|(name, value)| (name.to_owned(), value));
        print_literal(&Value::call("Learned", fields.into())).into_bytes()
    }
}
