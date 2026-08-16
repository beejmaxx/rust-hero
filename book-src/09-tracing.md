# Tracing

Type tracing means recording the concrete type and ownership effect of each
expression. It is especially useful when code combines generics, methods,
closures, and nested wrappers.

## Read expressions from the inside out

Start with the innermost value:

```rust
use std::sync::{Arc, Mutex};

fn main() {
    let total = Arc::new(Mutex::new(0_u64));
    println!("{}", *total.lock().unwrap());
}
```

<div class="type-flow type-flow-vertical" aria-label="Constructing Arc Mutex u64">
  <div class="flow-step"><code>0_u64</code><span>u64</span></div>
  <div class="flow-arrow">↓</div>
  <div class="flow-step"><code>Mutex::new(...)</code><span>Mutex&lt;u64&gt;</span></div>
  <div class="flow-arrow">↓</div>
  <div class="flow-step"><code>Arc::new(...)</code><span>Arc&lt;Mutex&lt;u64&gt;&gt;</span></div>
  <div class="flow-arrow">↓</div>
  <div class="flow-step"><code>total</code><span>owns Arc&lt;Mutex&lt;u64&gt;&gt;</span></div>
</div>

Each constructor adds exactly one wrapper.

## Peel one wrapper at a time

Now trace access to the inner number:

<div class="type-flow type-flow-vertical" aria-label="Peeling Arc Mutex guard wrappers">
  <div class="flow-step"><code>total</code><span>Arc&lt;Mutex&lt;u64&gt;&gt;</span></div>
  <div class="flow-arrow">↓ deref + autoref</div>
  <div class="flow-step"><code>total.lock()</code><span>LockResult&lt;MutexGuard&lt;'_, u64&gt;&gt;</span></div>
  <div class="flow-arrow">↓ unwrap success</div>
  <div class="flow-step"><code>.expect(...)</code><span>MutexGuard&lt;'_, u64&gt;</span></div>
  <div class="flow-arrow">↓ dereference guard</div>
  <div class="flow-step"><code>*guard</code><span>u64 place</span></div>
</div>

`Arc` does not directly produce `u64`. `Mutex::lock` does not directly produce
`u64`. The guard is a real intermediate value that keeps the mutex locked.

The standard alias `LockResult<T>` is a `Result<T, PoisonError<T>>`. Expanding
aliases can reveal a wrapper that otherwise looks hidden.

## Separate construction from access

These are different questions:

```text
How was the wrapped value constructed?
How does this operation access it now?
```

Construction:

```text
u64 → Mutex<u64> → Arc<Mutex<u64>>
```

Access:

```text
&Mutex<u64> → LockResult<MutexGuard<u64>> → MutexGuard<u64> → &mut u64
```

Do not collapse them into one imagined conversion from `Arc<Mutex<u64>>` to
`u64`.

## Separate entering a closure from use inside it

`move` on a closure controls how captured variables enter the closure:

```rust
use std::thread;

fn main() {
    let message = String::from("hello");

    let worker = thread::spawn(move || {
        println!("{message}");
    });

    worker.join().unwrap();
}
```

<div class="ownership-flow" aria-label="Closure capture and inner borrowing">
  <div><strong>Capture</strong><code>message → closure</code><span>String moves into the closure</span></div>
  <div><strong>Use</strong><code>println!("{message}")</code><span>formatting borrows the closure-owned String</span></div>
  <div><strong>Drop</strong><code>closure completes</code><span>closure-owned String is dropped</span></div>
</div>

A value can move into a new scope and then be borrowed repeatedly inside that
scope. The move and borrow occur at different boundaries.

## Trace a channel send

Consider a sender carrying fallible values:

```rust
use std::sync::mpsc;

fn main() {
    let (sender, receiver) = mpsc::channel::<Result<u64, String>>();
    let result = Ok(42_u64);

    sender.send(result).unwrap();
    println!("{:?}", receiver.recv().unwrap());
}
```

The concrete method operation is:

```text
receiver: sender                 Sender<Result<u64, String>>
autoref: &sender                 &Sender<Result<u64, String>>
argument: result                 Result<u64, String> moves into channel
return: sender.send(result)      Result<(), SendError<Result<u64, String>>>
unwrap: .unwrap()                ()
```

<div class="type-flow" aria-label="Channel send ownership flow">
  <div class="flow-step"><code>sender</code><span>borrowed as &self</span></div>
  <div class="flow-arrow">+</div>
  <div class="flow-step"><code>result</code><span>moved argument</span></div>
  <div class="flow-arrow">→</div>
  <div class="flow-step"><code>send(...)</code><span>Result&lt;(), SendError&lt;...&gt;&gt;</span></div>
