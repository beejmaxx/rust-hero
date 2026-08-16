# Cargo

Cargo builds Rust packages, resolves dependencies, runs tools, and records
reproducible dependency versions.

```sh
cargo new hello
cd hello
cargo run
```

`cargo new` creates a package containing a manifest and a default binary crate.

## Layout

A conventional package begins as:

```text
hello/
├── Cargo.toml
├── Cargo.lock
└── src/
    └── main.rs
```

`src/main.rs` is the default binary target. `src/lib.rs` is the default library
target. One package may contain both, plus additional targets:

```text
src/bin/tool.rs       another binary
examples/demo.rs      example target
tests/api.rs          integration test
benches/throughput.rs benchmark target
```

## Manifests

`Cargo.toml` describes the package:

```toml
[package]
name = "hello"
version = "0.1.0"
edition = "2024"

[dependencies]
```

The manifest controls metadata, targets, dependencies, features, profiles, and
workspace membership. Commit it with the source.

## Commands

| Command | Action |
|---|---|
| `cargo check` | type-check without producing the final executable |
| `cargo build` | compile a debug build |
| `cargo run` | build and run a binary |
| `cargo test` | build and run tests and doctests |
| `cargo doc --open` | build and open local API documentation |
| `cargo clippy` | run additional lints |
| `cargo fmt` | format the package |

Use `--release` for optimized builds. Release mode changes optimization and
debug settings; it should not change program meaning.

Many commands accept `--package`, `--bin`, `--example`, or `--test` to select a
target. Add `--` before arguments intended for the compiled program or test
harness:

```sh
cargo run -- input.txt
cargo test parser -- --nocapture
```

## Dependencies

Add a registry dependency with a compatible version requirement:

```toml
[dependencies]
serde = { version = "1", features = ["derive"] }
```

Cargo can also use paths and Git repositories:

```toml
[dependencies]
local_core = { path = "../local_core" }
```

Use crates.io releases for published libraries when practical. Git dependencies
are useful for unreleased revisions but make the source location part of the
build contract.

Development-only and build-script dependencies have separate tables:

```toml
[dev-dependencies]
tempfile = "3"

[build-dependencies]
cc = "1"
```

## Lockfiles

`Cargo.lock` records the exact resolved package versions. Commit it for
applications and binaries so builds share a resolution. Libraries commonly
leave it out because their users resolve the library with a larger dependency
graph.

`cargo update` refreshes versions allowed by the manifest. Changing a version
requirement changes which releases Cargo may select; changing the lockfile
records the selected result.

## Features

Features enable optional conditional code and dependencies:

```toml
[features]
default = []
json = ["dep:serde_json"]

[dependencies]
serde_json = { version = "1", optional = true }
```

Build with a feature using:

```sh
cargo build --features json
```

Features are additive: enabling two features should not disable behavior from
either one. Avoid making mutually exclusive configurations when ordinary types
or separate packages would express the choice more reliably.

## Workspaces

A workspace manages several packages with one lockfile and target directory:

```toml
[workspace]
resolver = "3"
members = ["core", "cli", "server"]
```

Run a command for the entire workspace or one package:

```sh
cargo test --workspace
cargo run --package cli
```

Workspace dependencies centralize commonly shared versions:

```toml
[workspace.dependencies]
serde = { version = "1", features = ["derive"] }
```

Members opt in with `serde.workspace = true`.

## Profiles

Profiles configure compilation modes:

```toml
[profile.release]
lto = "thin"
strip = "debuginfo"
```

The default `dev` profile prioritizes compilation speed and debugging. The
default `release` profile prioritizes runtime performance. Measure before
adding profile tuning.

## Metadata

Inspect Cargo's resolved view without parsing the manifest yourself:

```sh
cargo metadata --format-version 1
cargo tree
```

`cargo tree` explains which package introduced a dependency and which features
are active. `cargo metadata` provides structured package and target data for
tools.
