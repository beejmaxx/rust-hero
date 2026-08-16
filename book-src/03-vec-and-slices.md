# Slices

A slice is a borrowed view into a contiguous sequence:

```text
&[T]      shared slice of T values
&mut [T]  mutable slice of T values
```

Slices do not own their elements. They point to elements owned by an array, a
`Vec<T>`, or another contiguous container.

## Arrays own a fixed number of values

An array stores a fixed number of elements of one type:

```rust
fn main() {
    let numbers: [i32; 4] = [10, 20, 30, 40];
    println!("{numbers:?}");
}
```

The length is part of the type:

```text
[i32; 4]  four i32 values
[i32; 5]  five i32 values and a different type
```

Arrays are useful when the length is fixed by the problem. Their elements are
stored inline as part of the array value.

## `Vec<T>` owns a growable sequence

A vector stores zero or more values of one type:

```rust
fn main() {
    let mut numbers = vec![10, 20, 30];
    numbers.push(40);

    println!("{numbers:?}");
}
```

`Vec<T>` is conceptually a pointer, a length, and a capacity. Its elements are
stored in a heap allocation.

```text
Vec<i32>                           heap
┌──────────────────────┐          ┌────┬────┬────┬────┐
│ pointer ──────────────┼─────────▶│ 10 │ 20 │ 30 │ 40 │
│ length: 4            │          └────┴────┴────┴────┘
│ capacity: 4          │
└──────────────────────┘
```

Length is the number of initialized elements. Capacity is the number of
elements the current allocation can hold before it must grow.

```rust
fn main() {
    let mut numbers = Vec::with_capacity(8);
    numbers.push(10);
    numbers.push(20);

    println!("length: {}", numbers.len());
    println!("capacity: {}", numbers.capacity());
}
```

Capacity may be greater than requested and can change as the vector grows. Do
not rely on one exact growth strategy.

## Borrow a sequence as a slice

An array or vector can lend all its elements as a slice:

```rust
fn sum(numbers: &[i32]) -> i32 {
    numbers.iter().sum()
}

fn main() {
    let array = [10, 20, 30];
    let vector = vec![40, 50, 60];

    println!("{}", sum(&array));
    println!("{}", sum(&vector));
}
```

The one `&[i32]` parameter accepts both containers. It only promises that the
function can read a contiguous sequence of `i32` values.

Prefer `&[T]` over `&Vec<T>` when a function only reads existing elements:

```rust,ignore
fn sum(values: &[i32])     // arrays, vectors, and slices
fn sum(values: &Vec<i32>)  // vectors only
```

The slice signature expresses fewer requirements and is therefore more
flexible.

## A slice stores a pointer and length

A shared slice is a fat pointer containing the start address and visible
length:

```rust
fn main() {
    let numbers = [10, 20, 30, 40, 50];
    let middle = &numbers[1..4];

    println!("{middle:?}");
}
```

```text
numbers: [10, 20, 30, 40, 50]
              └── middle ──┘

middle = pointer to 20 + length 3
```

Creating the slice does not copy `20`, `30`, or `40`.

Common range forms are:

```rust
fn main() {
    let values = [10, 20, 30, 40];

    println!("{:?}", &values[1..3]);
    println!("{:?}", &values[..2]);
    println!("{:?}", &values[2..]);
    println!("{:?}", &values[..]);
}
```

The start is inclusive and the end is exclusive. `1..3` contains indices 1
and 2.

## Indexing and safe access

Indexing returns an element but panics if the index is out of bounds:

```rust
fn main() {
    let values = [10, 20, 30];
    println!("{}", values[1]);
}
```

Use `.get()` when an index is not guaranteed to be valid:

```rust
fn main() {
    let values = [10, 20, 30];

    println!("{:?}", values.get(1));
    println!("{:?}", values.get(10));
}
```

The output is:

```text
Some(20)
None
```

`get` also accepts ranges:

```rust
fn main() {
    let values = [10, 20, 30];

    println!("{:?}", values.get(0..2));
    println!("{:?}", values.get(2..8));
}
```

Use indexing when an invalid position indicates a programming error. Use
`get` when absence is an expected possibility.

## Iterate without indexing

Most sequence processing does not need positions:

```rust
fn main() {
    let values = [10, 20, 30];

    for value in &values {
        println!("{value}");
    }
}
```

