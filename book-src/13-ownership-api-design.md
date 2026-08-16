# APIs

An API is a set of type-level contracts. Parameter ownership states what a
caller must provide; return types state what the caller receives; visibility
and constructors determine which values can exist.

## Parameters

Choose the least ownership required by the implementation:

```rust,ignore
fn consume(value: T)       // store, transfer, or destroy T
fn read(value: &T)         // inspect T
fn change(value: &mut T)   // mutate the caller's T
```

An owned parameter is appropriate when ownership is part of the operation, not
merely because borrowing feels difficult.

```rust
fn length(text: &str) -> usize {
    text.len()
}

fn store(text: String, output: &mut Vec<String>) {
    output.push(text);
}

fn main() {
    let mut output = Vec::new();
    let text = String::from("hello");

    println!("{}", length(&text));
    store(text, &mut output);
    println!("{output:?}");
}
```

`length` needs only a view. `store` needs an owned `String` because the vector
must retain it after the call.

## Views

Prefer borrowed view types when representation is not part of the contract:

| Narrow parameter | More flexible view |
|---|---|
| `&String` | `&str` |
| `&Vec<T>` | `&[T]` |
| `&PathBuf` | `&Path` |

```rust
fn sum(values: &[i32]) -> i32 {
    values.iter().sum()
}

fn main() {
    let array = [1, 2, 3];
    let vector = vec![4, 5, 6];

    println!("{} {}", sum(&array), sum(&vector));
}
```

The slice exposes exactly the required capability: contiguous readable values.

## Conversion bounds

Use `Into<T>` when the function will take ownership of a converted value:

```rust
struct Message {
    text: String,
}

impl Message {
    fn new(text: impl Into<String>) -> Self {
        Self { text: text.into() }
    }
}

fn main() {
    let first = Message::new("hello");
    let second = Message::new(String::from("world"));

    println!("{} {}", first.text, second.text);
}
```

Use `AsRef<T>` when callers may cheaply lend one of several wrapper types:

```rust
use std::path::Path;

fn extension(path: impl AsRef<Path>) -> Option<String> {
    path.as_ref().extension()?.to_str().map(str::to_owned)
}

fn main() {
    println!("{:?}", extension("notes.txt"));
}
```

Do not add generic conversion bounds automatically. A direct `&str` or `String`
signature is often clearer and produces simpler error messages.

## Returns

Return owned data when the result is newly created or must outlive local input:

```rust
fn label(id: u64) -> String {
    format!("user-{id}")
}
```

Return a borrow when the result is a view into an input:

```rust
fn first(values: &[String]) -> Option<&str> {
    values.first().map(String::as_str)
}

fn main() {
    let values = vec![String::from("Ada")];
    println!("{:?}", first(&values));
}
```

The output borrow cannot outlive `values`. Returning a borrow to internal
storage also restricts future implementation changes, so expose one only when
that relationship is useful to callers.

## Receivers

Method receivers communicate state transitions:

```rust,ignore
fn inspect(&self)          // reusable shared access
fn modify(&mut self)       // exclusive in-place change
fn finish(self) -> Output  // consume state and produce another value
```

Consuming methods work well for finalization, conversion, and builders because
they can move fields out without cloning.

## Choices

Use enums instead of loosely related Boolean flags:

```rust
enum Output {
    Compact,
    Pretty,
}

fn render(value: u32, output: Output) -> String {
    match output {
        Output::Compact => value.to_string(),
        Output::Pretty => format!("value: {value}"),
    }
}

fn main() {
    println!("{}", render(42, Output::Pretty));
}
```

An enum names the alternatives, prevents contradictory flags, and makes adding
a case visible to exhaustive matches.

## Invariants

Make invalid values difficult to construct. Private fields plus a validating
constructor centralize the rule:

```rust
#[derive(Debug)]
pub struct Port(u16);

impl Port {
    pub fn new(value: u16) -> Option<Self> {
        (value != 0).then_some(Self(value))
    }

    pub fn get(self) -> u16 {
        self.0
    }
}

fn main() {
    println!("{:?}", Port::new(8080));
    println!("{:?}", Port::new(0));
}
```

Once constructed, `Port` proves the value is nonzero. Code using it does not
need to repeat the check.

Newtypes also prevent accidental substitution between values with the same
representation, such as user IDs and order IDs.

## Errors

Return an error type that lets the caller make decisions:

```rust
#[derive(Debug)]
enum LookupError {
    Missing,
    Unavailable,
}

fn lookup(id: u64) -> Result<String, LookupError> {
    if id == 0 {
        Err(LookupError::Missing)
    } else {
        Ok(format!("user-{id}"))
    }
}
```

Typed variants are more stable and machine-readable than asking callers to
parse error messages. Keep internal implementation details private unless the
caller can act on them.

## Iteration

Return an iterator when results can be produced lazily:

```rust
fn positive(values: &[i32]) -> impl Iterator<Item = &i32> {
    values.iter().filter(|value| **value > 0)
}

fn main() {
    let values = [-1, 2, 3];
    println!("{:?}", positive(&values).collect::<Vec<_>>());
}
```

This avoids allocating a collection and lets the caller choose how much to
consume. Return a collection when eager ownership, repeated traversal, or a
specific representation is the intended contract.

## Cloning

Cloning at an API boundary is reasonable when it buys independent ownership
that the operation truly needs. Make the cost visible:

```rust,ignore
fn set_name(&mut self, name: String)       // caller chooses move or clone
fn set_name(&mut self, name: &str)         // implementation must allocate
```

The first signature gives ownership choice to the caller. The second is
convenient when allocation is inherently part of every call. Avoid hidden
clones solely to silence borrow errors.

## Evolution

Public types, trait bounds, error variants, and ownership relationships constrain
future versions. Prefer contracts stated in required behavior rather than
current representation:

- slices instead of vector references;
- private fields with methods instead of public storage;
- capability bounds instead of one concrete implementation; and
- owned returns when borrowing would expose internal layout.

Flexibility is not maximum genericity. The clearest API is the smallest stable
contract that supports its intended callers.
