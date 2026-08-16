# `Option` and `Result`

`Option` and `Result` represent computations that do not always produce an
ordinary value:

```text
Option<T>     a T might be present
Result<T, E>  an operation might produce a T or fail with E
```

Both are enums. Their variants make absence and failure visible in the type
system.

## `Option<T>` represents presence or absence

The standard definition is equivalent to:

```rust,ignore
enum Option<T> {
    Some(T),
    None,
}
```

`Some(value)` contains a value of type `T`. `None` contains no value.

```rust
fn find_even(numbers: &[i32]) -> Option<i32> {
    for number in numbers {
        if number % 2 == 0 {
            return Some(*number);
        }
    }

    None
}

fn main() {
    println!("{:?}", find_even(&[1, 3, 4, 7]));
    println!("{:?}", find_even(&[1, 3, 7]));
}
```

The output is:

```text
Some(4)
None
```

The caller cannot use the `i32` until it handles the possibility that no even
number exists.

## Match an option

Use `match` when both cases need explicit behavior:

```rust
fn print_port(port: Option<u16>) {
    match port {
        Some(number) => println!("port: {number}"),
        None => println!("no port configured"),
    }
}

fn main() {
    print_port(Some(8080));
    print_port(None);
}
```

Matching `Some(number)` extracts the contained `u16`.

Use `if let` when only the present case matters:

```rust
fn main() {
    let port = Some(8080);

    if let Some(number) = port {
        println!("port: {number}");
    }
}
```

Use `let else` when absence should exit the current function:

```rust
fn connect(port: Option<u16>) {
    let Some(port) = port else {
        println!("missing port");
        return;
    };

    println!("connecting to {port}");
}

fn main() {
    connect(Some(8080));
    connect(None);
}
```

## Transform an option with `map`

`map` applies a function to the contained value and leaves `None` unchanged:

```rust
fn main() {
    let name = Some("ferris");
    let upper = name.map(str::to_uppercase);

    println!("{upper:?}");
}
```

Conceptually:

```text
Some(T).map(T → U)  → Some(U)
None.map(T → U)     → None
```

This avoids opening the enum with a match merely to transform one value.

## Chain optional operations with `and_then`

Use `and_then` when the next operation also returns an `Option`:

```rust
fn first_word(text: &str) -> Option<&str> {
    text.split_whitespace().next()
}

fn first_character(text: &str) -> Option<char> {
    first_word(text).and_then(|word| word.chars().next())
}

fn main() {
    println!("{:?}", first_character("hello world"));
    println!("{:?}", first_character("   "));
}
```

Using `map` here would produce `Option<Option<char>>`. `and_then` keeps the
result flat as `Option<char>`.

## Supply a default

Several methods handle `None` with a fallback:

```rust
fn main() {
    let configured = Some(8080);
    let missing: Option<u16> = None;

    println!("{}", configured.unwrap_or(3000));
    println!("{}", missing.unwrap_or(3000));
}
```

Use `unwrap_or_else` when creating the fallback requires work:

```rust
fn default_name() -> String {
    String::from("guest")
}

fn main() {
    let name: Option<String> = None;
    let name = name.unwrap_or_else(default_name);

    println!("{name}");
}
```

The function is called only for `None`.

## Borrow the contents with `as_ref`

Matching an owned option can move its contents:

```rust,compile_fail
fn main() {
    let name = Some(String::from("Ferris"));

    match name {
        Some(value) => println!("{value}"),
        None => {}
    }

    println!("{name:?}");
}
```

`as_ref` converts `&Option<T>` into `Option<&T>`:

```rust
fn main() {
    let name = Some(String::from("Ferris"));

    match name.as_ref() {
        Some(value) => println!("{value}"),
        None => {}
    }

    println!("{name:?}");
}
```

The original option remains owned and usable.

## `Result<T, E>` represents success or failure

The standard definition is equivalent to:

```rust,ignore
enum Result<T, E> {
    Ok(T),
    Err(E),
}
```

`Ok(value)` contains a successful value of type `T`. `Err(error)` contains an
error of type `E`.

```rust
fn divide(left: i32, right: i32) -> Result<i32, &'static str> {
    if right == 0 {
        Err("division by zero")
    } else {
        Ok(left / right)
    }
}

fn main() {
    println!("{:?}", divide(10, 2));
    println!("{:?}", divide(10, 0));
}
```

Unlike `Option`, `Result` explains why the ordinary value is unavailable.

## Match a result

Use a match when the caller handles success and failure directly:

```rust
fn main() {
    let parsed = "42".parse::<i32>();

    match parsed {
        Ok(number) => println!("number: {number}"),
        Err(error) => println!("could not parse: {error}"),
    }
}
```

The error type from `parse::<i32>()` contains information about the invalid
integer input.

## Propagate errors with `?`

Many functions should let their caller decide how to handle an error. The `?`
operator returns an `Err` early and extracts the value from `Ok`:

