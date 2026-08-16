# Modules

Rust organizes code with packages, crates, modules, and paths:

```text
package  a Cargo project described by Cargo.toml
crate    one compiled library or executable
module   a namespace inside a crate
path     a name that locates an item
```

Privacy controls which items can be used from outside their module.

## Packages contain crates

Create a package with Cargo:

```text
cargo new rust_hero
```

The default binary package contains:

```text
rust_hero/
├── Cargo.toml
└── src/
    └── main.rs
```

`Cargo.toml` describes the package. `src/main.rs` is the root of a binary crate.

A library package uses `src/lib.rs` as its library crate root:

```text
cargo new rust_hero --lib
```

One package can contain a library crate, multiple binary crates, examples,
tests, and benchmarks.

## A crate is one compilation unit

Rust begins compiling a crate at its root file:

```text
src/main.rs  binary crate root
src/lib.rs   library crate root
```

Every module included from that root becomes part of the same crate.

`crate` in a path refers to the current crate's root:

```rust
mod config {
    pub const PORT: u16 = 8080;
}

fn main() {
    println!("{}", crate::config::PORT);
}
```

## Define an inline module

The `mod` keyword creates a module:

```rust
mod math {
    pub fn double(number: i32) -> i32 {
        number * 2
    }
}

fn main() {
    println!("{}", math::double(21));
}
```

`math` is a namespace. The full path to the function is `math::double` from the
crate root.

Modules can be nested:

```rust
mod network {
    pub mod client {
        pub fn connect() {
            println!("connected");
        }
    }
}

fn main() {
    network::client::connect();
}
```

## Move a module into a file

Large modules usually live in separate files. Given this crate root:

```rust,ignore
// src/main.rs
mod config;

fn main() {
    println!("{}", config::port());
}
```

Rust loads the module from `src/config.rs`:

```rust,ignore
// src/config.rs
pub fn port() -> u16 {
    8080
}
```

The declaration `mod config;` does not import an external dependency. It tells
Rust that the `config` module is part of this crate and its contents are in
another file.

A module with child modules can use a directory:

```text
src/
├── main.rs
├── network.rs
└── network/
    ├── client.rs
    └── server.rs
```

```rust,ignore
// src/network.rs
pub mod client;
pub mod server;
```

The module tree comes from `mod` declarations, not from the filesystem alone.
A Rust file is ignored until the crate's module tree includes it.

## Items are private by default

Functions, structs, enums, constants, and modules are private unless marked
`pub`:

```rust,compile_fail
mod account {
    fn balance() -> u64 {
        100
    }
}

fn main() {
    println!("{}", account::balance());
}
```

The parent module cannot call the private child function.

Make the function public:

```rust
mod account {
    pub fn balance() -> u64 {
        100
    }
}

fn main() {
    println!("{}", account::balance());
}
```

Privacy creates an API boundary inside a crate. Private implementation details
can change without affecting callers.

## Public modules need public contents

Every segment of a path must be accessible:

```rust
mod network {
    pub mod client {
        pub fn connect() {
            println!("connected");
        }
    }
}

fn main() {
    network::client::connect();
}
```

For another crate to reach `network::client::connect`, all three items must be
public from the library crate root:

```rust,ignore
pub mod network {
    pub mod client {
        pub fn connect() {}
    }
}
```

Making a module public exposes the namespace. It does not automatically make
every item inside public.

## Struct fields have separate privacy

A public struct can contain private fields:

```rust
mod account {
    pub struct Account {
        name: String,
        balance: u64,
    }

    impl Account {
        pub fn new(name: String) -> Self {
            Self { name, balance: 0 }
        }

        pub fn name(&self) -> &str {
            &self.name
        }

        pub fn balance(&self) -> u64 {
            self.balance
        }
    }
}

fn main() {
    let account = account::Account::new(String::from("Ferris"));
    println!("{}: {}", account.name(), account.balance());
}
```

Private fields prevent callers from constructing invalid values or changing
state without using the type's methods.

Mark fields individually when direct access is part of the API:

```rust
pub struct Point {
    pub x: i32,
    pub y: i32,
}
# fn main() {}
```

## Enum variants inherit enum visibility

When an enum is public, its variants are public:

```rust
mod state {
    pub enum Status {
        Ready,
        Waiting,
    }
}

fn main() {
    let status = state::Status::Ready;

    match status {
        state::Status::Ready => println!("ready"),
        state::Status::Waiting => println!("waiting"),
    }
}
```

This differs from struct fields because callers need variants to construct and
match enum values.

## Use absolute and relative paths

An absolute path begins at the crate root:

```rust,ignore
crate::network::client::connect()
```

