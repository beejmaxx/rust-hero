# Closures

A closure is an anonymous function that may capture values from its surrounding
scope:

```rust
fn main() {
    let offset = 2;
    let add_offset = |number| number + offset;

    println!("{}", add_offset(40));
}
```

`number` is a parameter supplied by the caller. `offset` is a capture obtained
from the environment where the closure was created.

## Syntax

Closure parameters appear between vertical bars. Parameter and return types are
usually inferred:

```rust
fn main() {
    let double = |number| number * 2;
    let explicit = |number: i32| -> i32 { number * 2 };

    println!("{} {}", double(21), explicit(21));
}
```

Braces are optional for one expression. Multiple statements require a block:

```rust
fn main() {
    let inspect = |text: &str| {
        println!("{text}");
        text.len()
    };

    println!("{}", inspect("hello"));
}
```

Like a function body, the block returns its final expression.

## Types

Every closure expression has its own anonymous concrete type. Even identical
closure expressions have different types:

```rust,ignore
let first = |number| number + 1;
let second = |number| number + 1;
// first and second have different concrete closure types
```

Inference chooses one parameter and return type for a closure. A closure is not
generic merely because its annotations were omitted:

```rust,compile_fail
fn main() {
    let identity = |value| value;

    let text = identity(String::from("hello"));
    let number = identity(42);

    println!("{text} {number}");
}
```

The first call fixes the closure as taking and returning `String`, so the
second call cannot pass `i32`.

## Captures

Rust chooses the least powerful capture mode required by the closure body:

| Body operation | Capture |
|---|---|
| read a value | shared borrow `&T` |
| change a value | mutable borrow `&mut T` |
| consume a value | owned `T` |

A reading closure borrows its capture and may be called repeatedly:

```rust
fn main() {
    let message = String::from("hello");
    let show = || println!("{message}");

    show();
    show();
    println!("{message}");
}
```

A mutating closure holds a mutable borrow and its binding must be mutable to be
called:

```rust
fn main() {
    let mut count = 0;

    let mut increment = || {
        count += 1;
        count
    };

    println!("{}", increment());
    println!("{}", increment());
    println!("{count}");
}
```

The mutable borrow of `count` lasts through the closure's final use.

A closure that moves a captured value out can be called only once:

```rust
fn main() {
    let message = String::from("hello");
    let take = || message;

    let message = take();
    println!("{message}");
}
```

The call transfers the `String` out of the closure, leaving no value for a
second call.

## Arguments

Captures and parameters are separate ownership events:

```rust
fn main() {
    let prefix = String::from("user: ");

    let label = |name: String| {
        format!("{prefix}{name}")
    };

    let first = label(String::from("Ada"));
    let second = label(String::from("Grace"));

    println!("{first}, {second}");
}
```

```text
prefix   captured as &String   borrowed when closure is created
name     parameter String      moved into each call
```

The closure borrows `prefix`, but each argument is separately moved into the
`name` parameter. Determine capture ownership and argument ownership
independently.

## `move`

`move` makes a closure take ownership of its captures:

```rust
fn main() {
    let message = String::from("hello");

    let show = move || println!("{message}");
    show();
    show();
}
```

`message` moves into the closure when `show` is created. The body only borrows
that closure-owned string for printing, so the closure remains callable more
than once.

`move` controls capture, not call count. A `move` closure becomes single-use
only when its body moves a captured value out:

```rust
fn main() {
    let message = String::from("hello");
    let take = move || message;

    println!("{}", take());
}
```

Capturing a `Copy` value with `move` copies it into the closure:

```rust
fn main() {
    let number = 42;
    let show = move || println!("{number}");

    show();
    println!("{number}");
}
```

Move closures are common when a closure may outlive its creating scope, such as
with threads and spawned async tasks.

## Call traits

Closure call behavior is represented by three traits:

| Trait | Approximate receiver | Closure may |
|---|---|---|
| `FnOnce(Args) -> Output` | `self` | consume captures |
| `FnMut(Args) -> Output` | `&mut self` | mutate captures |
| `Fn(Args) -> Output` | `&self` | read captures |

Every closure implements `FnOnce`. A closure also implements `FnMut` if calling
it does not move a capture out, and `Fn` if calling it does not mutate a
capture.

```text
Fn  ⊂  FnMut  ⊂  FnOnce
```

Therefore a function requiring `FnOnce` accepts the widest range of closures;
a function requiring `Fn` guarantees that its operation is repeatedly callable
through a shared reference.

The trait describes what a call does, not how the closure originally captured
its fields. A closure may own captures because of `move` and still implement
`Fn`.

## Parameters

Accept a closure with `impl Trait` or an equivalent generic bound:

```rust
fn apply(operation: impl Fn(i32) -> i32, value: i32) -> i32 {
    operation(value)
}

fn main() {
    let offset = 2;
    let result = apply(|number| number + offset, 40);

    println!("{result}");
}
```

Choose the weakest requirement imposed by the function body:

```rust
fn call_once(operation: impl FnOnce()) {
    operation();
}

fn call_twice(mut operation: impl FnMut()) {
    operation();
    operation();
}

fn main() {
    let message = String::from("done");
    call_once(|| drop(message));

    let mut count = 0;
    call_twice(|| count += 1);
    println!("{count}");
}
```

`call_once` may accept a closure that consumes a capture. `call_twice` requires
the closure to remain valid after its first call and takes its local closure
binding mutably.

## Returns

Return one concrete closure type with `impl Fn`, `impl FnMut`, or `impl FnOnce`:

```rust
fn multiplier(factor: i32) -> impl Fn(i32) -> i32 {
    move |number| number * factor
}

fn main() {
    let triple = multiplier(3);
    println!("{}", triple(14));
}
```

`move` puts `factor` inside the returned closure instead of returning a borrow
of the function's local binding.

`impl Fn` represents one hidden concrete type. Different branches cannot return
different closure types behind the same `impl Trait`:

```rust,compile_fail
fn operation(add: bool, amount: i32) -> impl Fn(i32) -> i32 {
    if add {
        move |number| number + amount
    } else {
        move |number| number - amount
    }
}
```

Use a function pointer when no branch captures data, or a trait object when the
concrete closure types genuinely vary.

## Storage

Trait objects erase different closure types behind one pointer type:

```rust
fn main() {
    let offset = 2;
    let operations: Vec<Box<dyn Fn(i32) -> i32>> = vec![
        Box::new(|number| number * 2),
        Box::new(move |number| number + offset),
    ];

    for operation in operations {
        println!("{}", operation(10));
    }
}
```

`Box<dyn Fn(...)>` adds allocation and dynamic dispatch. Prefer a generic
parameter when all calls use one closure type; use a trait object for
heterogeneous storage or runtime selection.

Captureless closures can coerce to function pointers:

```rust
fn double(number: i32) -> i32 {
    number * 2
}

fn main() {
    let operations: [fn(i32) -> i32; 2] = [
        double,
        |number| number + 1,
    ];

    println!("{} {}", operations[0](10), operations[1](10));
}
```

A function pointer cannot represent a closure that carries captured state.

## Lifetimes

A closure that borrows a local value cannot outlive that value:

```rust,compile_fail
fn make_label() -> impl Fn() {
    let message = String::from("hello");
    || println!("{message}")
}
```

Make the returned closure own its capture:

```rust
fn make_label() -> impl Fn() {
    let message = String::from("hello");
    move || println!("{message}")
}

fn main() {
    let label = make_label();
    label();
}
```

The same rule explains why thread and task APIs commonly require `move` plus
`'static`: independently scheduled work cannot borrow a stack frame that may
finish first.
