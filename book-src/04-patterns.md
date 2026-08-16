# Patterns

A pattern describes the shape of a value and can bind names to its parts.
Patterns appear throughout Rust:

```text
let pattern = expression;
match expression { pattern => expression }
if let pattern = expression { }
while let pattern = expression { }
for pattern in expression { }
fn function(pattern: Type) { }
```

The value's type determines which patterns are valid. Binding through a pattern
also follows ordinary copy, move, and borrowing rules.

## Refutability

An irrefutable pattern matches every value of its type:

```rust
fn main() {
    let number = 42;
    let (left, right) = (10, 20);

    println!("{number} {left} {right}");
}
```

`let`, function parameters, and ordinary `for` bindings require irrefutable
patterns because execution has no alternative when they fail.

A refutable pattern may fail for some value:

```rust,compile_fail
fn main() {
    let Some(number) = Some(42);
    println!("{number}");
}
```

`Some(number)` does not match `None`. Use a construct that handles failure:

```rust
fn main() {
    let value = Some(42);

    if let Some(number) = value {
        println!("{number}");
    }
}
```

| Position | Pattern requirement |
|---|---|
| `let`, parameters, `for` | irrefutable |
| `if let`, `while let`, `let else` | may be refutable |
| `match` arm | may be refutable; all arms together must be exhaustive |

## Literals

Literal patterns match exact values. Ranges match inclusive intervals:

```rust
fn label(number: i32) -> &'static str {
    match number {
        0 => "zero",
        1..=9 => "one digit",
        10..=99 => "two digits",
        _ => "other",
    }
}

fn main() {
    println!("{}", label(42));
}
```

Patterns support inclusive `..=` ranges for numeric and `char` values. A bare
name creates a binding; it does not compare against a variable with that name.

## Alternatives

`|` gives several patterns the same arm:

```rust
fn label(character: char) -> &'static str {
    match character {
        'a' | 'e' | 'i' | 'o' | 'u' => "vowel",
        'a'..='z' => "consonant",
        _ => "other",
    }
}

fn main() {
    println!("{}", label('e'));
}
```

Every alternative must introduce the same bindings with compatible types and
binding modes, because the arm body must work after any alternative matches.

## Tuples

Tuple patterns bind fields by position:

```rust
fn distance((x, y): (i32, i32)) -> i32 {
    x.abs() + y.abs()
}

fn main() {
    let point = (3, -4);
    let (x, y) = point;

    println!("{x} {y} {}", distance(point));
}
```

Function parameters may destructure values when the pattern is irrefutable.
For longer tuples, `..` ignores fields between those named:

```rust
fn main() {
    let values = (10, 20, 30, 40, 50);
    let (first, .., last) = values;

    println!("{first} {last}");
}
```

## Structs

Struct patterns name fields and ignore declaration order:

```rust
struct User {
    name: String,
    level: u32,
    active: bool,
}

fn main() {
    let user = User {
        name: String::from("Ferris"),
        level: 3,
        active: true,
    };

    let User { name, level, .. } = user;
    println!("{name} {level}");
}
```

`field` is shorthand for `field: field`. Rename a binding after the colon:

```rust
struct Point {
    x: i32,
    y: i32,
}

fn main() {
    let point = Point { x: 10, y: 20 };
    let Point { x: horizontal, y } = point;

    println!("{horizontal} {y}");
}
```

## Enums

Enum patterns select a variant and destructure its attached data:

```rust
enum Message {
    Quit,
    Move { x: i32, y: i32 },
    Write(String),
}

fn show(message: Message) {
    match message {
        Message::Quit => println!("quit"),
        Message::Move { x, y } => println!("move {x}, {y}"),
        Message::Write(text) => println!("write {text}"),
    }
}

fn main() {
    show(Message::Write(String::from("hello")));
}
```

Patterns can nest to any depth:

```rust
fn show(value: Option<Result<u32, &str>>) {
    match value {
        Some(Ok(number)) => println!("value: {number}"),
        Some(Err(error)) => println!("error: {error}"),
        None => println!("absent"),
    }
}

fn main() {
    show(Some(Ok(42)));
}
```

Read a nested pattern from the outside inward: `Option`, then `Some`, then
`Result`, then `Ok`, then the contained `u32`.

## Slices

Slice and array patterns describe element positions:

