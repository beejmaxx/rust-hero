# Smart Pointers

A smart pointer is a value that acts like a pointer and adds ownership or access
behavior. Common standard-library smart pointers include:

```text
Box<T>       one owner of heap-allocated T
Rc<T>        shared ownership in one thread
Arc<T>       shared ownership across threads
Cell<T>      interior mutation for Copy values
RefCell<T>   runtime-checked borrowing in one thread
Mutex<T>     synchronized mutation across threads
```

`Box<T>` has its own chapter. This chapter focuses on shared ownership and
interior mutability.

## `Deref` provides pointer-like access

Smart pointers usually implement `Deref`, allowing access to their target:

```rust
fn length(text: &str) -> usize {
    text.len()
}

fn main() {
    let text = Box::new(String::from("hello"));
    println!("{}", length(&text));
}
```

Rust follows `Box<String>` to `String`, then borrows it as `str`. This automatic
conversion is called deref coercion.

Smart pointers also implement `Drop` when they need cleanup behavior, such as
freeing an allocation, decrementing a reference count, or unlocking a mutex.

## `Rc<T>` provides shared ownership

`Rc` means reference counted. Cloning an `Rc<T>` creates another owner of the
same value rather than cloning `T`:

```rust
use std::rc::Rc;

fn main() {
    let first = Rc::new(String::from("shared"));
    let second = Rc::clone(&first);

    println!("{first}");
    println!("{second}");
    println!("owners: {}", Rc::strong_count(&first));
}
```

```text
first ──┐
        ├──▶ String("shared")
second ─┘
```

The inner value is dropped when the final strong `Rc` owner is dropped.

`Rc::clone(&value)` and `value.clone()` do the same thing. The explicit form
makes it clear that only the pointer and reference count are cloned.

## `Rc<T>` does not allow ordinary mutation

Shared ownership means several parts of a program may access the value:

```rust,compile_fail
use std::rc::Rc;

fn main() {
    let mut first = Rc::new(String::from("shared"));
    let second = Rc::clone(&first);

    first.push('!');
    println!("{second}");
}
```

Making the binding mutable only allows replacing the `Rc`; it does not grant
exclusive access to the shared `String`.

`Rc::get_mut` provides mutable access when there is exactly one strong owner:

```rust
use std::rc::Rc;

fn main() {
    let mut text = Rc::new(String::from("hello"));

    if let Some(text) = Rc::get_mut(&mut text) {
        text.push('!');
    }

    println!("{text}");
}
```

Once another owner exists, `get_mut` returns `None`.

## `Cell<T>` provides simple interior mutation

Interior mutability means changing data through a shared reference. `Cell<T>`
supports replacing or copying values without producing references to the
inside:

```rust
use std::cell::Cell;

struct Counter {
    value: Cell<u32>,
}

impl Counter {
    fn increment(&self) {
        self.value.set(self.value.get() + 1);
    }
}

fn main() {
    let counter = Counter {
        value: Cell::new(0),
    };

    counter.increment();
    counter.increment();

    println!("{}", counter.value.get());
}
```

`increment` takes `&self`, yet changes the stored number. `Cell::get` is
available when `T: Copy`.

Use `Cell` for small values such as counters, flags, and enum states in
single-threaded code.

## `RefCell<T>` checks borrowing at runtime

`RefCell<T>` applies the usual borrowing rule dynamically:

```text
any number of shared borrows
            or
one mutable borrow
```

```rust
use std::cell::RefCell;

fn main() {
    let names = RefCell::new(vec![String::from("Ada")]);

    names.borrow_mut().push(String::from("Grace"));

    let borrowed = names.borrow();
    println!("{borrowed:?}");
}
```

`borrow()` returns a shared guard. `borrow_mut()` returns a mutable guard. The
guards release their borrows when dropped.

Conflicting borrows panic instead of failing compilation:

```rust,no_run
use std::cell::RefCell;

fn main() {
    let value = RefCell::new(10);
    let shared = value.borrow();
    let mutable = value.borrow_mut(); // panics

    println!("{shared} {mutable}");
}
```

Use `try_borrow` and `try_borrow_mut` when a conflict should return an error
instead of panicking.

`RefCell` does not remove the borrowing rule. It postpones enforcement until
runtime, which is useful when a safe pattern is difficult for the compiler to
prove statically.

## Combine `Rc` and `RefCell`

`Rc<RefCell<T>>` provides shared ownership of mutable data in one thread:

