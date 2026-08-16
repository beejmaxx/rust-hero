# Methods

A method is a function associated with a type. Its first parameter is usually a
receiver named `self`:

```rust
struct Counter {
    value: u64,
}

impl Counter {
    fn value(&self) -> u64 {
        self.value
    }
}

fn main() {
    let counter = Counter { value: 3 };
    println!("{}", counter.value());
}
```

The receiver states how the method uses the value.

## Receivers

There are three common receiver forms:

```rust,ignore
fn consume(self)       // takes ownership
fn read(&self)         // shared borrow
fn change(&mut self)   // exclusive mutable borrow
```

### `self`

A method taking `self` consumes the receiver:

```rust
struct Message(String);

impl Message {
    fn into_text(self) -> String {
        self.0
    }
}

fn main() {
    let message = Message(String::from("hello"));
    let text = message.into_text();

    println!("{text}");
}
```

`message` moves into `into_text` and cannot be used afterward.

### `&self`

A method taking `&self` borrows the receiver for reading:

```rust
struct Message(String);

impl Message {
    fn length(&self) -> usize {
        self.0.len()
    }
}

fn main() {
    let message = Message(String::from("hello"));

    println!("{}", message.length());
    println!("{}", message.0);
}
```

The receiver remains usable after the method returns.

### `&mut self`

A method taking `&mut self` borrows the receiver for mutation:

```rust
struct Counter {
    value: u64,
}

impl Counter {
    fn increment(&mut self) {
        self.value += 1;
    }
}

fn main() {
    let mut counter = Counter { value: 0 };
    counter.increment();

    println!("{}", counter.value);
}
```

The binding must be mutable and no conflicting borrow may be active.

## Method syntax inserts the receiver borrow

This call:

```rust,ignore
counter.value()
```

is approximately equivalent to:

```rust,ignore
Counter::value(&counter)
```

<div class="type-flow" aria-label="Method call borrowing flow">
  <div class="flow-step"><code>counter</code><span>Counter</span></div>
  <div class="flow-arrow">→</div>
  <div class="flow-step"><code>&counter</code><span>&Counter</span></div>
  <div class="flow-arrow">→</div>
  <div class="flow-step"><code>Counter::value(...)</code><span>u64</span></div>
</div>

Rust sees that `value` expects `&self` and inserts the shared borrow. The borrow
usually lasts only for the call.

For a mutable method:

```rust,ignore
counter.increment()
Counter::increment(&mut counter)
```

This is called automatic referencing, or **autoref**.

## Arguments follow their written types

Automatic borrowing of the receiver does not mean every argument is borrowed:

```rust
struct Mailbox {
    messages: Vec<String>,
}

impl Mailbox {
    fn send(&self, message: String) {
        println!("sending {message}");
    }
}

fn main() {
    let mailbox = Mailbox { messages: Vec::new() };
    let message = String::from("hello");

    mailbox.send(message);
    println!("stored: {}", mailbox.messages.len());
}
```

Read the signature one parameter at a time:

```text
&self            temporarily borrows mailbox
message: String  moves message into the method
return: ()       returns no additional value
```

The mailbox remains usable. The original `message` binding does not.

## Method syntax inserts dereferences

Rust searches through pointer-like wrappers to find methods on their targets:

```rust
fn main() {
    let text = Box::new(String::from("hello"));
    println!("{}", text.len());
}
```

`len` is a method on `str`, not on `Box<String>`. Method lookup follows the
pointer layers and applies the required borrow.

<div class="type-flow" aria-label="Automatic dereference flow">
  <div class="flow-step"><code>Box&lt;String&gt;</code><span>owned pointer</span></div>
  <div class="flow-arrow">→</div>
  <div class="flow-step"><code>String</code><span>deref</span></div>
  <div class="flow-arrow">→</div>
  <div class="flow-step"><code>str</code><span>deref</span></div>
  <div class="flow-arrow">→</div>
  <div class="flow-step"><code>&str</code><span>borrow for len</span></div>
</div>

This combination of automatic dereferencing and borrowing is why method calls
often contain fewer visible `*` and `&` operators than their full type flow.

## Use fully qualified syntax to expose the call

Any method can be called as an associated function:

