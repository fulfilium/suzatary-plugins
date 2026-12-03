//! Every integration test of this crate as one binary. A file under `tests/` that is not a module
//! here does not run.

#[path = "calendar.rs"]
mod calendar;
#[path = "contract.rs"]
mod contract;
#[path = "tapes.rs"]
mod tapes;
