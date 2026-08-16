# Constants

Constants name values computed at compile time. Their types must be written:

```rust
const MAX_RETRIES: u32 = 3;
const GREETING: &str = "hello";

fn main() {
    println!("{GREETING}: {MAX_RETRIES}");
}
```

Constant names conventionally use `SCREAMING_SNAKE_CASE`. They may be declared
inside or outside functions and can be used wherever their type is valid.

## `const`

A constant is a value, not a mutable storage location. Each use is replaced by
the constant's value during compilation:

```rust
const SIDE: usize = 4;
const CELLS: usize = SIDE * SIDE;

fn main() {
    let grid = [0_u8; CELLS];
    println!("{}", grid.len());
}
```

Its initializer must be a constant expression. It cannot perform arbitrary
runtime work such as reading a file or allocating a `String`.

Constants can contain references only when the referenced data is valid for
the required lifetime, as string literals are.

## `static`

A static item provides one storage location for the entire program:

```rust
static APPLICATION: &str = "rust-hero";

fn main() {
    println!("{APPLICATION}");
}
```

```text
const T    compile-time value; no promised unique address
static T   one value at a fixed address with a 'static lifetime
```

Shared statics must be safe to access across threads, so their type must
implement `Sync`.

Mutable statics require `unsafe` access because unsynchronized reads and writes
can race. Prefer atomics, locks, or one-time initialization instead.

## Associated constants

Constants may belong to a type or trait:

```rust
struct Buffer;

impl Buffer {
    const CAPACITY: usize = 1024;
}

fn main() {
    let bytes = [0_u8; Buffer::CAPACITY];
    println!("{}", bytes.len());
}
```

Associated constants use `Type::NAME` syntax and can express facts attached to
a type without requiring an instance.

## `const fn`

A `const fn` may run during constant evaluation when called with constant
inputs, and may also run normally at runtime:

```rust
const fn square(number: u32) -> u32 {
    number * number
}

const AREA: u32 = square(6);

fn main() {
    let side = 7;
    println!("{AREA} {}", square(side));
}
```

Only operations permitted in constant evaluation may execute in the compile-
time call. `const fn` does not force every call to occur at compile time.

## Initialization

Use `OnceLock<T>` when a global value requires runtime construction:

```rust
use std::sync::OnceLock;

static CONFIG: OnceLock<String> = OnceLock::new();

fn config() -> &'static str {
    CONFIG.get_or_init(|| String::from("development"))
}

fn main() {
    println!("{}", config());
    println!("{}", config());
}
```

The initializer runs at most once. Later calls borrow the same value.

`LazyLock<T>` stores the initializer with the static and initializes on first
access:

```rust
use std::sync::LazyLock;

static MESSAGE: LazyLock<String> = LazyLock::new(|| {
    String::from("created once")
});

fn main() {
    println!("{}", MESSAGE.as_str());
}
```

Choose `const` for compile-time values, `static` for a fixed global value, and
`OnceLock` or `LazyLock` for safely initialized runtime state.
