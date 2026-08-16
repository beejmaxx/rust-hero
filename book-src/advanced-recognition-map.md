# Advanced

These features matter in low-level abstractions, runtimes, FFI, and specialized
concurrent structures. Most programs use safe APIs built on them without
implementing the internals directly.

## `unsafe`

`unsafe` permits five operations the compiler cannot prove safe:

- dereference a raw pointer;
- call an unsafe function or method;
- access or modify a mutable static;
- implement an unsafe trait; and
- access fields of a union.

An unsafe block does not disable the borrow checker. It makes the programmer
responsible for the additional invariant of those operations.

```rust
fn first(values: &[i32]) -> Option<&i32> {
    if values.is_empty() {
        None
    } else {
        // SAFETY: the check proves index 0 is in bounds.
        Some(unsafe { values.get_unchecked(0) })
    }
}

fn main() {
    println!("{:?}", first(&[10, 20]));
}
```

Keep unsafe blocks small, state their invariants, and expose a safe API only
when every safe caller is forced to uphold them automatically.

## Raw pointers

`*const T` and `*mut T` may be null, dangling, unaligned, or aliased. Creating
one is safe; dereferencing it is unsafe.

Raw pointers are common at FFI boundaries and inside data structures whose
validity is enforced manually. References should be created from them only
when alignment, lifetime, initialization, and aliasing requirements hold.

## `Pin`

`Pin<P>` prevents safe code from moving a value through pointer `P` when that
value may rely on a stable address. This supports self-referential state
machines such as compiler-generated futures.

`Unpin` marks types that remain safe to move while pinned. Most ordinary types
are `Unpin`, so pinning adds no practical restriction for them. Typical async
code uses `.await` and never manipulates `Pin` directly.

## Manual futures

`Future::poll` receives a pinned mutable future and a wake context:

```rust,ignore
fn poll(
    self: Pin<&mut Self>,
    context: &mut Context<'_>,
) -> Poll<Self::Output>;
```

It must return quickly, return `Pending` when blocked, and arrange for the
waker to be notified when progress may be possible. Use `async fn` unless
implementing a primitive executor, synchronization type, or adapter.

## Atomics

Atomic operations synchronize individual memory locations without a lock.
Ordering controls which other memory effects become visible:

```text
Relaxed    atomicity only
Acquire    later operations observe released writes
Release    earlier writes become visible to an acquiring reader
AcqRel     acquire and release on one operation
SeqCst     strongest global ordering model
```

Correct lock-free algorithms depend on relationships among several operations,
not one ordering name in isolation. Use locks, channels, or established atomic
patterns unless the memory model has been designed and reviewed explicitly.

## Variance

Variance determines how lifetime or type subtyping passes through a generic
wrapper. It explains why some longer-lived references can be used where shorter
ones are required and why mutable references are more restrictive.

Most API code encounters variance through a compiler error. Study covariance,
contravariance, invariance, and `PhantomData` when implementing unsafe generic
containers or lifetime-sensitive abstractions.

## Layout

Rust's default representation does not promise a C-compatible field layout.
Representation attributes request specific properties:

```rust,ignore
#[repr(C)]
struct Header {
    kind: u16,
    length: u32,
}
```

`repr(C)` supports FFI layout. Other representations control enum integers,
transparency, alignment, or packing. Packed fields can be unaligned and must
not be borrowed through an invalid reference.

## FFI

Foreign function interfaces connect Rust to another language's ABI:

```rust,ignore
unsafe extern "C" {
    fn external_length(bytes: *const u8, length: usize) -> usize;
}
```

FFI requires agreement on calling convention, layout, ownership, allocation,
errors, unwinding, strings, and thread safety. Wrap raw declarations and expose
safe Rust types only after validating those contracts.

## Macros

Advanced macro work includes recursive token processing, hygiene, span-aware
diagnostics, derive input parsing, and generated generic bounds. Prefer
functions and ordinary generics when they can express the behavior; use macros
when syntax or repeated declarations are the actual input.

## Unsafe traits

An unsafe trait has invariants that other unsafe code may rely on. Marking the
trait unsafe does not make its methods unsafe to call; it makes each
implementation a safety obligation. `Send` and `Sync` are important examples.

## Recognition

```text
Pin / Unpin        stable-address contract
atomic ordering    cross-thread visibility contract
manual Future      executor polling and wake contract
unsafe             programmer-maintained safety contract
variance           generic lifetime subtyping contract
FFI                cross-language ABI and ownership contract
complex macros     compile-time syntax transformation
```

Being able to state the purpose and risk of each feature is enough until a real
implementation requires its detailed rules.
