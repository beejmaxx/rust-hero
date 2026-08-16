# Errors

Rust separates recoverable failure from violated assumptions:

```text
Result<T, E>   caller may handle or propagate failure
panic!         current execution cannot continue under its assumptions
```

Use types to prevent invalid states when practical, `Result` for expected
failure, and panic for bugs or unrecoverable invariant violations.

## Propagation

`?` returns early on error and unwraps the success value:

```rust
use std::num::ParseIntError;

fn double(text: &str) -> Result<u32, ParseIntError> {
    let number = text.parse::<u32>()?;
    Ok(number * 2)
}

fn main() {
    println!("{:?}", double("21"));
}
```

The enclosing function must return a compatible residual type. `?` does not
log, panic, or discard the error.

## Error types

Define an enum when callers need to distinguish failure categories:

```rust
use std::fmt;
use std::num::ParseIntError;

#[derive(Debug)]
enum ConfigError {
    Missing,
    Invalid(ParseIntError),
}

impl fmt::Display for ConfigError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Missing => write!(formatter, "missing port"),
            Self::Invalid(_) => write!(formatter, "port is not an integer"),
        }
    }
}

impl std::error::Error for ConfigError {
    fn source(&self) -> Option<&(dyn std::error::Error + 'static)> {
        match self {
            Self::Invalid(error) => Some(error),
            Self::Missing => None,
        }
    }
}

impl From<ParseIntError> for ConfigError {
    fn from(error: ParseIntError) -> Self {
        Self::Invalid(error)
    }
}

fn parse_port(value: Option<&str>) -> Result<u16, ConfigError> {
    let text = value.ok_or(ConfigError::Missing)?;
    Ok(text.parse()?)
}

fn main() {
    println!("{:?}", parse_port(Some("8080")));
}
```

`Debug` serves developers. `Display` gives a concise user-facing description.
`Error::source` preserves the lower-level cause. `From` allows `?` to convert a
source error into the function's error type.

## Context

Add context at the layer that knows what the operation meant:

```rust
use std::fs;
use std::io;
use std::path::{Path, PathBuf};

#[derive(Debug)]
struct ReadConfigError {
    path: PathBuf,
    source: io::Error,
}

fn read_config(path: &Path) -> Result<String, ReadConfigError> {
    fs::read_to_string(path).map_err(|source| ReadConfigError {
        path: path.to_owned(),
        source,
    })
}

fn main() {
    if let Err(error) = read_config(Path::new("missing.toml")) {
        println!("{}: {}", error.path.display(), error.source);
    }
}
```

The file API knows an I/O operation failed. `read_config` knows it was reading
a configuration path and can preserve that path without flattening the source
error into a string.

## Boundaries

Libraries usually expose structured errors. Applications may erase several
error types at a top-level boundary:

```rust,no_run
use std::error::Error;
use std::fs;

fn run() -> Result<(), Box<dyn Error>> {
    let text = fs::read_to_string("config.txt")?;
    let number = text.trim().parse::<u32>()?;
    println!("{number}");
    Ok(())
}

fn main() -> Result<(), Box<dyn Error>> {
    run()
}
```

`Box<dyn Error>` is convenient when the immediate caller only reports failure.
It is less useful in a library API when callers need exhaustive decisions.

## Recovery

Handle an error only where enough information exists to recover:

```rust
use std::fs;
use std::io::{self, ErrorKind};

fn load() -> io::Result<String> {
    match fs::read_to_string("settings.txt") {
        Ok(text) => Ok(text),
        Err(error) if error.kind() == ErrorKind::NotFound => {
            Ok(String::from("default=true"))
        }
        Err(error) => Err(error),
    }
}

fn main() {
    println!("{:?}", load());
}
```

Logging an error and returning it can produce duplicate reports. Decide which
layer owns recovery, context, and final presentation.

## Panics

Panic when the program reaches a state that violates an internal assumption and
cannot be represented as an ordinary caller decision:

```rust
fn percentage(value: u8) -> u8 {
    assert!(value <= 100, "percentage out of range");
    value
}

fn main() {
    println!("{}", percentage(80));
}
```

Indexing and `unwrap` also panic when their assumptions fail. They are suitable
when earlier validation or construction proves success; otherwise return or
propagate the failure.

Use `expect` to state the invariant:

```rust
fn main() {
    let value = "42"
        .parse::<u32>()
        .expect("the literal 42 must be a valid u32");

    println!("{value}");
}
```

## Assertions

Assertions document and enforce invariants:

| Macro | Builds | Use |
|---|---|---|
| `assert!`, `assert_eq!` | all | required invariant |
| `debug_assert!`, `debug_assert_eq!` | debug by default | expensive internal check |

Do not rely on `debug_assert!` for memory safety or input validation because it
may be absent in optimized builds.

## Unreachable states

Model alternatives with enums and match exhaustively. Use `unreachable!` only
when a condition outside the type system proves an arm impossible:

```rust
fn digit(character: char) -> u32 {
    match character.to_digit(10) {
        Some(value) => value,
        None => unreachable!("digit called only after ASCII digit validation"),
    }
}
```

If external input can reach the branch, it is not unreachable. Return an error
instead.

## Cleanup

Rust drops owned values during normal return, `?` propagation, and unwinding
panics. RAII guards therefore release locks, files, and temporary resources
without manual cleanup paths.

Aborting panics do not unwind. Destructors are not a substitute for explicitly
committing externally visible work such as flushing a durable transaction.

## Design

For each failure, decide:

1. Can the type prevent it?
2. Can the immediate caller recover?
3. Which information supports that decision?
4. Which layer can add meaningful context?
5. Is failure expected, or does it reveal a bug?

The resulting error type should preserve those answers without exposing
irrelevant implementation detail.
