//! Suzatary's fcm plugin: a `sink` that renders one push object, `wit/schemas/push.schema`, as
//! one FCM v1 message.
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

    struct Fcm;

    impl Guest for Fcm {
        fn render(object: Vec<u8>) -> Result<Vec<Request>, String> {
            let post = crate::render::render(&object)?;
            Ok(vec![Request {
                method: Method::Post,
                url: post.url,
                headers: post
                    .headers
                    .into_iter()
                    .map(|(name, value)| Header {
                        name: name.to_owned(),
                        value,
                    })
                    .collect(),
                body: post.body,
                grant: Some(crate::render::GRANT.to_owned()),
            }])
        }
    }

    bindings::export!(Fcm with_types_in bindings);
}
