# suzatary-plugins

The plugins a Suzatary deployment runs, each a WebAssembly component the host loads behind its
contract. The host is [suzatary-core](https://github.com/fulfilium/suzatary-core); this
repository holds the plugins, their tapes, the contract they are built against, and the
publication of their builds.

## Layout

    wit/                  the contract, vendored from core's app/wit/: the WIT, the reading
                          schemas, and contract.lock (core's commit and each file's sha256)
    plugins/<name>/       one bundle each: plugin.toml, src/, tapes/, README.md, a
                          schema file and tests/ (googlecalendar has none)
    flake.nix             one package per plugin (.#<name>), .#check, the wasm32-wasip2 toolchain
    SHA256SUMS            the digests of each bundle's component and schema
    scripts/pr-scan.sh    the gate the maintainer runs before every merge

`plugins/ics` is the calendar: it reads secret iCal links and emits one event per occurrence.
`plugins/imap-mailbox` is the mail component: it pulls an IMAP account folder by folder, for the
`microsoftmail` bundle. `plugins/gmail` and `plugins/googlecalendar` read a Google account
over its REST API, through a grant the host signs in with: each README gives the `[[plugins]]` table
(reach, headers, grant) for it.
`plugins/graphcalendar` reads a Microsoft account's calendars over Microsoft Graph the same way, through a device-code grant.
A bundle's `[setup]` holds what Settings writes that table from: the origins, the headers, the
parameters to ask for and the steps, one for each secret, choice, client or sign-in.
`plugins/ntfy` and `plugins/fcm` are sinks: each renders one push object as one request, to the ntfy relay and to FCM.
`plugins/googlecalendarinsert` and `plugins/graphcalendarinsert` are sinks too: each renders one event object as one insert into a Google account's default calendar and a Microsoft account's.
`plugins/weather` is a source: it reads one city's forecast from wttr.in.
`plugins/microsoftmail` is the Microsoft 365 mail bundle: it runs the `imap-mailbox` component, and has
no crate of its own.

## Write a plugin

1. Clone this repository.
2. Copy a bundle of the same kind under `plugins/` to `plugins/<name>/`. A bundle holds a
   manifest, a schema, the crate's `src/`, `tests/` with a contract test
   (`tests/contract.rs`), and at least one tape. The flake reads the crate's name and version
   from `Cargo.toml`. Every directory under `plugins/` is a package of the flake, and a member
   of the workspace unless it has no `Cargo.toml` (`plugins/microsoftmail`).
   In `plugin.toml`, `does` is one line saying what the bundle does for the person; the app's
   Settings page names a connection by it. Where the `[setup]` asks for a label, write `{label}`
   for that label (`Weather for {label}`); otherwise the host adds what tells two connections
   apart in brackets after the line, so word it to read well with them.
3. Write the plugin's pure step in its own module of `src/`, with the guest glue in `lib.rs`:
   `sync.rs` in `plugins/ics` and `plugins/weather`, `pull.rs` in `plugins/gmail`, `render.rs` in
   `plugins/ntfy`. Test it with `cargo test`.
4. Build the bundle with `nix build .#<name>`.
5. Run `nix run .#check -- plugins/<name>`, core's `plugin-check` over the bundle as this tree
   builds it. It passes when it prints an admission record.
6. Write the bundle's digests: `nix build .#sums && cp result SHA256SUMS`.
7. Open a pull request. CI runs every check of the flake (each bundle built and checked, the
   contract against its lock, the test of `scripts/pr-scan.sh`, `cargo test`,
   `cargo clippy --all-targets -- -D warnings`, `cargo fmt --check`, SHA256SUMS against the
   build) and builds each bundle a second time to compare its bytes. A second job compares
   SHA256SUMS with the build on x86_64-linux and on aarch64-linux.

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
network when `plugin-check` replays the plugin. It is plain text, and every
byte of it is read before a merge. A tape recorded from a real account holds real names,
addresses and subjects: cut it down to synthetic data (invented names, `example.test` domains)
before you commit it.

## Versions

Each push to `main` starts a workflow (`.github/workflows/publication.yml`) that builds every
bundle into the binary cache. In a deployment, you name a bundle by a commit of this repository
and the digests its `SHA256SUMS` holds.

## The contract

The contract is `suzatary:plugin@0.8.1` (`wit/plugin.wit`). `tests/contract.rs` of each crate
that has tests holds the plugin's output to the vendored `wit/` files.

`wit/` is core's `app/wit/` at the commit `wit/contract.lock` names, which we pin in the
flake's `suzatary-core` input. To move to a new contract, copy core's `app/wit/` at the new commit,
write its digests into the lock, and move the input's url with it; `nix flake check` refuses a
lock that does not match either side.

## Before a merge

The maintainer runs `scripts/pr-scan.sh <pr>` on the deployment's box, in a clone of this
repository. It reads every commit's files, message and identity and the pull request's text
against the deployment's private terms, and prints where each hit is, never the term. If it finds a hit, or does not run whole, we stop the
merge.
