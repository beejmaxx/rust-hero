# Collections

Rust's standard collections differ mainly in how values are located and
ordered:

| Need | Collection |
|---|---|
| indexed sequence | `Vec<T>` |
| queue or deque | `VecDeque<T>` |
| key to value lookup | `HashMap<K, V>` |
| sorted key to value lookup | `BTreeMap<K, V>` |
| unique values | `HashSet<T>` |
| sorted unique values | `BTreeSet<T>` |
| highest-priority value | `BinaryHeap<T>` |

All of these own their elements. Borrowing and iteration determine how code
accesses those elements.

## `HashMap`

`HashMap<K, V>` associates each unique key with one value. Insertion replaces
the previous value for the same key and returns it:

```rust
use std::collections::HashMap;

fn main() {
    let mut scores = HashMap::new();

    assert_eq!(scores.insert("Ada", 10), None);
    assert_eq!(scores.insert("Ada", 12), Some(10));
    scores.insert("Grace", 20);

    println!("{scores:?}");
}
```

`get` borrows a value and returns `Option<&V>` because the key may be absent:

```rust
use std::collections::HashMap;

fn main() {
    let scores = HashMap::from([("Ada", 12), ("Grace", 20)]);

    match scores.get("Ada") {
        Some(score) => println!("{score}"),
        None => println!("missing"),
    }
}
```

`get_mut` returns `Option<&mut V>`, and `remove` transfers the value out:

```rust
use std::collections::HashMap;

fn main() {
    let mut scores = HashMap::from([("Ada", 12), ("Grace", 20)]);

    if let Some(score) = scores.get_mut("Ada") {
        *score += 1;
    }

    let removed = scores.remove("Grace");
    println!("{scores:?} {removed:?}");
}
```

A map owns inserted keys and values. When its keys are `String`, lookup may
still use `&str`:

```rust
use std::collections::HashMap;

fn main() {
    let mut scores: HashMap<String, u32> = HashMap::new();
    scores.insert(String::from("Ada"), 10);

    println!("{:?}", scores.get("Ada"));
}
```

This works because `String` can be borrowed as `str`; lookup does not need to
allocate another `String`.

Hash map iteration order is unspecified:

```rust
use std::collections::HashMap;

fn main() {
    let scores = HashMap::from([("Ada", 10), ("Grace", 20)]);

    for (name, score) in &scores {
        println!("{name}: {score}");
    }
}
```

Keys normally implement `Eq` and `Hash`. Most standard scalar and string types
already do.

## Entries

The entry API performs one lookup and then handles the occupied or vacant
case. It is the usual way to update or insert a value:

```rust
use std::collections::HashMap;

fn main() {
    let text = "red blue red";
    let mut counts = HashMap::new();

    for word in text.split_whitespace() {
        let count = counts.entry(word).or_insert(0);
        *count += 1;
    }

    println!("{counts:?}");
}
```

`or_insert` returns `&mut V`, pointing either to the existing value or the new
one. Other common forms are:

```rust
use std::collections::HashMap;

fn main() {
    let mut labels = HashMap::from([("status", String::from("new"))]);

    labels
        .entry("status")
        .and_modify(|value| value.push_str("!"))
        .or_insert_with(|| String::from("unknown"));

    println!("{labels:?}");
}
```

`or_insert_with` computes its default only when the key is absent.

## `HashSet`

`HashSet<T>` stores each value at most once. It is implemented as a hash map
whose keys are the set's values.

```rust
use std::collections::HashSet;

fn main() {
    let mut tags = HashSet::new();

    assert!(tags.insert("rust"));
    assert!(!tags.insert("rust"));
    assert!(tags.contains("rust"));
    assert!(tags.remove("rust"));
}
```

Insertion returns whether the value was new. Sets also provide mathematical
operations:

```rust
use std::collections::HashSet;

fn main() {
    let left = HashSet::from([1, 2, 3]);
    let right = HashSet::from([3, 4]);

    let union: HashSet<_> = left.union(&right).copied().collect();
    let shared: HashSet<_> = left.intersection(&right).copied().collect();
    let only_left: HashSet<_> = left.difference(&right).copied().collect();

    println!("{union:?} {shared:?} {only_left:?}");
}
```

Like `HashMap`, `HashSet` has no stable iteration order and normally requires
`Eq + Hash`.

## Trees

`BTreeMap` and `BTreeSet` keep keys sorted. Their operations are generally
slower than hash lookup but support ordered traversal and ranges.

```rust
use std::collections::BTreeMap;

fn main() {
    let scores = BTreeMap::from([(3, "C"), (1, "A"), (2, "B")]);

    for (rank, grade) in &scores {
        println!("{rank}: {grade}");
    }

    let upper = scores.range(2..=3);
    println!("{:?}", upper.collect::<Vec<_>>());
}
```

Tree keys implement `Ord` instead of `Hash`. Use a tree when sorted order,
range queries, or deterministic traversal is part of the requirement; do not
choose one merely to make debug output stable.

## `VecDeque`

`VecDeque<T>` efficiently adds and removes values at both ends:

```rust
use std::collections::VecDeque;

fn main() {
    let mut jobs = VecDeque::new();
    jobs.push_back("compile");
    jobs.push_back("test");
    jobs.push_front("format");

    while let Some(job) = jobs.pop_front() {
        println!("{job}");
    }
}
```

`push_back` with `pop_front` forms a first-in, first-out queue. A `VecDeque`
uses a ring buffer, so its elements may occupy two separate slices. Use
`make_contiguous` only when an operation requires one slice.

## `BinaryHeap`

`BinaryHeap<T>` keeps the greatest value available at the top:

```rust
use std::collections::BinaryHeap;

fn main() {
    let mut priorities = BinaryHeap::from([3, 1, 5, 2]);

    assert_eq!(priorities.peek(), Some(&5));

    while let Some(priority) = priorities.pop() {
        println!("{priority}");
    }
}
```

`peek` borrows the greatest value; `pop` removes it. Iterating over a heap does
not produce sorted order.

Wrap values in `Reverse` to create a min-heap:

```rust
use std::cmp::Reverse;
use std::collections::BinaryHeap;

fn main() {
    let mut priorities = BinaryHeap::from([Reverse(3), Reverse(1), Reverse(5)]);
    assert_eq!(priorities.pop(), Some(Reverse(1)));
}
```

Heap elements implement `Ord`.

## Iteration

Collection iteration follows the same ownership rules as other values:

| Expression | Items | Collection afterward |
|---|---|---|
| `for item in &collection` | shared references | usable |
| `for item in &mut collection` | mutable references | usable |
| `for item in collection` | owned values | moved |

For maps, each item is a key-value pair. The exact types follow the same rule:

```text
&HashMap<K, V>      (&K, &V)
&mut HashMap<K, V>  (&K, &mut V)
HashMap<K, V>       (K, V)
```

Most collections also support `extend`, `retain`, and construction through
`collect`:

```rust
use std::collections::HashSet;

fn main() {
    let unique: HashSet<_> = [1, 2, 2, 3].into_iter().collect();
    println!("{unique:?}");
}
```

## Choosing

Choose by the operations the program needs:

- use `Vec<T>` for the default growable sequence;
- use `HashMap` or `HashSet` for fast lookup without ordering;
- use `BTreeMap` or `BTreeSet` when sorted traversal or ranges matter;
- use `VecDeque` when both ends are active;
- use `BinaryHeap` when repeatedly taking the highest-priority item.

Do not choose by habit or by the order values happened to print. Ordering,
uniqueness, lookup, and removal behavior are part of the data model.
