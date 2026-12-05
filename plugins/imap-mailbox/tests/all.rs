//! Every integration test of this crate as one binary. A file under `tests/` that is not a module
//! here does not run.

#[path = "contract.rs"]
mod contract;
#[path = "laws.rs"]
mod laws;
#[path = "scripted.rs"]
mod scripted;
#[path = "tapes.rs"]
mod tapes;