```rust
use std::num::ParseIntError;

fn add_text(left: &str, right: &str) -> Result<i32, ParseIntError> {
    let left = left.parse::<i32>()?;
    let right = right.parse::<i32>()?;

    Ok(left + right)
}

fn main() {
    println!("{:?}", add_text("20", "22"));
    println!("{:?}", add_text("twenty", "22"));
}
```

This line:

```rust,ignore
let left = left.parse::<i32>()?;
```

behaves roughly like:

```rust,ignore
let left = match left.parse::<i32>() {
    Ok(number) => number,
    Err(error) => return Err(error),
};
```

`?` can also convert the error through the `From` trait when the function's
error type supports that conversion.

The function containing `?` must return a compatible `Result` or another type
that supports residual propagation. It cannot be placed in an ordinary
function returning an unrelated type:

```rust,compile_fail
fn parse_number(text: &str) -> i32 {
    text.parse::<i32>()?
}
```

## `main` can return a result

A small program can propagate errors from `main`:

```rust,no_run
use std::error::Error;
use std::fs;

fn main() -> Result<(), Box<dyn Error>> {
    let text = fs::read_to_string("number.txt")?;
    let number = text.trim().parse::<i32>()?;

    println!("{number}");
    Ok(())
}
```

`Ok(())` means successful completion with no additional value. `()` is Rust's
unit type.

The broad `Box<dyn Error>` error is convenient for small applications and
examples. Libraries usually expose a more specific error type.

## Transform results

`Result` has combinators similar to `Option`:

```rust
fn main() {
    let doubled = "21"
        .parse::<i32>()
        .map(|number| number * 2);

    println!("{doubled:?}");
}
```

`map` transforms the `Ok` value and leaves `Err` unchanged.

`map_err` transforms the error:

```rust
fn parse_port(text: &str) -> Result<u16, String> {
    text.parse::<u16>()
        .map_err(|error| format!("invalid port {text:?}: {error}"))
}

fn main() {
    println!("{:?}", parse_port("8080"));
    println!("{:?}", parse_port("eight"));
}
```

`and_then` chains another fallible operation:

```rust
fn positive(number: i32) -> Result<i32, &'static str> {
    if number > 0 {
        Ok(number)
    } else {
        Err("number must be positive")
    }
}

fn parse_positive(text: &str) -> Result<i32, String> {
    text.parse::<i32>()
        .map_err(|error| error.to_string())
        .and_then(|number| positive(number).map_err(str::to_owned))
}

fn main() {
    println!("{:?}", parse_positive("42"));
    println!("{:?}", parse_positive("-2"));
}
```

In a named function, `?` is often easier to read than a long chain of
`and_then` calls. Combinators are useful for short transformations.

## Convert between `Option` and `Result`

Use `ok_or` when absence should become an error:

```rust
fn require_name(name: Option<&str>) -> Result<&str, &'static str> {
    name.ok_or("name is required")
}

fn main() {
    println!("{:?}", require_name(Some("Ferris")));
    println!("{:?}", require_name(None));
}
```

Use `.ok()` when the error details are intentionally unneeded:

```rust
fn main() {
    let number = "42".parse::<i32>().ok();
    let invalid = "forty-two".parse::<i32>().ok();

    println!("{number:?} {invalid:?}");
}
```

The second conversion discards the parsing error, so use it only when failure
reason does not matter.

## Collect many results

An iterator of results can be collected into one result:

```rust
use std::num::ParseIntError;

fn parse_all(values: &[&str]) -> Result<Vec<i32>, ParseIntError> {
    values.iter().map(|value| value.parse()).collect()
}

fn main() {
    println!("{:?}", parse_all(&["10", "20", "30"]));
    println!("{:?}", parse_all(&["10", "no", "30"]));
}
```

Collection stops at the first `Err`. If every item is `Ok`, the successful
values are collected into the vector.

The same pattern works for options: an iterator of `Option<T>` collects into
`Option<Vec<T>>`, producing `None` if any item is `None`.

## Use `unwrap` deliberately

`unwrap` extracts `Some` or `Ok` and panics for `None` or `Err`:

```rust
fn main() {
    let number = "42".parse::<i32>().unwrap();
    println!("{number}");
}
```

`expect` behaves the same way but adds a message:

```rust
fn main() {
    let number = "42"
        .parse::<i32>()
        .expect("the source literal must be a valid integer");

    println!("{number}");
}
```

They are appropriate when failure would prove a programmer-controlled
invariant is broken, and useful in examples and tests. They are usually wrong
when invalid input, missing data, or external failure is expected during normal
operation.

Prefer matching, a fallback, or `?` when the caller can recover or report the
problem meaningfully.

## Choose the type by what absence means

Use `Option<T>` when no value is an ordinary outcome and no explanation is
needed:

```rust,ignore
fn find_user(id: u64) -> Option<User>
```

Use `Result<T, E>` when failure should carry information:

```rust,ignore
fn load_user(path: &Path) -> Result<User, LoadError>
```

Use a plain `T` when the operation cannot meaningfully fail under its stated
contract.

Choosing between these types is API design. The return type tells callers
which outcomes they must consider before they can use the value.
