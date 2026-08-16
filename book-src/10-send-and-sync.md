# `Send` and `Sync`

`Send` and `Sync` are marker traits describing whether types may cross or be
shared across thread boundaries safely.

```text
T: Send   ownership of T may move to another thread
T: Sync   &T may be shared between threads
```

`T: Sync` is equivalent to `&T: Send`. Neither trait provides methods; their
presence allows APIs such as thread spawning to accept the type.

## `Send`

Moving an owned `Send` value into a thread is safe:

```rust
use std::thread;

fn main() {
    let message = String::from("hello");

    let handle = thread::spawn(move || {
        println!("{message}");
    });

    handle.join().unwrap();
}
```

`String` is `Send`, so the closure may transfer ownership to the new thread.
The original thread can no longer use `message`.

`Rc<T>` is not `Send` because its reference count is not synchronized:

```rust,compile_fail
use std::rc::Rc;
use std::thread;

fn main() {
    let value = Rc::new(42);
    thread::spawn(move || println!("{value}"));
}
```

Use `Arc<T>` when reference-counted ownership must cross threads.

## `Sync`

A `Sync` value may be accessed through shared references from several threads.
Immutable scalar data is a simple example:

```rust
use std::thread;

fn main() {
    let values = [10, 20, 30];

    thread::scope(|scope| {
        scope.spawn(|| println!("{}", values[0]));
        scope.spawn(|| println!("{}", values[1]));
    });
}
```

The scoped threads borrow `values`. Arrays of `i32` are `Sync`, so their shared
references may be used concurrently.

`Cell<T>` and `RefCell<T>` permit mutation through `&self` without thread
synchronization, so they are not `Sync`.

## Composition

The compiler derives `Send` and `Sync` from a type's fields. A struct is `Send`
when all fields that must move are `Send`, and `Sync` when all fields that may
be shared are `Sync`:

```rust
struct Job {
    name: String,
    attempts: u32,
}

fn require_send<T: Send>() {}
fn require_sync<T: Sync>() {}

fn main() {
    require_send::<Job>();
    require_sync::<Job>();
}
```

One incompatible field changes the whole type:

```rust,compile_fail
use std::rc::Rc;

struct Job {
    name: Rc<String>,
}

fn require_send<T: Send>() {}

fn main() {
    require_send::<Job>();
}
```

Read the error from the outer type inward until it identifies the field that
breaks the requirement.

## Common types

| Type | `Send` | `Sync` | Reason |
|---|---:|---:|---|
| integers, `bool`, `char` | yes | yes | no unsynchronized shared state |
| `String`, `Vec<T>` | if contents allow | if contents allow | owned storage composes |
| `Rc<T>` | no | no | unsynchronized reference count |
| `Arc<T>` | if `T` allows | if `T` allows | atomic reference count |
| `Cell<T>`, `RefCell<T>` | often `Send` | no | runtime mutation is not synchronized |
| `Mutex<T>` | if `T: Send` | if `T: Send` | lock serializes access |

`Arc<T>` synchronizes ownership counts, not arbitrary access to `T`.
`Arc<RefCell<T>>` is still not safely shareable. Use `Arc<Mutex<T>>` when shared
mutable state is genuinely required.

## Bounds

Thread APIs expose their safety requirements as bounds. A simplified spawn
signature is:

```rust,ignore
fn spawn<F, T>(function: F) -> JoinHandle<T>
where
    F: FnOnce() -> T + Send + 'static,
    T: Send + 'static,
```

Substitute the concrete closure and output types:

```text
F: Send      closure and captures may move to the thread
F: 'static   captures do not borrow a shorter-lived stack frame
T: Send      returned value may move back through JoinHandle
T: 'static   output contains no short borrow
```

`'static` does not mean the thread must run forever. It constrains borrowed
data, not execution time.

## Futures

A multithreaded async runtime may move a suspended task between worker threads.
The future must then be `Send`. Every value held across `.await` contributes to
that requirement.

```rust,ignore
async fn task() {
    let value = non_send_value();
    yield_now().await;
    use_value(value);
}
```

If `value` is not `Send`, the generated future is not `Send`. Use it entirely
before the await, choose a thread-safe type, or run the future on a local
single-thread task set when the runtime supports one.

## Implementations

Most types receive `Send` and `Sync` automatically. Manual implementations are
`unsafe` because the compiler cannot verify their invariants:

```rust,ignore
unsafe impl Send for MyType {}
unsafe impl Sync for MyType {}
```

Do not add these implementations merely to silence a compiler error. They are
appropriate only when an unsafe abstraction provides synchronization or
ownership guarantees that the type system cannot derive.
