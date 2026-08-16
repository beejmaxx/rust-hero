# Arrays

An array owns a fixed number of values of one type:

```rust
fn main() {
    let scores: [i32; 4] = [80, 90, 85, 95];
    println!("{scores:?}");
}
```

The type `[i32; 4]` contains both the element type and length:

```text
[T; N]
 │  │
 │  └─ number of elements
 └──── element type
```

`[i32; 4]` and `[i32; 5]` are different types.

## Create an array

List every element when they differ:

```rust
fn main() {
    let values = [10, 20, 30, 40];
    println!("{values:?}");
}
```

Use `[value; length]` to repeat one value:

```rust
fn main() {
    let zeros = [0; 8];
    println!("{zeros:?}");
}
```

The repeated expression must be `Copy` or a constant value. For non-`Copy`
values, use `std::array::from_fn`:

```rust
fn main() {
    let labels: [String; 3] = std::array::from_fn(|index| {
        format!("item-{index}")
    });

    println!("{labels:?}");
}
```

The closure runs once for each index.

## Arrays store elements inline

An array contains its elements directly as part of its value:

```text
scores: [80, 90, 85, 95]
        ┌────┬────┬────┬────┐
        │ 80 │ 90 │ 85 │ 95 │
        └────┴────┴────┴────┘
```

An array does not need a separate heap allocation merely because it contains
several elements. Where the array value itself lives depends on its owner: a
local array may be in a stack frame, while an array inside a `Box` is on the
heap.

The array's size is known at compile time:

```rust
fn main() {
    println!("{}", std::mem::size_of::<[u8; 8]>());
    println!("{}", std::mem::size_of::<[u32; 8]>());
}
```

The first array occupies 8 bytes. The second normally occupies 32 bytes because
each `u32` occupies 4 bytes.

## Read elements

Indexing begins at zero:

```rust
fn main() {
    let colors = ["red", "green", "blue"];

    println!("{}", colors[0]);
    println!("{}", colors[2]);
}
```

An out-of-bounds index panics at runtime when it cannot be rejected during
compilation. Use `get` when an invalid index is expected:

```rust
fn main() {
    let colors = ["red", "green", "blue"];

    println!("{:?}", colors.get(1));
    println!("{:?}", colors.get(10));
}
```

`get` returns `Option<&T>`:

```text
valid index    Some(&value)
invalid index  None
```

## Change elements

The array binding must be mutable:

```rust
fn main() {
    let mut scores = [80, 90, 85];
    scores[0] = 100;

    println!("{scores:?}");
}
```

Mutation can replace elements, but it cannot change the array's length.
Arrays have no `push` or `pop` method.

Use `get_mut` for checked mutable access:

```rust
fn main() {
    let mut scores = [80, 90, 85];

    if let Some(score) = scores.get_mut(1) {
        *score += 5;
    }

    println!("{scores:?}");
}
```

## Iterate by reference or by value

Borrow the array to keep it usable:

```rust
fn main() {
    let names = [String::from("Ada"), String::from("Grace")];

    for name in &names {
        println!("{name}");
    }

    println!("{names:?}");
}
```

Iterating by value consumes non-`Copy` elements and therefore consumes the
array:

```rust,compile_fail
fn main() {
    let names = [String::from("Ada"), String::from("Grace")];

    for name in names {
        println!("{name}");
    }

    println!("{names:?}");
}
```

For an array of `Copy` elements, iteration copies each element:

```rust
fn main() {
    let numbers = [10, 20, 30];

    for number in numbers {
        println!("{number}");
    }

    println!("{numbers:?}");
}
```

## Borrow an array as a slice

Functions usually accept `&[T]` rather than one array length:

```rust
fn sum(values: &[i32]) -> i32 {
    values.iter().sum()
}

fn main() {
    let short = [10, 20];
    let long = [10, 20, 30, 40];

    println!("{}", sum(&short));
    println!("{}", sum(&long));
}
```

Both arrays coerce to an `&[i32]`. The slice records the data address and the
length selected at runtime.

Use an array parameter when the exact length is part of the contract:

```rust
fn rgb_hex(color: [u8; 3]) -> String {
    format!("#{:02x}{:02x}{:02x}", color[0], color[1], color[2])
}

fn main() {
    println!("{}", rgb_hex([32, 128, 255]));
}
```

The compiler prevents passing two or four components.

## Destructure an array

A pattern can name each position:

```rust
fn main() {
    let coordinates = [10, 20, 30];
    let [x, y, z] = coordinates;

    println!("x={x}, y={y}, z={z}");
}
```

Use `..` to ignore a middle region:

```rust
fn main() {
    let values = [10, 20, 30, 40, 50];
    let [first, .., last] = values;

    println!("{first} {last}");
}
```

The compiler knows the array length, so it can verify that the pattern fits.

## Transform every element with `map`

Array `map` consumes an array and produces another array of the same length:

```rust
fn main() {
    let numbers = [1, 2, 3];
    let labels = numbers.map(|number| format!("item-{number}"));

    println!("{labels:?}");
}
```

The input is `[i32; 3]`; the output is `[String; 3]`.

## Use const generics for any length

A const generic parameter allows a function to preserve an array's length:

```rust
fn double<const N: usize>(mut values: [i32; N]) -> [i32; N] {
    for value in &mut values {
        *value *= 2;
    }
    values
}

fn main() {
    println!("{:?}", double([1, 2]));
    println!("{:?}", double([1, 2, 3, 4]));
}
```

`N` is a compile-time `usize`. Each call returns an array with the same length
as its input.

Use const generics only when the length must remain in the type. A slice is
simpler when the function merely processes any number of elements.

## Choose arrays, vectors, or slices

```text
[T; N]    owns exactly N inline elements
Vec<T>    owns a sequence that can grow or shrink
&[T]      borrows a read-only sequence of any length
&mut [T]  borrows a mutable sequence of any length
```

Arrays are a good fit for coordinates, fixed protocol fields, lookup tables,
small buffers, and other values whose length is inherently fixed.