```rust
struct Counter {
    value: u64,
}

impl Counter {
    fn add(&mut self, amount: u64) {
        self.value += amount;
    }
}

fn main() {
    let mut counter = Counter { value: 0 };

    Counter::add(&mut counter, 5);
    println!("{}", counter.value);
}
```

This form is useful while learning because it makes the receiver operation
visible. Ordinary code normally uses `counter.add(5)`.

Trait methods can use fully qualified syntax when several implementations make
the call ambiguous:

```rust
trait Label {
    fn label(&self) -> &'static str;
}

struct Item;

impl Label for Item {
    fn label(&self) -> &'static str {
        "item"
    }
}

fn main() {
    let item = Item;
    println!("{}", <Item as Label>::label(&item));
}
```

## Substitute generic types at the call site

Consider a generic method:

```rust
struct Holder<T> {
    value: T,
}

impl<T> Holder<T> {
    fn get(&self) -> &T {
        &self.value
    }
}

fn main() {
    let holder = Holder { value: 42_u64 };
    let value = holder.get();

    println!("{value}");
}
```

At this call site, `Holder<T>` is `Holder<u64>`. Substitute `T = u64` through
the complete signature:

```text
generic:  fn get(&self) -> &T
concrete: fn get(&self) -> &u64
```

Do not stop at the generic spelling after the receiver's type is known.

The same substitution applies through wrappers:

```text
Mutex<T> with T = u64
lock(&self) -> LockResult<MutexGuard<'_, T>>
becomes
lock(&self) -> LockResult<MutexGuard<'_, u64>>
```

## Read one wrapper at a time

A method can return a type containing several layers:

```rust
use std::sync::{Mutex, MutexGuard};

fn lock_number(value: &Mutex<u64>) -> MutexGuard<'_, u64> {
    value.lock().expect("mutex poisoned")
}

fn main() {
    let value = Mutex::new(42_u64);
    let guard = lock_number(&value);

    println!("{}", *guard);
}
```

The original call has an intermediate result:

<div class="type-flow" aria-label="Mutex lock return flow">
  <div class="flow-step"><code>value.lock()</code><span>LockResult&lt;MutexGuard&lt;'_, u64&gt;&gt;</span></div>
  <div class="flow-arrow">→</div>
  <div class="flow-step"><code>.expect(...)</code><span>MutexGuard&lt;'_, u64&gt;</span></div>
  <div class="flow-arrow">→</div>
  <div class="flow-step"><code>*guard</code><span>u64 place</span></div>
</div>

`expect` removes the `Result` layer. Dereferencing removes the guard layer for
access. Neither operation should be skipped when tracing the type.

## Method chains pass outputs forward

Read a method chain from left to right and record every return type:

```rust
fn main() {
    let length = "  hello  "
        .trim()
        .to_uppercase()
        .len();

    println!("{length}");
}
```

```text
"  hello  "       &'static str
.trim()            &str
.to_uppercase()    String
.len()             usize
```

Each method is resolved against the output of the previous expression.

For a generic chain, substitute concrete types before moving to the next call:

```rust
fn main() {
    let number = Some("42")
        .map(str::parse::<u64>)
        .transpose()
        .expect("invalid number")
        .unwrap_or(0);

    println!("{number}");
}
```

```text
Some("42")                  Option<&str>
.map(parse::<u64>)          Option<Result<u64, ParseIntError>>
.transpose()                Result<Option<u64>, ParseIntError>
.expect(...)                Option<u64>
.unwrap_or(0)               u64
```

## Associated functions have no receiver

An associated function is defined in an `impl` block without `self`:

```rust
struct Counter {
    value: u64,
}

impl Counter {
    fn new() -> Self {
        Self { value: 0 }
    }
}

fn main() {
    let counter = Counter::new();
    println!("{}", counter.value);
}
```

Call it with `Type::function()`, not method syntax. Constructors such as
`String::new`, `Vec::new`, `Arc::new`, and `Mutex::new` are associated
functions.

## Read signatures mechanically

For this signature:

```rust,ignore
fn method(&self, value: T) -> Result<U, E>
```

record four facts:

```text
receiver  &self borrows the receiver
argument  value: T moves value unless T is Copy
return    Result<U, E>
afterward receiver remains usable; value normally does not
```

Then substitute every generic parameter with the concrete type at the call
site. This mechanical reading is more reliable than guessing from the method's
name.
