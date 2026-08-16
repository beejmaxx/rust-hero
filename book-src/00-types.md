# Types

Every Rust expression has one type known at compile time. The type determines
the value's representation and which operations are valid.

```rust
fn double(number: i32) -> i32 {
    number * 2
}

fn main() {
    let score = 21;
    let result = double(score);
    println!("{result}");
}
```

The signature requires and returns `i32`. That context makes both local
bindings `i32` too.

## Scalars

Scalar types hold one value:

| Kind | Types | Default |
|---|---|---|
| signed integers | `i8`, `i16`, `i32`, `i64`, `i128`, `isize` | `i32` |
| unsigned integers | `u8`, `u16`, `u32`, `u64`, `u128`, `usize` | — |
| floating point | `f32`, `f64` | `f64` |
| Boolean | `bool` | — |
| Unicode scalar | `char` | — |

The number is the width in bits. Signed integers include negative values;
unsigned integers do not. `isize` and `usize` match the target machine's
pointer width. Collection lengths and indices use `usize`.

```rust
fn main() {
    let temperature: i32 = -4;
    let port: u16 = 8080;
    let index: usize = 3;
    let ratio: f64 = 0.5;
    let ready: bool = true;
    let crab: char = '🦀';

    println!("{temperature} {port} {index} {ratio} {ready} {crab}");
}
```

Literals may include separators, base prefixes, and type suffixes:

```rust
fn main() {
    let million = 1_000_000;
    let hex = 0xff;
    let binary = 0b1010;
    let byte = b'A';       // u8
    let port = 8080_u16;

    println!("{million} {hex} {binary} {byte} {port}");
}
```

`f32` and `f64` approximate many decimal values. Use integer units such as
cents, or a decimal library, when decimal arithmetic must be exact.

Rust has no truthy or falsey values: an `if` condition must be `bool`.

A `char` is one Unicode scalar value, occupies four bytes, and uses single
quotes. It is not one UTF-8 byte or necessarily one user-perceived character.
Double quotes produce `&str` instead:

```text
'R'     char
"Rust"  &str
```

## Tuples

A tuple contains a fixed number of values, possibly of different types:

```rust
fn main() {
    let user: (&str, u32, bool) = ("Ferris", 3, true);
    let (name, level, active) = user;

    println!("{name} {level} {active}");
    println!("{}", user.0);
}
```

Use tuples for small, temporary groupings. Use a struct when fields need names
or the grouping represents a distinct concept.

The empty tuple `()` is the unit type. A function with no written return type
returns `()`:

```rust
fn log_ready() {
    println!("ready");
}

fn main() {
    let result: () = log_ready();
    println!("{result:?}");
}
```

## Inference

Rust may infer types, but it still resolves one concrete type for every value
before the program runs.

```rust
fn main() {
    let enabled = true;       // bool
    let count = 42;           // i32: integer fallback
    let ratio = 0.5;          // f64: float fallback
    let greeting = "hello";  // &str

    println!("{enabled} {count} {ratio} {greeting}");
}
```

### Context

Uses of a value constrain its type, even when they appear later:

```rust
fn connect(port: u16) {
    println!("connecting to {port}");
}

fn main() {
    let port = 8080; // inferred as u16 from connect
    connect(port);

    let mut values = Vec::new();
    values.push(10_u8); // values is now Vec<u8>
    values.push(20);    // 20 is therefore u8
}
```

An annotation can constrain a generic operation from the other side:

```rust
fn main() {
    let empty: Vec<String> = Vec::new();
    let parsed: Result<u32, _> = "42".parse();

    println!("{empty:?} {parsed:?}");
}
```

When no constraint selects another numeric type, integer literals fall back
to `i32` and floating-point literals to `f64`.

### Chains

Inference can flow through an entire generic chain:

```rust
fn main() {
    let numbers: Vec<i32> = "10 20 30"
        .split_whitespace()
        .map(str::parse)
        .collect::<Result<_, _>>()
        .unwrap();

    println!("{numbers:?}");
}
```

The required `Vec<i32>` determines that `parse` produces
`Result<i32, ParseIntError>` and that `collect` combines successful `i32`
values into a vector.

```text
Vec<i32> required
    collect needs i32 items
        parse must produce i32
```

### Annotations

Write `: Type` after a binding or `::<Type>` after a generic name:

```rust
fn main() {
    let port: u16 = "8080".parse().unwrap();
    let same = "8080".parse::<u16>().unwrap();
    let numbers: Vec<_> = [1_u8, 2, 3].into_iter().collect();

    println!("{port} {same} {numbers:?}");
}
```

`_` asks Rust to infer that position; it is not a runtime wildcard. Add an
annotation when the type is ambiguous or when the choice communicates intent.

```rust,compile_fail
fn main() {
    let values = Vec::new();
    println!("{}", values.len());
}
```

`len` works for every `Vec<T>`, so nothing determines `T`. Any one of these
would resolve it:

```rust
fn main() {
    let first: Vec<String> = Vec::new();
    let second = Vec::<String>::new();

    println!("{} {}", first.len(), second.len());
}
```

### Boundaries

Named function parameters and return types are explicit contracts. Rust does
not infer them:

```rust,compile_fail
fn double(number) {
    number * 2
}
```

Closures can receive their expected types from context:

```rust
fn apply(operation: impl Fn(i32) -> i32, value: i32) -> i32 {
    operation(value)
}

fn main() {
    let result = apply(|number| number * 2, 21);
    println!("{result}");
}
```

Inference selects types; it does not insert arbitrary conversions between
types that are already known.

## Mutability

`mut` allows reassignment but does not change the binding's type:

```rust
fn main() {
    let mut answer = 41;
    answer = 42;
    println!("{answer}");
}
```

Shadowing creates a new binding and may change the type:

```rust
fn main() {
    let input = "42";
    let input = input.parse::<i32>().unwrap();
    println!("{input}");
}
```

The Ownership chapter combines binding mutability with mutable references,
where the access rules matter.

## Conversions

Rust does not silently convert between numeric types:

```rust,compile_fail
fn main() {
    let small: u8 = 10;
    let large: u32 = small;
    println!("{large}");
}
```

Use `From` or `Into` for infallible conversions and `TryFrom` when conversion
may fail:

```rust
fn main() {
    let small: u8 = 10;
    let large = u32::from(small);
    let checked = u8::try_from(300_u32);

    println!("{large} {checked:?}");
}
```

`as` performs numeric casts, some of which truncate or wrap. Prefer checked
conversion when data loss would be a bug.

## Errors

A mismatch reports the type required by the surrounding contract and the type
the expression produced:

```text
expected  required here
found     produced here
```

Check both sides. The expression may be wrong, or the signature or annotation
may be unnecessarily restrictive.
