# Structs

A struct defines one type by combining named or positional fields. Every value
of that struct contains every field.

```rust
#[derive(Debug)]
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

    println!("{user:?}");
}
```

The field names, types, and complete struct definition form a new concrete
type. Two structs with identical fields are still different types.

## Fields

Read a field with dot syntax:

```rust
struct Point {
    x: i32,
    y: i32,
}

fn main() {
    let point = Point { x: 10, y: 20 };
    println!("{}, {}", point.x, point.y);
}
```

The complete binding must be mutable to assign through a field:

```rust
struct Point {
    x: i32,
    y: i32,
}

fn main() {
    let mut point = Point { x: 10, y: 20 };
    point.x += 5;

    println!("{}, {}", point.x, point.y);
}
```

Rust does not mark individual fields mutable in the type definition.

## Construction

Field shorthand uses a local binding when its name matches the field:

```rust
struct User {
    name: String,
    active: bool,
}

fn user(name: String) -> User {
    User {
        name,
        active: true,
    }
}

fn main() {
    let user = user(String::from("Ferris"));
    println!("{} {}", user.name, user.active);
}
```

A struct expression must initialize every field unless it uses update syntax.
Field order at construction does not need to match the definition.

## Updates

`..source` fills unspecified fields from another value of the same struct:

```rust
#[derive(Debug)]
struct User {
    name: String,
    level: u32,
    active: bool,
}

fn main() {
    let original = User {
        name: String::from("Ferris"),
        level: 3,
        active: true,
    };

    let updated = User {
        level: 4,
        ..original
    };

    println!("{updated:?}");
}
```

Update syntax follows normal ownership rules. Here `original.name` moves into
`updated`, while the `Copy` Boolean is copied. `original` can no longer be used
as a complete value.

## Ownership

A struct owns its owned fields. Moving the struct moves those fields:

```rust,compile_fail
struct User {
    name: String,
}

fn main() {
    let first = User {
        name: String::from("Ferris"),
    };
    let second = first;

    println!("{}", first.name);
    println!("{}", second.name);
}
```

Borrow the struct or a field to preserve ownership:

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

    let name = &user.name;
    println!("{name} {}", user.level);
}
```

Moving one non-`Copy` field partially moves the struct. Other unmoved fields
remain individually usable, but the complete value does not.

## Destructuring

A struct pattern binds several fields at once:

```rust
struct Point {
    x: i32,
    y: i32,
}

fn main() {
    let point = Point { x: 10, y: 20 };
    let Point { x, y } = point;

    println!("{x}, {y}");
}
```

Rename fields with `field: binding` and ignore the rest with `..`:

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

    let User {
        name: display_name,
        level,
        ..
    } = user;

    println!("{display_name} {level}");
}
```

Pattern binding also follows ownership rules: `display_name` receives the
owned `String`, while `level` receives a copied `u32`.

## Tuple structs

A tuple struct has positional fields but defines a distinct type:

```rust
struct Meters(u64);
struct Seconds(u64);

fn distance(value: Meters) -> u64 {
    value.0
}

fn main() {
    let distance_value = Meters(100);
    let time_value = Seconds(10);

    println!("{} {}", distance(distance_value), time_value.0);
}
```

`Meters` and `Seconds` cannot be substituted for each other even though both
contain one `u64`. A one-field tuple struct is often called a newtype.

Newtypes can:

- distinguish values with identical representations;
- restrict which values can be constructed;
- hide implementation details; and
- implement traits independently of the inner type.

## Unit structs

A unit struct has no fields:

```rust
#[derive(Debug)]
struct Ready;

fn main() {
    let state = Ready;
    println!("{state:?}");
}
```

Unit structs are useful as markers, zero-sized strategy values, and types whose
behavior matters more than stored data.

## Methods

An `impl` block attaches functions to a struct:

```rust
struct Rectangle {
    width: u32,
    height: u32,
}

impl Rectangle {
    fn new(width: u32, height: u32) -> Self {
        Self { width, height }
    }

    fn area(&self) -> u32 {
        self.width * self.height
    }
}

fn main() {
    let rectangle = Rectangle::new(6, 7);
    println!("{}", rectangle.area());
}
```

`Self` means the type named by the `impl`. `new` is an associated function;
`area` is a method because it has a `self` receiver. The Methods chapter covers
receiver ownership and automatic borrowing.

## Traits

Structs implement behavior through traits. Derive macros can generate common
implementations:

```rust
#[derive(Clone, Debug, PartialEq)]
struct Point {
    x: i32,
    y: i32,
}

fn main() {
    let first = Point { x: 1, y: 2 };
    let second = first.clone();

    assert_eq!(first, second);
    println!("{first:?}");
}
```

Deriving `Copy` is valid only when every field is also `Copy`. Deriving
`Default`, ordering, or hashing similarly composes the behavior of the fields.

## Visibility

Structs and fields are private to their module unless marked `pub`:

```rust,ignore
pub struct User {
    pub name: String,
    level: u32,
}
```

Making the struct public does not automatically make its fields public. Code
outside the defining module can name `User` and read `name`, but it cannot
construct or directly read `level`.

## Invariants

Private fields let constructors validate values before creating the struct:

```rust
#[derive(Debug)]
struct Percentage(u8);

impl Percentage {
    fn new(value: u8) -> Option<Self> {
        if value <= 100 {
            Some(Self(value))
        } else {
            None
        }
    }

    fn get(&self) -> u8 {
        self.0
    }
}

fn main() {
    let percentage = Percentage::new(80).unwrap();
    println!("{}", percentage.get());
}
```

If outside code cannot write the field directly, every constructed
`Percentage` must have passed `new`. The type then carries the invariant
`value <= 100` instead of requiring every caller to check it again.
