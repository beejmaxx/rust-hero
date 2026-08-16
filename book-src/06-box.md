# `Box`

`Box<T>` owns a `T` stored in a heap allocation:

```rust
fn main() {
    let number = Box::new(42);
    println!("{number}");
}
```

The `Box` value contains a pointer. The `i32` is stored on the heap:

```text
Box<i32>                 heap
┌──────────────┐         ┌────┐
│ pointer ─────┼────────▶│ 42 │
└──────────────┘         └────┘
```

Unlike a reference, a box owns the value it points to. When the box is dropped,
Rust drops the `T` and releases the allocation.

## Create and dereference a box

`Box::new` allocates and moves a value into the allocation:

```rust
fn main() {
    let boxed = Box::new(String::from("hello"));
    println!("{boxed}");
}
```

Use `*` to access the value behind the pointer:

```rust
fn main() {
    let boxed = Box::new(41);
    let number = *boxed + 1;

    println!("{number}");
}
```

Method calls usually dereference automatically:

```rust
fn main() {
    let mut text = Box::new(String::from("hello"));
    text.push('!');

    println!("{text}");
}
```

Rust follows the box to call `String::push`.

## Moving a box does not move the heap value

Assignment transfers ownership of the box:

```rust
fn main() {
    let first = Box::new(String::from("hello"));
    let second = first;

    println!("{second}");
}
```

The pointer moves to `second`. The heap allocation does not need to move.
`first` becomes unusable because only one box may own the allocation.

```rust,compile_fail
fn main() {
    let first = Box::new(String::from("hello"));
    let second = first;

    println!("{first}");
    println!("{second}");
}
```

Clone the value when two independent allocations are required:

```rust
fn main() {
    let first = Box::new(String::from("hello"));
    let second = first.clone();

    println!("{first} {second}");
}
```

`Box<T>` implements `Clone` when `T` does. Cloning duplicates the pointed-to
value, not just the pointer.

## Borrow through a box

A box can lend references to its contents:

```rust
fn length(text: &str) -> usize {
    text.len()
}

fn main() {
    let text = Box::new(String::from("hello"));
    println!("{}", length(&text));
    println!("{text}");
}
```

Rust dereferences `&Box<String>` through `String` to produce the `&str` required
by the function.

For explicit access, use `as_ref` or `as_mut`:

```rust
fn main() {
    let mut number = Box::new(10);

    let shared: &i32 = number.as_ref();
    println!("{shared}");

    let mutable: &mut i32 = number.as_mut();
    *mutable += 5;

    println!("{number}");
}
```

The ordinary shared and mutable borrowing rules still apply.

## `Box` gives recursive types a known size

Every local value must have a size known at compile time. A directly recursive
enum would have no finite size:

```rust,compile_fail
enum List {
    Node(i32, List),
    End,
}
```

A `List` would contain another complete `List`, which would contain another,
without end.

A box has a fixed pointer size, so it breaks the inline recursion:

```rust
#[derive(Debug)]
enum List {
    Node(i32, Box<List>),
    End,
}

fn main() {
    let list = List::Node(
        10,
        Box::new(List::Node(
            20,
            Box::new(List::End),
        )),
    );

    println!("{list:?}");
}
```

Each node stores an integer and one fixed-size pointer. The next node lives in a
separate allocation.

This pattern appears in recursive trees, linked lists, and syntax trees.
Contiguous containers such as `Vec<T>` are often faster for ordinary sequences
because they need fewer allocations.

## Boxes can own trait objects

A trait object has no single compile-time size because different implementing
types may have different sizes. `Box<dyn Trait>` provides a sized owning
pointer:

```rust
trait Speak {
    fn speak(&self) -> &'static str;
}

struct Cat;
struct Dog;

impl Speak for Cat {
    fn speak(&self) -> &'static str {
        "meow"
    }
}

impl Speak for Dog {
    fn speak(&self) -> &'static str {
        "woof"
    }
}

fn main() {
    let animals: Vec<Box<dyn Speak>> = vec![
        Box::new(Cat),
        Box::new(Dog),
    ];

    for animal in animals {
        println!("{}", animal.speak());
    }
}
```

The vector owns boxes of one fixed pointer shape. Each box may contain a
different concrete type implementing `Speak`.

Calls through `dyn Speak` use dynamic dispatch: the implementation is selected
at runtime.

## Convert a box back into its value

Dereferencing can move a value out of a box:

```rust
fn main() {
    let boxed = Box::new(String::from("hello"));
    let text: String = *boxed;

    println!("{text}");
}
```

`Box::into_inner` expresses the same operation directly on toolchains where it
is available. Moving out consumes the box and transfers the `T` to the caller.

## Box slices and strings

A box can own a dynamically sized slice:

```rust
fn main() {
    let values: Box<[i32]> = vec![10, 20, 30].into_boxed_slice();
    println!("{values:?}");
}
```

`Box<[T]>` owns a fixed-length heap allocation but does not keep extra vector
capacity.

Owned text can similarly become `Box<str>`:

```rust
fn main() {
    let text: Box<str> = String::from("hello").into_boxed_str();
    println!("{text}");
}
```

These types are useful when the data must be heap-owned but will not grow.

## `Box` does not provide shared ownership

Moving a `Box<T>` transfers its one ownership claim. Borrowing it provides
temporary access. If several long-lived owners are required, use `Rc<T>` in
single-threaded code or `Arc<T>` in multi-threaded code.

```text
Box<T>  one owner of heap-allocated T
Rc<T>   multiple owners in one thread
Arc<T>  multiple owners across threads
```

Those shared pointers keep a reference count and release the value when the
last owner is dropped.

## Do not box values without a reason

This adds an allocation without changing the program's capabilities:

```rust
let number = Box::new(42);
```

An ordinary `i32` is smaller to access and simpler to own. Use `Box<T>` when the
indirection solves a concrete problem:

- a recursive type needs a known size;
- a trait object needs an owning pointer;
- a large value should remain at a stable heap location;
- ownership of a dynamically sized value such as `[T]` or `str` is needed;
- an API explicitly transfers a heap allocation.

Heap allocation and pointer indirection have costs. `Box` is a precise
ownership tool, not a default wrapper for ordinary values.
