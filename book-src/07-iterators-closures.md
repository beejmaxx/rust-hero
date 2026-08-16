# Iterators

An iterator produces a sequence of values one at a time. Iterators let Rust
process collections without manually tracking an index.

```rust
fn main() {
    let numbers = [10, 20, 30];

    for number in numbers {
        println!("{number}");
    }
}
```

The `for` loop uses iteration internally. Rust asks the array for an iterator
and repeatedly takes its next item until no items remain.

## The `Iterator` trait

The essential part of the standard trait is:

```rust,ignore
trait Iterator {
    type Item;

    fn next(&mut self) -> Option<Self::Item>;
}
```

Each iterator chooses one `Item` type. Calling `next` returns:

```text
Some(item)  another item is available
None        iteration is complete
```

```rust
fn main() {
    let mut numbers = [10, 20, 30].into_iter();

    println!("{:?}", numbers.next());
    println!("{:?}", numbers.next());
    println!("{:?}", numbers.next());
    println!("{:?}", numbers.next());
}
```

The output is:

```text
Some(10)
Some(20)
Some(30)
None
```

`next` takes `&mut self` because the iterator must remember its current
position.

## `iter`, `iter_mut`, and `into_iter`

The method used to begin iteration determines ownership of each item.

`.iter()` produces shared references:

```rust
fn main() {
    let names = vec![String::from("Ada"), String::from("Grace")];

    for name in names.iter() {
        println!("{name}");
    }

    println!("{names:?}");
}
```

Each item is `&String`, so the vector remains usable.

`.iter_mut()` produces mutable references:

```rust
fn main() {
    let mut names = vec![String::from("Ada"), String::from("Grace")];

    for name in names.iter_mut() {
        name.push('!');
    }

    println!("{names:?}");
}
```

Each item is `&mut String`. The iterator changes existing elements without
consuming the vector.

`.into_iter()` consumes the collection and produces owned items:

```rust
fn main() {
    let names = vec![String::from("Ada"), String::from("Grace")];

    for name in names.into_iter() {
        println!("{name}");
    }
}
```

Each item is `String`. The vector cannot be used afterward:

```rust,compile_fail
fn main() {
    let names = vec![String::from("Ada"), String::from("Grace")];

    for name in names.into_iter() {
        println!("{name}");
    }

    println!("{names:?}");
}
```

The three forms are ownership choices:

```text
iter()       &T       borrow for reading
iter_mut()   &mut T   borrow for mutation
into_iter()  T        consume and take ownership
```

## `for` chooses `IntoIterator`

These loops use the same three ownership modes more concisely:

```rust,ignore
for item in &collection       // shared items
for item in &mut collection   // mutable items
for item in collection        // owned items
```

They work because arrays, vectors, references to collections, and many other
types implement `IntoIterator`.

`IntoIterator` describes a value that can be converted into an iterator.
`Iterator` describes the stateful iterator after that conversion.

## Iterator adapters are lazy

Methods such as `map` and `filter` create new iterators. They do not process
items until something requests them:

```rust
fn main() {
    let doubled = [1, 2, 3].iter().map(|number| {
        println!("mapping {number}");
        number * 2
    });

    println!("iterator created");

    for number in doubled {
        println!("result {number}");
    }
}
```

`iterator created` appears before any `mapping` line. `map` describes future
work; the `for` loop drives the iterator.

Methods that return another iterator are called **adapters**. Methods that
drive iteration and produce a final value are often called **consumers**.

## Transform items with `map`

`map` applies a closure to every item:

```rust
fn main() {
    let doubled: Vec<i32> = [1, 2, 3]
        .into_iter()
        .map(|number| number * 2)
        .collect();

    println!("{doubled:?}");
}
```

The closure `|number| number * 2` is a small anonymous function. It receives
one item and returns the transformed item.

The types change through the pipeline:

```text
array values            i32
map result              i32
collected output        Vec<i32>
```

