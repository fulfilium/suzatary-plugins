# suzatary-plugins

The plugins a Suzatary deployment runs, each a WebAssembly component the host loads behind its
contract. The host is [suzatary-core](https://github.com/fulfilium/suzatary-core); this
repository holds the plugins, their tapes, the contract they are built against, and the
publication of their builds.

## Layout

    wit/                  the contract, vendored from core's app/wit/: the WIT, the reading
                          schemas, and contract.lock (core's commit and each file's sha256)
    plugins/<name>/       one bundle each: plugin.toml, src/, <name>.schema,
                          tapes/, README.md
    flake.nix             one package per plugin (.#<name>), .#check, the wasm32-wasip2 toolchain
    SHA256SUMS            the digests of each bundle's component and schema (a lookup has none)
    scripts/pr-scan.sh    the gate the maintainer runs before every merge

`plugins/ics` is the calendar: it reads secret iCal links and emits one item per occurrence.
`plugins/imap-mailbox` is the mail component: it pulls an IMAP account folder by folder, for the
bundles of the mail providers. `plugins/gmail` and `plugins/googlecalendar` read a Google account
over its REST API, through a grant the host signs in with: each README gives the `[[plugins]]` table
(reach, headers, grant) a deployment writes for it. `plugins/graphcalendar` reads a Microsoft
account's calendars over Microsoft Graph the same way, through a device-code grant.
`plugins/ntfy` and `plugins/fcm` are sinks: each renders one push object as one request, to the ntfy relay and to FCM.
`plugins/googlecalendarinsert` and `plugins/graphcalendarinsert` are sinks too: each renders one event object as one insert into a Google account's default calendar and a Microsoft account's.
`plugins/duckduckgo` is a lookup: it answers one web search from DuckDuckGo's HTML results page.
`plugins/microsoftmail` is the Microsoft 365 mail bundle: it runs the `imap-mailbox` component, and has
no crate of its own.

## Write a plugin

1. Clone this repository.
2. Copy a bundle under `plugins/` to `plugins/<name>/`, and name its crate and its library
   `<name>`. A bundle holds a manifest, a schema, a pure `sync.rs` with native tests, the guest
   glue in `lib.rs`, and at least one tape. Every directory under `plugins/` is a package of the
   flake, and a member of the workspace unless it has no `Cargo.toml` (`plugins/microsoftmail`).
3. Write the pure step from (cursor, answers) to (items, cursor), as `plugins/ics/src/sync.rs`
   does. Test it with `cargo test`.
4. Build the bundle with `nix build .#<name>`.
5. Run `nix run .#check -- plugins/<name>`, core's `plugin-check` over the bundle as this tree
   builds it. It passes when it prints an admission record.
6. Write the bundle's digests: `nix build .#sums && cp result SHA256SUMS`.
7. Open a pull request. CI runs every check of the flake (each bundle built and checked, the
   contract against its lock, `cargo test`, `cargo clippy -- -D warnings`, `cargo fmt --check`,
   SHA256SUMS against the build) and builds each bundle a second time to compare its bytes.

The WIT, the reading schemas and `plugin-check` are the whole interface to the host: you never
need to read Suzatary's code.

## What a plugin may depend on

The Prodrome's data crate and crates published on crates.io, nothing else. A plugin never
depends on a Suzatary crate. Where it needs one of the host's rules, we copy the rule and name
its original, as `plugins/ics/src/attendee_name.rs` does.

## Writing the words

A person, "we", a model or a running program acts. A project, a document, a plan, a file, a law
or an idea does not write, decide, promise, say or want. A text may describe, list, name, show or
hold what is in it. Prefer "we" for what the authors did and "you" for what the reader does.

- Wrong: "The plan moves the readers to the library."
- Right: "We move the readers to the library (stage 3)." Or: "The server refuses the write."

## Tapes

A tape is a recorded list of requests and answers in a bundle's `tapes/`, and stands in for the
network when `plugin-check` and the native tests replay the plugin. It is plain text, and every
byte of it is read before a merge. A tape recorded from a real account holds real names,
addresses and subjects: cut it down to synthetic data (invented names, `example.test` domains)
before you commit it.

## Versions

A version of a plugin is a tag `<name>-v<version>`, the version in its `Cargo.toml`, at a commit
whose `SHA256SUMS` holds its digests. Each push to `main` starts a workflow
(`.github/workflows/publication.yml`) that builds every bundle into the binary cache. In a
deployment, you name a bundle by that commit and those digests.

## The contract

`wit/` is core's `app/wit/` at the commit `wit/contract.lock` names, which we pin in the
flake's `suzatary-core` input. To move to a new contract, copy core's `app/wit/` at the new commit,
write its digests into the lock, and move the input's url with it; `nix flake check` refuses a
lock that does not match either side.

## Before a merge

The maintainer runs `scripts/pr-scan.sh <pr>` on the deployment's box, in a clone of this
repository. It reads every commit's files, message and identity and the pull request's text
against the deployment's private terms, and prints where each hit is, never the term. If it finds a hit, or does not run whole, we stop the
merge.
