# Enums

An enum defines a type with a fixed set of possible variants:

```rust
enum Direction {
    North,
    East,
    South,
    West,
}

fn main() {
    let direction = Direction::North;
}
```

`Direction` is the type. `Direction::North` is one value of that type. The
`::` syntax selects a variant from the enum.

Use an enum when a value must be exactly one of several known possibilities.

## Variants can carry data

Each variant can have a different shape:

```rust
#[derive(Debug)]
enum Message {
    Quit,
    Move(i32, i32),
    Write(String),
    ChangeColor { red: u8, green: u8, blue: u8 },
}

fn main() {
    let quit = Message::Quit;
    let movement = Message::Move(10, -4);
    let text = Message::Write(String::from("hello"));
    let color = Message::ChangeColor {
        red: 20,
        green: 80,
        blue: 200,
    };

    println!("{quit:?}");
    println!("{movement:?}");
    println!("{text:?}");
    println!("{color:?}");
}
```

The variants demonstrate four common forms:

```text
Quit                         no attached data
Move(i32, i32)               unnamed fields
Write(String)                one unnamed field
ChangeColor { red, ... }     named fields
```

All are `Message` values, but each variant stores only the data relevant to
that case.

This is often clearer than a struct containing many optional fields:

```rust,ignore
struct Message {
    kind: String,
    x: Option<i32>,
    y: Option<i32>,
    text: Option<String>,
    red: Option<u8>,
    green: Option<u8>,
    blue: Option<u8>,
}
```

That struct permits meaningless combinations, such as a quit message with
coordinates and half a color. The enum ties each case to exactly the data it
requires.

## Match every variant

`match` selects behavior based on the current variant:

```rust
enum Direction {
    North,
    East,
    South,
    West,
}

fn turn_right(direction: Direction) -> Direction {
    match direction {
        Direction::North => Direction::East,
        Direction::East => Direction::South,
        Direction::South => Direction::West,
        Direction::West => Direction::North,
    }
}

fn main() {
    let direction = turn_right(Direction::North);

    match direction {
        Direction::East => println!("east"),
        _ => println!("another direction"),
    }
}
```

A `match` expression must be exhaustive: every possible value must be handled.
If a new variant is added, Rust points to matches that need a decision.

The `_` pattern matches any remaining value. Use it when all remaining cases
truly share the same behavior. List variants explicitly when each case matters.

## Destructure attached data

Patterns can extract data from a variant:

```rust
enum Message {
    Quit,
    Move(i32, i32),
    Write(String),
}

fn handle(message: Message) {
    match message {
        Message::Quit => println!("quit"),
        Message::Move(x, y) => println!("move to {x}, {y}"),
        Message::Write(text) => println!("write: {text}"),
    }
}

fn main() {
    handle(Message::Move(10, 20));
    handle(Message::Write(String::from("hello")));
}
```

In the `Move` arm, `x` and `y` are `i32` values. In the `Write` arm, `text` is
a `String` moved out of the enum.

Borrow the enum when the attached data should remain owned by the caller:

```rust
enum Message {
    Quit,
    Write(String),
}

fn show(message: &Message) {
    match message {
        Message::Quit => println!("quit"),
        Message::Write(text) => println!("write: {text}"),
    }
}

fn main() {
    let message = Message::Write(String::from("hello"));
    show(&message);
    show(&message);
}
```

Matching `&Message` makes `text` a borrowed `&String` rather than moving the
owned string.

## `match` produces a value

Each match arm is an expression:

```rust
enum Status {
    Ready,
    Waiting,
    Failed,
}

fn label(status: Status) -> &'static str {
    match status {
        Status::Ready => "ready",
        Status::Waiting => "waiting",
        Status::Failed => "failed",
    }
}

fn main() {
    println!("{}", label(Status::Ready));
}
```

All arms must produce compatible types. Here every arm produces `&str`.

This fails because one arm produces an integer:

```rust,compile_fail
enum Status {
    Ready,
    Waiting,
}

fn label(status: Status) -> &'static str {
    match status {
        Status::Ready => "ready",
        Status::Waiting => 10,
    }
}
```

## Match several patterns together

Use `|` when several variants share one arm:

```rust
enum Status {
    Starting,
    Running,
    Stopped,
    Failed,
}

fn is_active(status: Status) -> bool {
    match status {
        Status::Starting | Status::Running => true,
        Status::Stopped | Status::Failed => false,
    }
}

fn main() {
    println!("{}", is_active(Status::Running));
}
```

Patterns can also include conditions called guards:

```rust
enum Reading {
    Value(i32),
    Missing,
}

fn classify(reading: Reading) -> &'static str {
    match reading {
        Reading::Value(value) if value < 0 => "negative",
        Reading::Value(0) => "zero",
        Reading::Value(_) => "positive",
        Reading::Missing => "missing",
    }
}

fn main() {
    println!("{}", classify(Reading::Value(-3)));
}
```