`map` can also change the item type:

```rust
fn main() {
    let labels: Vec<String> = [1, 2, 3]
        .into_iter()
        .map(|number| format!("item-{number}"))
        .collect();

    println!("{labels:?}");
}
```

## Keep selected items with `filter`

`filter` receives a reference to each item and keeps items for which its
closure returns `true`:

```rust
fn main() {
    let even: Vec<i32> = (1..=8)
        .filter(|number| number % 2 == 0)
        .collect();

    println!("{even:?}");
}
```

Ranges implement iteration, so `1..=8` produces the integers from 1 through 8.

Use `filter_map` when one operation both rejects some items and transforms the
rest:

```rust
fn main() {
    let numbers: Vec<i32> = ["10", "no", "30"]
        .into_iter()
        .filter_map(|text| text.parse::<i32>().ok())
        .collect();

    println!("{numbers:?}");
}
```

The closure returns `Option<i32>`. `Some(number)` becomes an output item;
`None` is skipped. Here the parsing errors are intentionally discarded.

## Flatten nested sequences

`flatten` removes one layer of iteration:

```rust
fn main() {
    let rows = vec![vec![1, 2], vec![3, 4]];
    let values: Vec<i32> = rows.into_iter().flatten().collect();

    println!("{values:?}");
}
```

`flat_map` transforms each item into an iterable value and flattens the result:

```rust
fn main() {
    let characters: Vec<char> = ["rust", "book"]
        .into_iter()
        .flat_map(str::chars)
        .collect();

    println!("{characters:?}");
}
```

## Attach positions with `enumerate`

`enumerate` changes each item into `(index, item)`:

```rust
fn main() {
    let names = ["Ada", "Grace", "Linus"];

    for (index, name) in names.iter().enumerate() {
        println!("{index}: {name}");
    }
}
```

The index begins at zero.

Use `zip` to combine two iterators position by position:

```rust
fn main() {
    let names = ["Ada", "Grace"];
    let scores = [95, 98];

    for (name, score) in names.iter().zip(scores.iter()) {
        println!("{name}: {score}");
    }
}
```

`zip` ends when either iterator ends.

## Stop or skip items

`take` limits the number of output items:

```rust
fn main() {
    let first_three: Vec<i32> = (1..).take(3).collect();
    println!("{first_three:?}");
}
```

The input range has no upper bound, but the pipeline terminates because `take`
stops after three items.

`skip` ignores a number of initial items:

```rust
fn main() {
    let values: Vec<i32> = (1..=5).skip(2).collect();
    println!("{values:?}");
}
```

Related adapters include `take_while`, `skip_while`, `step_by`, `chain`, and
`rev`.

## Collect into a container

`collect` builds a collection from iterator items. The target type must be
known:

```rust
fn main() {
    let vector: Vec<i32> = (1..=3).collect();
    let set: std::collections::HashSet<i32> = (1..=3).collect();

    println!("{vector:?}");
    println!("{set:?}");
}
```

An annotation or turbofish can specify the target:

```rust
fn main() {
    let values = (1..=3).collect::<Vec<_>>();
    println!("{values:?}");
}
```

The `_` lets Rust infer the element type while `Vec` fixes the container.

`String` can be collected from characters:

```rust
fn main() {
    let text: String = ['R', 'u', 's', 't'].into_iter().collect();
    println!("{text}");
}
```

## Reduce an iterator to one value

Common consumers include `sum`, `product`, `min`, and `max`:

```rust
fn main() {
    let sum: i32 = (1..=4).sum();
    let product: i32 = (1..=4).product();

    println!("sum: {sum}");
    println!("product: {product}");
}
```

`fold` carries an accumulator through every item:

```rust
fn main() {
    let text = ["fast", "safe", "clear"]
        .into_iter()
        .fold(String::new(), |mut output, word| {
            if !output.is_empty() {
                output.push_str(", ");
            }
            output.push_str(word);
            output
        });

    println!("{text}");
}
```