```rust
fn describe(values: &[i32]) {
    match values {
        [] => println!("empty"),
        [only] => println!("one: {only}"),
        [first, middle @ .., last] => {
            println!("{first} {middle:?} {last}");
        }
    }
}

fn main() {
    describe(&[10, 20, 30, 40]);
}
```

Here `first` and `last` are `&i32`, while `middle` is `&[i32]`. The matched
value is a borrowed slice, so its extracted parts are borrowed too.

## Ignoring

`_` matches without binding. `..` ignores all unnamed remaining fields:

```rust
fn main() {
    let values = (10, 20, 30, 40);
    let (first, _, ..) = values;

    println!("{first}");
}
```

A name beginning with an underscore still creates a binding:

```rust
fn main() {
    let value = Some(String::from("hello"));

    if let Some(_text) = value {
        println!("present");
    }
}
```

`_text` receives and moves the `String`. Use `_` when the value should not be
bound or moved.

## Ownership

Matching an owned value copies `Copy` fields and moves non-`Copy` fields:

```rust
struct User {
    name: String,
    level: u32,
}

fn main() {
    let user = User {
        name: String::from("Ferris"),
        level: 3,
    };

    let User { name, level } = user;

    // name: String, moved from user.name
    // level: u32, copied from user.level
    println!("{name} {level}");
}
```

Pattern syntax does not suspend ownership rules. Determine the matched value's
type, then determine each field's binding mode.

## Borrowing

Match a reference to borrow attached data:

```rust
enum Message {
    Quit,
    Write(String),
}

fn show(message: &Message) {
    match message {
        Message::Quit => println!("quit"),
        Message::Write(text) => println!("{text}"),
    }
}

fn main() {
    let message = Message::Write(String::from("hello"));
    show(&message);
    show(&message);
}
```

Although the pattern does not write `&`, `text` is `&String`. Match ergonomics
automatically adjust bindings when a pattern is matched against `&T` or
`&mut T`.

`ref` explicitly borrows a field while matching an owned value:

```rust
struct User {
    name: String,
    level: u32,
}

fn main() {
    let user = User {
        name: String::from("Ferris"),
        level: 3,
    };

    let User { ref name, level } = user;

    // name: &String
    println!("{name} {level}");
    println!("{}", user.name);
}
```

`ref mut` creates a mutable reference to the matched field:

```rust
struct User {
    name: String,
}

fn main() {
    let mut user = User {
        name: String::from("Ferris"),
    };

    let User { ref mut name } = user;
    name.push('!');

    println!("{}", user.name);
}
```

`ref` and `ref mut` change how a binding is created; they do not test whether a
value is a reference. Matching `&pattern` explicitly destructures a reference.

## Guards

A match guard adds a Boolean condition after a pattern:

```rust
fn classify(value: Option<i32>) -> &'static str {
    match value {
        Some(number) if number < 0 => "negative",
        Some(0) => "zero",
        Some(_) => "positive",
        None => "absent",
    }
}

fn main() {
    println!("{}", classify(Some(-3)));
}
```

The guard runs only after its pattern matches. Guards do not count toward
exhaustiveness because the compiler does not assume their conditions are true.

## Bindings

`@` binds a name while also testing a more specific pattern:

```rust
fn label(number: u8) {
    match number {
        small @ 1..=9 => println!("one digit: {small}"),
        other => println!("other: {other}"),
    }
}

fn main() {
    label(7);
}
```

The pattern both requires the range and preserves the complete matched value in
`small`. Nested `@` patterns can preserve a whole field while destructuring its
contents.

## `let else`

`let else` binds the successful pattern in the surrounding scope. Its `else`
branch must leave through `return`, `break`, panic, or another diverging path:

```rust
fn print_value(value: Option<u32>) {
    let Some(number) = value else {
        println!("missing");
        return;
    };

    println!("{number}");
}

fn main() {
    print_value(Some(42));
    print_value(None);
}
```

Use `let else` when failure should exit and the successful bindings are needed
afterward. Use `if let` for one conditional action and `match` when alternatives
deserve explicit handling.

## `matches!`

`matches!` returns a Boolean without writing a full `match`:

```rust
fn main() {
    let value = Some(42);
    let valid = matches!(value, Some(number) if number > 0);

    println!("{valid}");
}
```

It accepts the same patterns and optional guards as a match arm.
