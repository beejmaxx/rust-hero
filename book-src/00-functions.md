# Functions

A function gives a typed name to a computation. Its signature states what
values enter, what value leaves, and therefore which calls are valid.

```rust
fn add(left: i32, right: i32) -> i32 {
    left + right
}

fn main() {
    let total = add(20, 22);
    println!("{total}");
}
```

`add` takes two `i32` arguments and returns one `i32`. The compiler checks the
body and every call against that contract.

## Signatures

Every parameter has a written type. The return type follows `->`:

```rust,ignore
fn name(parameter: Type, another: Type) -> ReturnType {
    // body
}
```

Parameter names exist inside the body. Argument expressions belong to the
caller:

```rust
fn difference(left: i32, right: i32) -> i32 {
    left - right
}

fn main() {
    let first = 10;
    let result = difference(first, 3);
    println!("{result}");
}
```

Rust does not overload functions by parameter type. Two functions in the same
scope cannot share a name merely because their signatures differ.

## Expressions

Most Rust syntax produces a value. A block produces its final expression:

```rust
fn adjusted(number: i32) -> i32 {
    let offset = 2; // statement

    {
        let doubled = number * 2;
        doubled + offset // block expression
    }
}

fn main() {
    println!("{}", adjusted(20));
}
```

`let` bindings are statements. `number * 2`, `doubled + offset`, and the inner
block are expressions.

A semicolon discards an expression's value and makes it produce `()`:

```rust,compile_fail
fn doubled(number: i32) -> i32 {
    number * 2;
}
```

The body produces `()`, but the signature requires `i32`.

## Returns

The final expression is the normal return value:

```rust
fn absolute(number: i32) -> i32 {
    if number < 0 {
        -number
    } else {
        number
    }
}

fn main() {
    println!("{}", absolute(-4));
}
```

Both `if` branches must produce `i32` because the complete expression must have
one type.

`return` exits immediately and is useful for guard conditions:

```rust
fn classify(number: i32) -> &'static str {
    if number < 0 {
        return "negative";
    }

    if number == 0 {
        return "zero";
    }

    "positive"
}

fn main() {
    println!("{}", classify(3));
}
```

`return value;` may appear anywhere in the function. The final expression is
usually clearer for the normal successful path.

## Unit

A function without a written return type returns `()`:

```rust
fn greet(name: &str) {
    println!("Hello, {name}");
}

fn main() {
    let result = greet("Ferris");
    assert_eq!(result, ());
}
```

These signatures are equivalent:

```rust,ignore
fn log() { }
fn log() -> () { }
```

The first is idiomatic.

## Ownership

Parameters are local bindings. Their types state what happens at the call:

| Parameter | Call receives | Caller afterward |
|---|---|---|
| `value: T` | owned value | moved unless `T: Copy` |
| `value: &T` | shared borrow | usable |
| `value: &mut T` | exclusive mutable borrow | usable after borrow ends |

```rust
fn length(text: &String) -> usize {
    text.len()
}

fn consume(text: String) -> usize {
    text.len()
}

fn main() {
    let text = String::from("hello");

    let first = length(&text);
    let second = consume(text);

    println!("{first} {second}");
}
```

`length` borrows the string. `consume` moves it. Returning an owned value moves
that value back to the caller.

## Mutation

A parameter binding can be mutable independently of whether the value was
borrowed:

```rust
fn countdown(mut number: u32) {
    while number > 0 {
        println!("{number}");
        number -= 1;
    }
}

fn append(text: &mut String) {
    text.push('!');
}

fn main() {
    countdown(2);

    let mut text = String::from("hello");
    append(&mut text);
    println!("{text}");
}
```

`mut number` permits reassigning the local parameter. `&mut String` permits
changing the caller's string through a mutable reference.

## Generics

A generic signature describes a family of concrete functions:

```rust
fn identity<T>(value: T) -> T {
    value
}

fn main() {
    let number = identity(42_u64);
    let text = identity(String::from("hello"));

    println!("{number} {text}");
}
```

Resolve type parameters at each call site:

```text
identity(42_u64)             T = u64     fn(u64) -> u64
identity(String::from(...))  T = String  fn(String) -> String
```

Trait bounds restrict which concrete types are valid. The Generics and Traits
chapters develop those contracts.

## Function pointers

Writing a function's name without calling it produces a function item. It can
coerce to a function pointer written `fn(Parameters) -> Return`:

```rust
fn add(left: i32, right: i32) -> i32 {
    left + right
}

fn subtract(left: i32, right: i32) -> i32 {
    left - right
}

fn apply(operation: fn(i32, i32) -> i32, left: i32, right: i32) -> i32 {
    operation(left, right)
}

fn main() {
    let operation: fn(i32, i32) -> i32 = add;

    println!("{}", operation(20, 22));
    println!("{}", apply(subtract, 50, 8));
}
```

A function pointer contains an address to executable code and cannot capture
local variables. Closures can capture their environment and also satisfy the
`Fn`, `FnMut`, or `FnOnce` traits.

## Never

The never type `!` marks a function that cannot return normally:

```rust,no_run
fn stop(message: &str) -> ! {
    panic!("{message}");
}

fn main() {
    stop("unrecoverable");
}
```

Panicking, terminating the process, and infinite loops may produce `!`. Since
no value ever returns, `!` can fit where another type is required:

```rust,no_run
fn parse_or_stop(text: &str) -> u32 {
    match text.parse() {
        Ok(number) => number,
        Err(_) => panic!("invalid number"),
    }
}

fn main() {
    println!("{}", parse_or_stop("42"));
}
```

The success arm produces `u32`; the panic arm never produces a conflicting
value.

## Forms

Modifiers change when or how a function may be called:

| Form | Meaning |
|---|---|
| `const fn` | may run during constant evaluation when its operations permit |
| `async fn` | returns a future |
| `unsafe fn` | caller must uphold additional safety conditions |
| `extern "C" fn` | uses a specified calling convention |

Each remains a typed function. Their dedicated chapters or the Advanced map
cover the additional rules.
