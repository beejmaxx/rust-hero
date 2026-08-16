# Threads

A thread is an independently scheduled execution path with its own call stack.
Threads can run simultaneously on different CPU cores and share the process's
memory.

## Spawning

`thread::spawn` accepts a closure and returns a join handle:

```rust
use std::thread;

fn main() {
    let handle = thread::spawn(|| {
        21 * 2
    });

    let answer = handle.join().unwrap();
    println!("{answer}");
}
```

The closure's return type becomes `JoinHandle<T>`. Calling `join` waits for the
thread and returns `Result<T, Box<dyn Any + Send>>` because the thread may panic.

Dropping a join handle detaches the thread; it does not cancel or wait for it.

## Ownership

Spawned threads commonly use `move` closures because they may outlive the
creating stack frame:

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

Separate the ownership events:

```text
move closure       transfers message into the closure
println! call      temporarily borrows the closure-owned message
thread completion  drops the closure and message
```

A value may move into a thread and then be borrowed repeatedly inside it.

## Scoped threads

`thread::scope` lets threads borrow local values because every scoped thread is
joined before the scope returns:

```rust
use std::thread;

fn main() {
    let values = [10, 20, 30, 40];

    let total = thread::scope(|scope| {
        let left = scope.spawn(|| values[..2].iter().sum::<i32>());
        let right = scope.spawn(|| values[2..].iter().sum::<i32>());

        left.join().unwrap() + right.join().unwrap()
    });

    println!("{total}");
}
```

The compiler knows `values` outlives both scoped threads. Ordinary
`thread::spawn` instead requires owned or `'static` captures.

## Channels

A channel transfers values between threads. The standard `mpsc` channel has
multiple producers and one consumer:

```rust
use std::sync::mpsc;
use std::thread;

fn main() {
    let (sender, receiver) = mpsc::channel();

    let worker = thread::spawn(move || {
        sender.send(String::from("done")).unwrap();
    });

    let message = receiver.recv().unwrap();
    worker.join().unwrap();

    println!("{message}");
}
```

Trace the types and moves:

```text
sender              Sender<String>
message in worker   String
send(message)       moves String into the channel
recv()              Result<String, RecvError>
unwrap()             String owned by receiving thread
```

Clone the sender for several producers. The receiver's iterator ends after
every sender is dropped:

```rust
use std::sync::mpsc;
use std::thread;

fn main() {
    let (sender, receiver) = mpsc::channel();
    let mut workers = Vec::new();

    for number in 0..3 {
        let sender = sender.clone();
        workers.push(thread::spawn(move || sender.send(number).unwrap()));
    }

    drop(sender);

    for number in receiver {
        println!("{number}");
    }

    for worker in workers {
        worker.join().unwrap();
    }
}
```

## Backpressure

`sync_channel(capacity)` creates a bounded channel. Sending blocks when its
buffer is full until the receiver makes space:

```rust
use std::sync::mpsc;
use std::thread;

fn main() {
    let (sender, receiver) = mpsc::sync_channel(1);

    let worker = thread::spawn(move || {
        sender.send(10).unwrap();
        sender.send(20).unwrap();
    });

    println!("{}", receiver.recv().unwrap());
    println!("{}", receiver.recv().unwrap());
    worker.join().unwrap();
}
```

A zero-capacity channel is a rendezvous: sender and receiver must meet for each
transfer. Bounded queues control memory and communicate pressure to producers.

## Shared state

Use `Arc<Mutex<T>>` when threads need shared ownership of mutable data:

```rust
use std::sync::{Arc, Mutex};
use std::thread;

fn main() {
    let total = Arc::new(Mutex::new(0_u64));
    let mut workers = Vec::new();

    for _ in 0..4 {
        let total = Arc::clone(&total);

        workers.push(thread::spawn(move || {
            let mut guard = total.lock().unwrap();
            *guard += 1;
        }));
    }

    for worker in workers {
        worker.join().unwrap();
    }

    println!("{}", *total.lock().unwrap());
}
```

```text
Arc<Mutex<u64>>       shared ownership of the lock
lock()                Result<MutexGuard<'_, u64>, PoisonError<_>>
unwrap()              MutexGuard<'_, u64>
*guard                u64 behind the guard
```

The guard unlocks the mutex when dropped.

## Poisoning

A standard mutex becomes poisoned when a thread panics while holding its lock.
`lock` still returns the guard inside `PoisonError`, allowing the program to
decide whether the protected invariant remains trustworthy.

`unwrap` is reasonable when poisoning makes continued execution invalid. Use
`into_inner` or repair logic only when the program has a deliberate recovery
policy.

## Deadlocks

A deadlock occurs when threads wait forever for resources held by one another.
Reduce the risk by:

- keeping critical sections short;
- not performing slow or blocking work while holding a guard;
- using one global lock order when several locks are needed;
- avoiding calls into unknown code while locked; and
- preferring message passing or ownership transfer when practical.

Make guard lifetimes visible with a block:

```rust
use std::sync::Mutex;

fn main() {
    let values = Mutex::new(vec![1, 2, 3]);

    let length = {
        let guard = values.lock().unwrap();
        guard.len()
    };

    println!("{length}");
}
```

## Atomics

Atomic types perform synchronized operations on individual scalar values:

```rust
use std::sync::atomic::{AtomicUsize, Ordering};

fn main() {
    let count = AtomicUsize::new(0);
    count.fetch_add(1, Ordering::Relaxed);

    println!("{}", count.load(Ordering::Relaxed));
}
```

Atomics avoid a mutex for simple counters and flags, but memory ordering and
multi-value invariants are advanced. Prefer a lock when the synchronization
contract is not obviously one atomic operation.

## Choosing

| Need | Starting point |
|---|---|
| transfer ownership of work or results | channel |
| share read-only data | `Arc<T>` |
| share mutable data | `Arc<Mutex<T>>` or `Arc<RwLock<T>>` |
| one scalar counter or flag | atomic |
| borrow local data across known workers | scoped threads |
| process a collection in parallel | Rayon |

Start from the ownership relationship. Synchronization is needed only after
more than one execution path can access the same state.
