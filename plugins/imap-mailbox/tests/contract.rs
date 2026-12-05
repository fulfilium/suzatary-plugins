//! What the host reads of the bundle: the manifest names files it holds, and the schema the
//! manifest requires of every bundle is one the host admits.

use prodrome_declared::Declaration;

#[test]
fn the_bundles_schema_is_one_the_host_admits() {
    let schema = include_str!("../imap-mailbox.schema");
    Declaration::admit(schema).unwrap_or_else(|refused| panic!("{refused}"));
}