Iteration avoids bounds mistakes and expresses that every element receives the
same operation.

Use `.enumerate()` when the index is meaningful:

```rust
fn main() {
    let values = [10, 20, 30];

    for (index, value) in values.iter().enumerate() {
        println!("{index}: {value}");
    }
}
```

## Mutable slices change existing elements

A mutable slice grants exclusive access to a region:

```rust
fn double(values: &mut [i32]) {
    for value in values {
        *value *= 2;
    }
}

fn main() {
    let mut numbers = vec![10, 20, 30];

    double(&mut numbers);
    println!("{numbers:?}");
}
```

The function can change elements, but it cannot grow or shrink the sequence.
The slice does not own the allocation and has no capacity operation.

Use `&mut Vec<T>` only when the function needs vector-specific operations such
as `push`, `pop`, or `clear`:

```rust
fn add_default(values: &mut Vec<i32>) {
    if values.is_empty() {
        values.push(0);
    }
}

fn main() {
    let mut values = Vec::new();
    add_default(&mut values);
    println!("{values:?}");
}
```

## Split mutable slices safely

Rust normally prevents two active mutable references to the same value. Slice
methods can prove that two regions do not overlap:

```rust
fn main() {
    let mut values = [10, 20, 30, 40];
    let (left, right) = values.split_at_mut(2);

    left[0] = 100;
    right[0] = 300;

    println!("{values:?}");
}
```

`left` views indices `0..2`; `right` views indices `2..4`. Because those ranges
are disjoint, both mutable slices can exist at the same time.

Directly creating overlapping mutable slices is rejected:

```rust,compile_fail
fn main() {
    let mut values = [10, 20, 30];
    let first = &mut values[0];
    let second = &mut values[0];

    *first += 1;
    *second += 1;
}
```

## Windows and chunks

Slices provide iterators for common grouping operations. `.windows(n)` yields
overlapping slices:

```rust
fn main() {
    let values = [10, 20, 30, 40];

    for pair in values.windows(2) {
        println!("{pair:?}");
    }
}
```

The output is:

```text
[10, 20]
[20, 30]
[30, 40]
```

`.chunks(n)` yields non-overlapping slices:

```rust
fn main() {
    let values = [10, 20, 30, 40, 50];

    for group in values.chunks(2) {
        println!("{group:?}");
    }
}
```

The final chunk may be shorter than the requested size.

Other useful methods include `split`, `split_at`, `first`, `last`, `contains`,
`starts_with`, `sort`, and `binary_search`.

## Vector growth can move its allocation

When a vector exceeds its capacity, it may allocate a larger region and move
all elements into it. A reference into the old region would then be invalid.

Rust prevents growth while such a reference is still used:

```rust,compile_fail
fn main() {
    let mut values = vec![10, 20, 30];
    let first = &values[0];

    values.push(40);
    println!("{first}");
}
```

Use the reference before changing the vector, or store an index and look up the
element again afterward:

```rust
fn main() {
    let mut values = vec![10, 20, 30];
    let first_index = 0;

    values.push(40);
    println!("{}", values[first_index]);
}
```

An index describes a logical position rather than an address, so reallocation
does not invalidate it. Operations that insert, remove, or reorder elements can
still change what an index refers to.

## Returning a slice borrows from an input

A function can return part of an input slice:

```rust
fn first_two(values: &[i32]) -> &[i32] {
    let end = values.len().min(2);
    &values[..end]
}

fn main() {
    let values = vec![10, 20, 30];
    let first = first_two(&values);

    println!("{first:?}");
}
```

The returned slice does not own the elements. It remains tied to the input, so
it cannot outlive `values`. Rust's lifetime elision rules infer that
relationship from this signature.

## String slices use the same idea

`&str` is a slice of valid UTF-8 text. Like `&[T]`, it contains a pointer and a
length and does not own the viewed data.

The important difference is that a string slice must begin and end on UTF-8
character boundaries. An ordinary `[T]` slice can begin and end between any two
elements.

Choose the type by the operation:

```text
[T; N]    owns exactly N inline elements
Vec<T>    owns a growable sequence
&[T]      borrows elements for reading
&mut [T]  borrows elements for mutation
```

If a function only needs to inspect or modify existing elements, a slice is
usually its clearest parameter type.
