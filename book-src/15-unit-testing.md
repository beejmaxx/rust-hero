# Testing

Tests are Rust functions that execute contracts against examples. They use the
same types, ownership rules, and module system as production code.

## Unit tests

Place unit tests beside the code they exercise:

```rust
pub fn double(number: i32) -> i32 {
    number * 2
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn doubles_positive_numbers() {
        assert_eq!(double(21), 42);
    }
}

fn main() {
    println!("{}", double(2));
}
```

`#[cfg(test)]` compiles the module only for test builds. Unit tests can access
private items in their parent module.

## Assertions

Core assertion macros include:

```rust
fn main() {
    let values = [10, 20, 30];

    assert!(values.contains(&20));
    assert_eq!(values.len(), 3);
    assert_ne!(values[0], values[1]);
}
```

Add a message when failure needs domain context:

```rust
fn main() {
    let balance = 10;
    assert!(balance >= 0, "balance must be nonnegative: {balance}");
}
```

`assert_eq!` and `assert_ne!` require `Debug` plus equality traits and borrow
their arguments rather than consuming them.

## Results

A test may return `Result`, allowing `?` to propagate setup and operation
failures:

```rust
use std::num::ParseIntError;

fn parse(text: &str) -> Result<u32, ParseIntError> {
    text.parse()
}

#[test]
fn parses_number() -> Result<(), ParseIntError> {
    let number = parse("42")?;
    assert_eq!(number, 42);
    Ok(())
}

fn main() {}
```

This preserves the original error instead of panicking at an intermediate
`unwrap`.

## Panics

Use `should_panic` only when panic is the intended contract:

```rust
fn require_positive(number: i32) {
    assert!(number > 0, "number must be positive");
}

#[test]
#[should_panic(expected = "number must be positive")]
fn rejects_zero() {
    require_positive(0);
}

fn main() {}
```

The expected substring prevents an unrelated panic from satisfying the test.
For recoverable failures, assert on `Result` instead.

## Tables

Use a table of cases when one rule should hold for several inputs:

```rust
fn is_even(number: i32) -> bool {
    number % 2 == 0
}

#[test]
fn classifies_parity() {
    let cases = [(0, true), (1, false), (2, true), (-3, false)];

    for (input, expected) in cases {
        assert_eq!(is_even(input), expected, "input: {input}");
    }
}

fn main() {}
```

Keep the failing input in the message so one bad case is immediately visible.

## Integration tests

Files under `tests/` compile as separate crates and use only the public API:

```text
src/lib.rs
tests/public_api.rs
```

```rust,ignore
use my_crate::double;

#[test]
fn public_double_works() {
    assert_eq!(double(21), 42);
}
```

Integration tests verify that modules, visibility, and exported types form a
usable external contract. Shared helpers can live in `tests/common/mod.rs` so
Cargo does not treat the helper itself as a test crate.

## Doctests

Documentation examples are tests of public usage:

```rust,ignore
/// Doubles a number.
///
/// ```
/// use my_crate::double;
/// assert_eq!(double(21), 42);
/// ```
pub fn double(number: i32) -> i32 {
    number * 2
}
```

Doctests keep examples synchronized with signatures and imports.

## Organization

Test behavior rather than private steps. A useful test states:

```text
given input and state
when one public operation occurs
then observable output or state satisfies the contract
```

Small private functions may be tested directly when their edge cases are
substantial, but tests coupled to every internal call make refactoring harder.

## Isolation

Tests may run concurrently and in any order. Avoid shared writable global
state, fixed temporary filenames, ports assumed to be free, and dependence on
the current time.

Construct fresh state per test. Use temporary directories and controllable
clock or random sources when external state is part of the behavior.

## Commands

Run all tests or filter by name:

```sh
cargo test
cargo test parser
cargo test -- --nocapture
```

Mark slow or environment-dependent tests ignored:

```rust
#[test]
#[ignore = "requires external service"]
fn service_round_trip() {
    // ...
}

fn main() {}
```

Run ignored tests deliberately with `cargo test -- --ignored`.

## Failures

A good failure reports the differing values and the operation that produced
them. Prefer direct equality on structured values over comparisons of formatted
debug strings.

When a regression is found:

1. write the smallest test that reproduces it;
2. verify the test fails for the intended reason;
3. fix the behavior; and
4. keep the test as the executable boundary of the fix.

Tests increase confidence in covered contracts, not in unexamined behavior.
Choose cases around boundaries, invalid inputs, ownership transitions, and each
meaningful error variant.