</div>

The sender remains usable because `send` takes `&self`. The sent value normally
does not because `send` takes it by value.

## Substitute generics before tracing methods

Start from known concrete declarations:

```rust
use std::sync::Mutex;

fn main() {
    let total: Mutex<u64> = Mutex::new(0);
    let guard = total.lock().unwrap();

    println!("{}", *guard);
}
```

The generic method is described using `T`:

```rust,ignore
fn lock(&self) -> LockResult<MutexGuard<'_, T>>
```

The receiver proves `T = u64`. Substitute immediately:

```rust,ignore
fn lock(&self) -> LockResult<MutexGuard<'_, u64>>
```

Then trace the method result. Repeating the generic signature without replacing
`T` loses the most useful information available at the call site.

## Expand method receivers

Rewrite method syntax when ownership is unclear:

```text
sender.send(result)
Sender::send(&sender, result)

total.lock()
Mutex::lock(&*total)
```

The second example assumes `total: Arc<Mutex<u64>>`:

1. `Arc` dereferences to `Mutex<u64>`.
2. `lock` requires `&self`.
3. Rust borrows the dereferenced mutex.

You rarely write the expanded form in ordinary code. It is a diagnostic tool
for understanding the call.

## Build a type ledger

Use one row per important expression:

<div class="ledger-wrap">
<table class="type-ledger">
  <thead><tr><th>Expression</th><th>Concrete type</th><th>Operation</th><th>Usable after?</th></tr></thead>
  <tbody>
    <tr><td><code>total</code></td><td><code>Arc&lt;Mutex&lt;u64&gt;&gt;</code></td><td>owned binding</td><td>yes</td></tr>
    <tr><td><code>Arc::clone(&total)</code></td><td><code>Arc&lt;Mutex&lt;u64&gt;&gt;</code></td><td>borrow total; create owner</td><td>yes</td></tr>
    <tr><td><code>total.lock()</code></td><td><code>LockResult&lt;MutexGuard&lt;u64&gt;&gt;</code></td><td>borrow inner mutex</td><td>after guard drops</td></tr>
    <tr><td><code>sender.send(result)</code></td><td><code>Result&lt;(), SendError&lt;...&gt;&gt;</code></td><td>borrow sender; move result</td><td>sender yes; result no</td></tr>
  </tbody>
</table>
</div>

For unfamiliar code, record:

```text
expression
concrete input type
receiver operation: move, &self, or &mut self
argument operation: move, borrow, or copy
concrete output type
which bindings remain usable
```

## Trace chains line by line

Avoid reasoning about a whole chain as one operation:

```rust
fn main() {
    let total = ["2", "3", "4"]
        .into_iter()
        .map(str::parse::<u64>)
        .collect::<Result<Vec<_>, _>>()
        .unwrap()
        .into_iter()
        .product::<u64>();

    println!("{total}");
}
```

```text
["2", "3", "4"]                    [&str; 3]
.into_iter()                         IntoIter<&str, 3>
.map(parse::<u64>)                   Iterator<Item = Result<u64, ParseIntError>>
.collect::<Result<Vec<_>, _>>()      Result<Vec<u64>, ParseIntError>
.unwrap()                            Vec<u64>
.into_iter()                         IntoIter<u64>
.product::<u64>()                    u64
```

Knowing that `.product()` exists is API knowledge. Reading its discovered
signature and fitting it into the chain is type knowledge. Use documentation
and autocomplete for the first; practice the ledger for the second.

## Handle `?` as one wrapper operation

`?` extracts success or returns failure early:

```rust
use std::num::ParseIntError;

fn product(values: &[&str]) -> Result<u64, ParseIntError> {
    let numbers: Vec<u64> = values
        .iter()
        .map(|value| value.parse::<u64>())
        .collect::<Result<_, _>>()?;

    Ok(numbers.into_iter().product())
}

fn main() {
    println!("{:?}", product(&["2", "3", "4"]));
}
```

```text
before ?  Result<Vec<u64>, ParseIntError>
after ?   Vec<u64>
failure   returns Err(ParseIntError) from product
```

`?` does not panic and does not erase the error type.

## Practice on five bindings

Choose five central bindings from the program, such as:

```text
job
result
sender
receiver
worker
```

For each binding, write the concrete type, current owner, next ownership
operation, output type, and whether it remains usable. Do not add new program
features until the ledger has no unknown transitions.

The goal is not to memorize every library method. It is to make type
substitution, receiver expansion, wrapper peeling, and ownership effects
mechanical.
