//! One search: the request for a query, and the hits read from the page that answers it.

use percent_encoding::{NON_ALPHANUMERIC, percent_decode_str, utf8_percent_encode};

/// The most hits one answer holds, which is what the host accepts.
const MOST_HITS: usize = 10;

/// The class of each result's title link, which opens a block of the page.
const TITLE: &str = "class=\"result__a\"";
/// The class of the link that holds a result's snippet.
const SNIPPET: &str = "class=\"result__snippet\"";

/// One page found: the shape the host's `hit` record has.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Hit {
    pub title: String,
    pub url: String,
    pub snippet: String,
}

/// The one request a query makes.
#[must_use]
pub fn request_url(query: &str) -> String {
    format!(
        "https://html.duckduckgo.com/html/?q={}",
        utf8_percent_encode(query, NON_ALPHANUMERIC)
    )
}

/// Answer `query` through `get`, which sends one GET and returns the status and body, or the
/// host's refusal.
pub fn ask(
    query: &str,
    get: &mut impl FnMut(String) -> Result<(u16, Vec<u8>), String>,
) -> Result<Vec<Hit>, String> {
    let (status, body) = get(request_url(query))?;
    if status != 200 {
        return Err(format!("the search answered HTTP {status}"));
    }
    Ok(hits(&String::from_utf8_lossy(&body)))
}

/// The hits of a results page, in page order: each block after the first that starts with a title
/// link, kept when its URL is `http` or `https` and its title is not empty.
fn hits(page: &str) -> Vec<Hit> {
    page.split(TITLE)
        .skip(1)
        .filter_map(hit)
        .take(MOST_HITS)
        .collect()
}

fn hit(block: &str) -> Option<Hit> {
    let href = between(block, "href=\"", "\"")?;
    let url = link(href);
    let (_, after_open) = block.split_once('>')?;
    let title = text(until_close(after_open));
    let snippet = block
        .split_once(SNIPPET)
        .and_then(|(_, rest)| rest.split_once('>'))
        .map_or_else(String::new, |(_, inner)| text(until_close(inner)));
    let web = url.starts_with("http://") || url.starts_with("https://");
    (web && !title.is_empty()).then_some(Hit {
        title,
        url,
        snippet,
    })
}

/// The page a result's `href` leads to: the search engine's redirect names it in `uddg`,
/// percent-encoded;
/// any other `href` is the page itself.
fn link(href: &str) -> String {
    match href.split_once("uddg=") {
        Some((_, rest)) => {
            let encoded = rest
                .split_once('&')
                .map_or(rest, |(url, _)| url)
                .replace('+', " ");
            percent_decode_str(&encoded)
                .decode_utf8_lossy()
                .into_owned()
        }
        None => href.replace("&amp;", "&"),
    }
}

fn between<'a>(text: &'a str, open: &str, close: &str) -> Option<&'a str> {
    let (_, rest) = text.split_once(open)?;
    rest.split_once(close).map(|(inside, _)| inside)
}

/// What an anchor holds: up to its `</a>`, or a table cell's `</td>` when that comes first.
fn until_close(html: &str) -> &str {
    let end = [html.find("</a>"), html.find("</td>")]
        .into_iter()
        .flatten()
        .min()
        .unwrap_or(html.len());
    &html[..end]
}

/// HTML as text: tags removed, the five entities a results page uses decoded, whitespace runs
/// collapsed to one space.
fn text(html: &str) -> String {
    const ENTITIES: [(&str, char); 5] = [
        ("&amp;", '&'),
        ("&lt;", '<'),
        ("&gt;", '>'),
        ("&quot;", '"'),
        ("&#39;", '\''),
    ];
    let mut plain = String::new();
    let mut rest = html;
    while let Some(c) = rest.chars().next() {
        if c == '<' {
            rest = rest.split_once('>').map_or("", |(_, after)| after);
            continue;
        }
        let entity = ENTITIES
            .iter()
            .find_map(|(name, decoded)| rest.strip_prefix(name).map(|after| (*decoded, after)));
        if let Some((decoded, after)) = entity {
            plain.push(decoded);
            rest = after;
        } else {
            plain.push(c);
            rest = &rest[c.len_utf8()..];
        }
    }
    plain.split_whitespace().collect::<Vec<_>>().join(" ")
}