The guard runs only after its pattern matches.

## Use `if let` for one interesting variant

When only one variant needs special handling, `if let` is shorter than a full
match:

```rust
enum Command {
    Start,
    SetLevel(u8),
}

fn main() {
    let command = Command::SetLevel(3);

    if let Command::SetLevel(level) = command {
        println!("new level: {level}");
    }
}
```

An optional `else` handles everything else:

```rust
# enum Command {
#     Start,
#     SetLevel(u8),
# }
# fn main() {
let command = Command::Start;

if let Command::SetLevel(level) = command {
    println!("new level: {level}");
} else {
    println!("not a level change");
}
# }
```

Use `match` when the alternatives are equally important or exhaustiveness is
valuable. Use `if let` when one pattern is the focus.

## Use `let else` to exit on the wrong variant

`let else` extracts a pattern and requires the `else` branch to leave the
current flow:

```rust
enum Command {
    Start,
    SetLevel(u8),
}

fn apply(command: Command) {
    let Command::SetLevel(level) = command else {
        println!("ignored command");
        return;
    };

    println!("applying level {level}");
}

fn main() {
    apply(Command::SetLevel(3));
    apply(Command::Start);
}
```

After the statement, `level` is available without another nesting level.

## Add methods to enums

Enums use `impl` blocks like structs:

```rust
#[derive(Debug)]
enum Direction {
    North,
    East,
    South,
    West,
}

impl Direction {
    fn turn_right(self) -> Self {
        match self {
            Self::North => Self::East,
            Self::East => Self::South,
            Self::South => Self::West,
            Self::West => Self::North,
        }
    }

    fn is_vertical(&self) -> bool {
        matches!(self, Self::North | Self::South)
    }
}

fn main() {
    let direction = Direction::North;
    println!("{}", direction.is_vertical());

    let direction = direction.turn_right();
    println!("{direction:?}");
}
```

`turn_right` consumes the old direction and returns a new one. `is_vertical`
only borrows it.

`Self` refers to the enum type inside its implementation. `Self::North` is a
shorter spelling of `Direction::North`.

The `matches!` macro returns whether a value matches a pattern. It is convenient
when only a boolean result is needed.

## `Option<T>` is an enum

Rust represents optional values with a generic enum:

```rust,ignore
enum Option<T> {
    Some(T),
    None,
}
```

`Some(value)` contains a `T`. `None` contains no value.

```rust
fn first(values: &[i32]) -> Option<i32> {
    if values.is_empty() {
        None
    } else {
        Some(values[0])
    }
}

fn main() {
    match first(&[10, 20]) {
        Some(value) => println!("first: {value}"),
        None => println!("empty"),
    }
}
```

The type system forces the caller to handle the possibility that no value
exists. There is no null `i32` hidden behind a convention.

## `Result<T, E>` is an enum

Fallible operations commonly use another generic enum:

```rust,ignore
enum Result<T, E> {
    Ok(T),
    Err(E),
}
```

`Ok(value)` contains a successful result. `Err(error)` contains information
about failure.

```rust
fn divide(left: i32, right: i32) -> Result<i32, &'static str> {
    if right == 0 {
        Err("division by zero")
    } else {
        Ok(left / right)
    }
}

fn main() {
    match divide(10, 2) {
        Ok(value) => println!("result: {value}"),
        Err(error) => println!("error: {error}"),
    }
}
```

`Option` and `Result` are ordinary enums with a large collection of useful
methods. They are covered further when the book's error-handling structure is
settled.

## Generic enums preserve the attached type

Your own enums can also be generic:

```rust
#[derive(Debug)]
enum LoadState<T> {
    Loading,
    Ready(T),
    Failed(String),
}

fn main() {
    let count: LoadState<u32> = LoadState::Ready(42);
    let name: LoadState<String> = LoadState::Loading;

    println!("{count:?}");
    println!("{name:?}");
}
```

`LoadState<u32>` and `LoadState<String>` share the same possible states but
carry different successful values.

## Prefer variants over string conventions

A string accepts values that the program may not understand:

```rust,ignore
fn move_player(direction: &str) {
    // What should "sideways-ish" mean?
}
```

An enum limits callers to supported directions:

```rust
enum Direction {
    North,
    East,
    South,
    West,
}

fn move_player(direction: Direction) {
    match direction {
        Direction::North => println!("y += 1"),
        Direction::East => println!("x += 1"),
        Direction::South => println!("y -= 1"),
        Direction::West => println!("x -= 1"),
    }
}

fn main() {
    move_player(Direction::North);
}
```

Parsing text may still be necessary at the edge of a program. Convert it into
an enum once, then let the rest of the program operate on known variants.

Enums are especially useful for states, commands, events, protocol messages,
configuration choices, absence, and failure—any situation where a value must
be one of a closed set of alternatives.
