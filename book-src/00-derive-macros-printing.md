# Printing

`println!` writes formatted text followed by a newline:

```rust
fn main() {
    println!("hello");
}
```

The `!` indicates that `println!` is a macro. You do not need to understand
macro implementation to use it. The later Macros chapter explains the
difference between macros and functions.

## Values

Place `{}` in the format string and provide the value afterward:

```rust
fn main() {
    let name = "Ferris";
    let level = 3;

    println!("name: {}", name);
    println!("level: {}", level);
}
```

Local variables can be captured by name:

```rust
fn main() {
    let name = "Ferris";
    let level = 3;

    println!("{name} is level {level}");
}
```

Expressions supplied after the format string are evaluated normally:

```rust
fn main() {
    let level = 3;
    println!("next level: {}", level + 1);
}
```

## `Display`

`{}` uses the `Display` trait. `Display` is intended for readable,
user-facing output:

```rust
fn main() {
    let name = "Ferris";
    let score = 42;
    let active = true;

    println!("{name} {score} {active}");
}
```

Many standard types implement `Display`. Collections and most custom types do
not implement it automatically because Rust cannot choose one user-facing
representation for them.

## `Debug`

`{:?}` uses the `Debug` trait and is intended for development:

```rust
fn main() {
    let scores = [10, 20, 30];
    let name = Some("Ferris");

    println!("{scores:?}");
    println!("{name:?}");
}
```

Use `{:#?}` for multi-line pretty printing:

```rust
fn main() {
    let matrix = [[1, 2], [3, 4]];
    println!("{matrix:#?}");
}
```

Custom structs and enums can derive `Debug`:

```rust
#[derive(Debug)]
struct User {
    name: String,
    level: u32,
}

fn main() {
    let user = User {
        name: String::from("Ferris"),
        level: 3,
    };

    println!("{user:?}");
}
```

The later Macros chapter explains `derive`. For now, read the attribute as
“generate the standard `Debug` implementation for this type.”

## Positions and names

Arguments can be selected by position:

```rust
fn main() {
    println!("{0} + {0} = {1}", 2, 4);
}
```

They can also be named inside the call:

```rust
fn main() {
    println!(
        "{name} scored {score}",
        name = "Ferris",
        score = 42,
    );
}
```

Captured local names are usually simpler. Explicit names are useful when an
expression does not already have a clear binding.

## Width and alignment

Formatting syntax can control width and alignment:

```rust
fn main() {
    println!("|{:>8}|", "right");
    println!("|{:<8}|", "left");
    println!("|{:^8}|", "center");
    println!("|{:0>4}|", 7);
}
```

The output is:

```text
|   right|
|left    |
| center |
|0007|
```

## Numbers

Common numeric formats include:

```rust
fn main() {
    let number = 255;
    let ratio = 1.0 / 3.0;

    println!("binary: {number:b}");
    println!("hex: {number:x}");
    println!("HEX: {number:X}");
    println!("two decimals: {ratio:.2}");
}
```

Formatting changes the output, not the stored value.

## `print!`, `eprintln!`, and `format!`

`print!` does not append a newline:

```rust
fn main() {
    print!("hello ");
    print!("world\n");
}
```

`eprintln!` writes to standard error:

```rust
fn main() {
    eprintln!("warning: missing configuration");
}
```

`format!` returns a `String` instead of printing:

```rust
fn label(name: &str, level: u32) -> String {
    format!("{name} · level {level}")
}

fn main() {
    let text = label("Ferris", 3);
    println!("{text}");
}
```

Use `println!` for program output, `eprintln!` for diagnostics, and `format!`
when formatted text must be stored or returned.

## `dbg!`

`dbg!` prints an expression, its value, and its source location:

```rust
fn main() {
    let width = 4;
    let height = 6;
    let area = dbg!(width * height);

    println!("area: {area}");
}
```

The exact file and line vary, but the diagnostic resembles:

```text
[src/main.rs:4:16] width * height = 24
area: 24
```

`dbg!` uses `Debug` formatting and writes to standard error. It returns the
value it receives, so it can wrap an expression without replacing it:

```rust
fn main() {
    let subtotal = 20;
    let tax = 2;
    let total = dbg!(subtotal + tax);

    println!("{total}");
}
```

## `dbg!` follows ownership rules

Passing an owned value moves it through the macro expression:

```rust,compile_fail
fn main() {
    let name = String::from("Ferris");

    dbg!(name);
    println!("{name}");
}
```

Borrow the value when it must remain usable:

```rust
fn main() {
    let name = String::from("Ferris");

    dbg!(&name);
    println!("{name}");
}
```

`dbg!` is best for temporary inspection. Remove it when the diagnostic is no
longer useful; use structured logging when diagnostics are part of a larger
application.
