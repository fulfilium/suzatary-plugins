//! Suzatary's Google Calendar insert plugin: a `sink` that renders one event object,
//! `wit/schemas/event.schema`, as one insert into the signed-in account's default calendar.
//!
//! `guest` is the one module that touches the component model; `render` is plain Rust tested
//! natively.

#![deny(unsafe_code)]

pub mod render;

/// The component's side: the world's `render`, over [`render::render`].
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
            path: "../../wit/v0.7",
            world: "suzatary:plugin/sink@0.7.0",
        });
    }

    use bindings::exports::suzatary::plugin::render::{Guest, Header, Method, Request};

    struct Insert;

    impl Guest for Insert {
        fn render(object: Vec<u8>) -> Result<Vec<Request>, String> {
            let post = crate::render::render(&object)?;
            Ok(vec![Request {
                method: Method::Post,
                url: post.url,
                headers: vec![Header {
                    name: "Content-Type".to_owned(),
                    value: "application/json".to_owned(),
                }],
                body: post.body,
                grant: Some(crate::render::GRANT.to_owned()),
            }])
        }
    }

    bindings::export!(Insert with_types_in bindings);
}