```rust
use std::cell::RefCell;
use std::rc::Rc;

fn main() {
    let shared = Rc::new(RefCell::new(vec![10, 20]));
    let other = Rc::clone(&shared);

    shared.borrow_mut().push(30);
    other.borrow_mut().push(40);

    println!("{:?}", shared.borrow());
}
```

Each wrapper solves a different requirement:

```text
Rc       several owners
RefCell  mutation through shared ownership
```

The combination adds runtime bookkeeping and possible borrow panics. Prefer
ordinary ownership and `&mut T` when the program can express them directly.

## Reference cycles can leak `Rc` values

Reference counting cannot free a cycle of strong owners. If A owns B and B owns
A, neither count reaches zero.

`Weak<T>` is a non-owning reference-counted pointer. It does not keep the value
alive:

```rust
use std::rc::{Rc, Weak};

fn main() {
    let owner = Rc::new(String::from("value"));
    let observer: Weak<String> = Rc::downgrade(&owner);

    println!("{:?}", observer.upgrade());
    drop(owner);
    println!("{:?}", observer.upgrade());
}
```

`upgrade` returns `Option<Rc<T>>` because the value may already have been
dropped.

Use weak links for parent pointers, caches, observers, and other relationships
that should not own the target.

## `Arc<T>` provides thread-safe shared ownership

`Arc` means atomically reference counted. It has an interface similar to `Rc`
but updates its count safely across threads:

```rust
use std::sync::Arc;
use std::thread;

fn main() {
    let message = Arc::new(String::from("hello"));
    let worker_message = Arc::clone(&message);

    let worker = thread::spawn(move || {
        println!("worker: {worker_message}");
    });

    println!("main: {message}");
    worker.join().unwrap();
}
```

The `move` closure owns one `Arc`, while `main` keeps another. Both refer to the
same `String`.

Atomic reference counting costs more than `Rc`, so use `Rc` when ownership will
remain in one thread.

Like `Rc`, `Arc` provides shared access, not automatic mutable access.

## `Mutex<T>` synchronizes mutation

A mutex allows only one thread at a time to access its inner value:

```rust
use std::sync::Mutex;

fn main() {
    let counter = Mutex::new(0);

    {
        let mut value = counter.lock().unwrap();
        *value += 1;
    }

    println!("{}", *counter.lock().unwrap());
}
```

`lock` waits until access is available and returns a guard. The guard implements
`DerefMut`, so it can modify the inner value. Dropping the guard unlocks the
mutex.

Keep guards in small scopes. Holding a lock during slow work prevents other
threads from accessing the value.

## Combine `Arc` and `Mutex`

`Arc<Mutex<T>>` provides shared ownership and synchronized mutation across
threads:

```rust
use std::sync::{Arc, Mutex};
use std::thread;

fn main() {
    let counter = Arc::new(Mutex::new(0));
    let mut workers = Vec::new();

    for _ in 0..4 {
        let counter = Arc::clone(&counter);

        workers.push(thread::spawn(move || {
            let mut value = counter.lock().unwrap();
            *value += 1;
        }));
    }

    for worker in workers {
        worker.join().unwrap();
    }

    println!("{}", *counter.lock().unwrap());
}
```

Again, each wrapper has one job:

```text
Arc    several thread-safe owners
Mutex  one synchronized mutable accessor
```

Do not add wrappers mechanically. Begin with the required ownership and access
pattern, then add only the layers that provide it.

## Mutex poisoning

If a thread panics while holding a standard-library mutex, later `lock` calls
return a `PoisonError`:

```rust,ignore
let value = mutex.lock()?;
```

Poisoning warns that the protected data may be in an inconsistent state. Small
examples often use `.unwrap()`. Production code should decide whether to stop,
recover the guard, or repair the state.

## Choose the smallest sufficient tool

```text
Need one owner on the heap?                 Box<T>
Need several owners in one thread?         Rc<T>
Need a small interior-mutable value?        Cell<T>
Need runtime-checked borrowing?             RefCell<T>
Need several owners across threads?         Arc<T>
Need synchronized mutation across threads? Mutex<T>
Need both across threads?                   Arc<Mutex<T>>
```

Smart pointers move some guarantees from ordinary ownership into reference
counts, runtime borrow checks, atomic operations, or locks. Those tools are
valuable when the design requires them, but direct ownership and ordinary
references remain simpler and cheaper.
