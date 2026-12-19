//! Suzatary's duckduckgo plugin: a `lookup` that answers a web search from the search engine's HTML
//! results page.
//!
//! `guest` is the one module that touches the component model; `search` is plain Rust, checked by
//! the bundle's tapes.

#![deny(unsafe_code)]

pub mod search;

/// The component's side: the world's `fetch`, lent to [`search::ask`].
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
            world: "suzatary:plugin/lookup@0.8.1",
        });
    }

    use bindings::exports::suzatary::plugin::ask::{Guest, Hit};
    use bindings::suzatary::plugin::fetch::{Request, Target, fetch};

    struct DuckDuckGo;

    impl Guest for DuckDuckGo {
        fn ask(query: String) -> Result<Vec<Hit>, String> {
            let mut get = |url: String| {
                let request = Request {
                    target: Target::Url(url),
                    headers: Vec::new(),
                };
                fetch(&request).map(|response| (response.status, response.body))
            };
            let hits = crate::search::ask(&query, &mut get)?;
            Ok(hits
                .into_iter()
                .map(|hit| Hit {
                    title: hit.title,
                    url: hit.url,
                    snippet: hit.snippet,
                })
                .collect())
        }
    }

    bindings::export!(DuckDuckGo with_types_in bindings);
}
