# Parallelism

Parallelism runs computation on multiple CPU cores at the same time. It is
useful when work is CPU-bound, divisible, and large enough to outweigh the cost
of scheduling and combining it.

```text
concurrency   several operations make progress during the same period
parallelism   several operations execute at the same instant
```

Async runtimes provide concurrency primarily for waiting operations. Rayon
provides data and task parallelism for computation.

## Rayon

Rayon manages a pool of worker threads and distributes work among them. Add it
as a dependency:

```toml
[dependencies]
rayon = "1"
```

Import its prelude to make parallel iterator methods available:

```rust,ignore
use rayon::prelude::*;

fn main() {
    let total: u64 = (1_u64..=1_000_000)
        .into_par_iter()
        .map(|number| number * number)
        .sum();

    println!("{total}");
}
```

Rayon divides the range into pieces, processes them on its worker pool, and
combines their partial sums.

## Parallel iterators

Parallel iteration follows the same ownership distinction as sequential
iteration:

| Method | Items | Source afterward |
|---|---|---|
| `par_iter()` | `&T` | usable |
| `par_iter_mut()` | `&mut T` | usable |
| `into_par_iter()` | `T` | moved |

```rust,ignore
use rayon::prelude::*;

fn normalize(values: &mut [f64], maximum: f64) {
    values.par_iter_mut().for_each(|value| {
        *value /= maximum;
    });
}
```

Rayon safely divides the mutable slice into disjoint regions. Each element has
only one mutable reference even though several threads operate concurrently.

Not every iterator pipeline benefits from parallelism. Short operations over
small inputs often run faster sequentially because parallel scheduling has a
cost.

## Reductions

A reduction combines many items into one result. Parallel reductions work best
when the operation is associative: grouping the work differently must preserve
its meaning.

```rust,ignore
use rayon::prelude::*;

let total = values
    .par_iter()
    .copied()
    .reduce(|| 0_u64, |left, right| left + right);
```

Rayon calls the identity function for partial computations and combines their
results in an unspecified grouping. Integer addition is associative when it
does not overflow. Floating-point addition may produce slightly different
rounding because regrouping changes intermediate results.

Avoid updating one shared accumulator through a mutex. Independent partial
results followed by a reduction usually provide less contention and simpler
ownership.

## Task splitting

`rayon::join` runs two closures that may execute in parallel and returns both
outputs:

```rust,ignore
fn sum(values: &[u64]) -> u64 {
    const MINIMUM: usize = 10_000;

    if values.len() <= MINIMUM {
        return values.iter().sum();
    }

    let middle = values.len() / 2;
    let (left, right) = values.split_at(middle);
    let (left_sum, right_sum) = rayon::join(
        || sum(left),
        || sum(right),
    );

    left_sum + right_sum
}
```

The threshold limits task overhead. Recursive splitting is useful for trees,
divide-and-conquer algorithms, and workloads that do not naturally form an
iterator.

## Captures

Parallel closures may run on different threads. Their captures must satisfy
the relevant `Send` and `Sync` requirements:

```text
shared capture &T     T must be Sync
moved capture T       T must be Send
```

These bounds are usually inferred. A compiler error mentioning `Send` or
`Sync` often points to one captured field that cannot cross or be shared across
threads.

Prefer immutable inputs and owned outputs. Shared mutation commonly introduces
locks, contention, and nondeterministic behavior.

## Thread pools

Rayon's global pool is sufficient for most programs. A custom pool can control
thread count or isolate a workload:

```rust,ignore
use rayon::ThreadPoolBuilder;

let pool = ThreadPoolBuilder::new()
    .num_threads(4)
    .build()?;

let total = pool.install(|| parallel_sum(&values));
```

More threads do not always mean more throughput. Physical cores, memory
bandwidth, cache locality, blocking, and competing workloads all impose limits.
Measure representative input before tuning the pool.

## Patterns

### Map and reduce

Transform independent items, then combine their outputs. This is the default
pattern for CPU-bound collections because it minimizes coordination.

```text
input chunks → parallel map → partial results → reduce → output
```

### Search

Parallel iterators provide methods such as `find_any` and `any` that may stop
after a match is found. Use `find_first` only when encounter order is part of
the result; preserving order can restrict available parallelism.

### Pipelines

For mixed workloads, separate stages by behavior:

```text
async input → bounded queue → CPU workers → async output
```

Bounding the queue controls memory. The CPU stage can use Rayon or a blocking
pool; the I/O stages can use an async runtime.

## Tokio and Rayon

Do not run sustained CPU work directly on a Tokio worker thread. Until that
computation returns, the worker cannot poll its other async tasks.

Use:

- Tokio tasks for asynchronous I/O and timers;
- `spawn_blocking` for isolated blocking or CPU-heavy calls from async code;
- Rayon for substantial data-parallel or divide-and-conquer computation.

Calling Rayon from async code still makes the calling task wait synchronously
for the parallel result. Move that wait away from the async worker when it is
large enough to delay other tasks.

## Choosing

| Work | Starting point |
|---|---|
| many network operations | Tokio tasks |
| limited external concurrency | Tokio semaphore |
| producer and consumer stages | bounded channel |
| one CPU-heavy call from async code | `spawn_blocking` |
| transform a large collection | Rayon parallel iterator |
| recursive CPU computation | `rayon::join` |
| a few long-running independent jobs | threads |

Parallelize only after identifying enough independent CPU work. If the program
mostly waits, async concurrency is the relevant tool; if it mostly computes,
measure a parallel implementation against the sequential one.