The first argument is the initial accumulator. The closure receives the
current accumulator and next item, then returns the next accumulator.

Prefer a more specific consumer such as `sum` when one exists. Use `fold` for
custom accumulation.

## Search without processing everything

Several consumers stop as soon as their answer is known:

```rust
fn main() {
    let values = [3, 7, 10, 12];

    println!("{}", values.iter().any(|value| *value % 2 == 0));
    println!("{}", values.iter().all(|value| *value > 0));
    println!("{:?}", values.iter().find(|value| **value > 8));
    println!("{:?}", values.iter().position(|value| *value == 10));
}
```

- `any` stops at the first `true`.
- `all` stops at the first `false`.
- `find` returns the first matching item.
- `position` returns the first matching index.

This short-circuiting matters for large or infinite iterators.

## Work with fallible items

Collecting `Result` items produces one `Result`:

```rust
use std::num::ParseIntError;

fn parse_all(values: &[&str]) -> Result<Vec<i32>, ParseIntError> {
    values.iter().map(|value| value.parse()).collect()
}

fn main() {
    println!("{:?}", parse_all(&["10", "20", "30"]));
    println!("{:?}", parse_all(&["10", "no", "30"]));
}
```

Iteration stops at the first error. If every item is `Ok`, `collect` returns a
vector containing all successful values.

## Return an iterator

A function can return `impl Iterator` without exposing the concrete adapter
type:

```rust
fn even_numbers(limit: i32) -> impl Iterator<Item = i32> {
    (0..limit).filter(|number| number % 2 == 0)
}

fn main() {
    let values: Vec<i32> = even_numbers(10).collect();
    println!("{values:?}");
}
```

The caller knows the item type and can use every `Iterator` method. The exact
type created by `Range::filter` remains private.

The returned iterator is lazy. Calling `even_numbers` does not allocate a
vector or process the range.

## Implement an iterator

A custom iterator needs state and a `next` implementation:

```rust
struct Countdown {
    current: u32,
}

impl Countdown {
    fn new(start: u32) -> Self {
        Self { current: start }
    }
}

impl Iterator for Countdown {
    type Item = u32;

    fn next(&mut self) -> Option<Self::Item> {
        if self.current == 0 {
            None
        } else {
            let value = self.current;
            self.current -= 1;
            Some(value)
        }
    }
}

fn main() {
    for number in Countdown::new(3) {
        println!("{number}");
    }
}
```

Implementing `next` provides all the trait's default adapters and consumers:

```rust
# struct Countdown { current: u32 }
# impl Countdown { fn new(start: u32) -> Self { Self { current: start } } }
# impl Iterator for Countdown {
#     type Item = u32;
#     fn next(&mut self) -> Option<u32> {
#         if self.current == 0 { None } else {
#             let value = self.current;
#             self.current -= 1;
#             Some(value)
#         }
#     }
# }
# fn main() {
let total: u32 = Countdown::new(3).sum();
println!("{total}");
# }
```

## Loops and iterators can mix

Iterator pipelines are not automatically clearer than loops. This direct loop
is easy to read:

```rust
fn first_long_name(names: &[String]) -> Option<&str> {
    for name in names {
        if name.len() > 5 {
            return Some(name);
        }
    }

    None
}
# fn main() {}
```

The iterator version is also concise:

```rust
fn first_long_name(names: &[String]) -> Option<&str> {
    names
        .iter()
        .find(|name| name.len() > 5)
        .map(String::as_str)
}
# fn main() {}
```

Choose the form that makes ownership and control flow easiest to understand.
Iterator adapters are especially effective for a linear sequence of
transformations. A loop can be clearer when the body has several branches,
side effects, or early exits.

Iterator chains are normally compiled into direct loops without allocating an
intermediate collection for each adapter. Laziness lets values flow through
the pipeline one at a time.