A relative path begins at the current module:

```rust,ignore
network::client::connect()
```

`self` explicitly refers to the current module. `super` refers to its parent:

```rust
mod kitchen {
    fn clean() {
        println!("cleaning kitchen");
    }

    mod oven {
        pub fn finish() {
            super::clean();
            println!("oven finished");
        }
    }

    pub fn run() {
        self::oven::finish();
    }
}

fn main() {
    kitchen::run();
}
```

Use `crate::` when a stable path from the root is clearest. Use `self::` and
`super::` when the relationship to nearby modules matters.

## Bring names into scope with `use`

`use` creates a shorter local name for a path:

```rust
mod network {
    pub mod client {
        pub fn connect() {
            println!("connected");
        }
    }
}

use network::client;

fn main() {
    client::connect();
}
```

For functions, importing the parent module often keeps the origin visible.
Types are commonly imported directly:

```rust
use std::collections::HashMap;

fn main() {
    let mut scores = HashMap::new();
    scores.insert("Ferris", 10);
}
```

Rename an import with `as` when names conflict:

```rust
use std::fmt::Result as FormatResult;
use std::io::Result as IoResult;

fn format_value() -> FormatResult {
    Ok(())
}

fn read_value() -> IoResult<()> {
    Ok(())
}

fn main() {
    let _ = format_value();
    let _ = read_value();
}
```

Group imports that share a prefix:

```rust
use std::{collections::HashMap, fs, io};

fn main() {
    let _: HashMap<i32, i32> = HashMap::new();
    let _ = fs::metadata(".");
    let _ = io::empty();
}
```

## Restrict visibility

`pub` is not all-or-nothing. Rust supports narrower visibility:

```text
pub             visible wherever the containing path is public
pub(crate)      visible anywhere in the current crate
pub(super)      visible in the parent module
pub(in path)    visible within a chosen ancestor module
```

```rust
mod service {
    pub(crate) fn start() {
        println!("service started");
    }
}

fn main() {
    service::start();
}
```

`pub(crate)` is useful for collaboration between internal modules without
making an item part of the library's public API.

## Re-export a public API

`pub use` makes a name available through a new public path:

```rust
mod internal {
    pub struct Client;

    impl Client {
        pub fn new() -> Self {
            Self
        }
    }
}

pub use internal::Client;

fn main() {
    let _client = Client::new();
}
```

The implementation can live in `internal`, while callers use the shorter
crate-root path `Client`.

Re-exports let a library organize files for maintainers without forcing that
same hierarchy into its public API.

## Separate a library from its executable

A package can contain both `src/lib.rs` and `src/main.rs`:

```text
src/
├── lib.rs
└── main.rs
```

Put reusable behavior in the library. Keep argument parsing, process setup, and
top-level output in the binary.

If the package is named `rust_hero`, the binary can use its library by package
name:

```rust,ignore
// src/lib.rs
pub fn greeting() -> &'static str {
    "hello"
}
```

```rust,ignore
// src/main.rs
fn main() {
    println!("{}", rust_hero::greeting());
}
```

Integration tests also use the library through this external path.

## Add an external crate

Dependencies are declared in `Cargo.toml`:

```toml
[dependencies]
serde = { version = "1", features = ["derive"] }
```

Code can then use the external crate by name:

```rust,ignore
use serde::{Deserialize, Serialize};

#[derive(Deserialize, Serialize)]
struct User {
    name: String,
}
```

Cargo resolves versions, downloads sources, compiles dependencies, and records
the selected versions in `Cargo.lock`.

A Cargo package and a Rust crate are related but not identical. The package is
the project distributed by Cargo. A package may build more than one crate.

## The prelude imports common names

Rust automatically brings a small standard prelude into every module. That is
why types and traits such as `Option`, `Result`, `String`, `Vec`, `Iterator`,
and `IntoIterator` are usually available without `use` statements.

Other standard-library items require an import:

```rust
use std::collections::HashMap;
use std::fs::File;
# fn main() {}
```

An unresolved name often means that the item is not in scope, the path is
wrong, the module is private, or the dependency is missing.

## Keep the public surface deliberate

Do not add `pub` merely to silence a privacy error. Decide whether the item is
part of the crate's supported interface.

A small public module can use many private helpers:

```rust
mod parser {
    pub fn parse(text: &str) -> Vec<&str> {
        split(text)
    }

    fn split(text: &str) -> Vec<&str> {
        text.split_whitespace().collect()
    }
}

fn main() {
    println!("{:?}", parser::parse("fast clear rust"));
}
```

Callers depend on `parse`, while `split` remains free to change. Privacy is not
only access control; it is a tool for keeping APIs small and maintainable.
