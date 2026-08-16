# Lifetimes

A lifetime is the region of code in which a reference remains valid. Rust
checks lifetimes to prevent references from outliving the values they borrow.

```rust
fn main() {
    let text = String::from("hello");
    let borrowed = &text;

    println!("{borrowed}");
}
```

`borrowed` is valid because `text` remains alive through the reference's final
use.

## Dangling references are rejected

A function cannot return a reference to its local value:

```rust,compile_fail
fn message() -> &str {
    let text = String::from("hello");
    &text
}
```

`text` is dropped when the function returns. A reference to its buffer would
point to released memory, so Rust rejects the function.

Return the owned value instead:

```rust
fn message() -> String {
    String::from("hello")
}

fn main() {
    let text = message();
    println!("{text}");
}
```

Ownership moves to the caller, so the value remains valid.

## Most lifetimes are inferred

This function contains references but needs no explicit lifetime syntax:

```rust
fn length(text: &str) -> usize {
    text.len()
}

fn main() {
    println!("{}", length("hello"));
}
```

The returned `usize` owns its value and does not borrow from `text`. There is no
output reference whose relationship needs to be written.

Rust also infers a simple input-to-output relationship:

```rust
fn first_word(text: &str) -> &str {
    text.split_whitespace().next().unwrap_or("")
}

fn main() {
    let text = String::from("hello world");
    let first = first_word(&text);

    println!("{first}");
}
```

The returned `&str` borrows from the input `&str`. Rust's lifetime elision rules
infer that relationship because there is one input reference.

## Annotations describe relationships

When several input references could supply the output, Rust needs an explicit
relationship:

```rust,compile_fail
fn longest(left: &str, right: &str) -> &str {
    if left.len() >= right.len() {
        left
    } else {
        right
    }
}
```

The return value might borrow from either argument. Add a named lifetime:

```rust
fn longest<'a>(left: &'a str, right: &'a str) -> &'a str {
    if left.len() >= right.len() {
        left
    } else {
        right
    }
}

fn main() {
    let first = String::from("short");
    let second = String::from("much longer");
    let result = longest(&first, &second);

    println!("{result}");
}
```

Read the signature as:

```text
the returned reference remains valid only while both possible inputs remain valid
```

`'a` is a name for the relationship. It does not extend either value's actual
lifetime.

## The shorter input limits the output

This fails because `result` may refer to `second`, which leaves scope too soon:

```rust,compile_fail
# fn longest<'a>(left: &'a str, right: &'a str) -> &'a str {
#     if left.len() >= right.len() { left } else { right }
# }
fn main() {
    let first = String::from("long text");
    let result;

    {
        let second = String::from("short");
        result = longest(&first, &second);
    }

    println!("{result}");
}
```

Even though `first` lives long enough, the signature permits `longest` to
return `second`. Rust therefore limits the result to the shorter overlapping
lifetime.

Use the result before `second` is dropped:

```rust
# fn longest<'a>(left: &'a str, right: &'a str) -> &'a str {
#     if left.len() >= right.len() { left } else { right }
# }
fn main() {
    let first = String::from("long text");

    {
        let second = String::from("short");
        let result = longest(&first, &second);
        println!("{result}");
    }
}
```

## Connect the output to only one input

Do not give references the same lifetime unless the output may borrow from both:

```rust
fn first<'a>(left: &'a str, _right: &str) -> &'a str {
    left
}

fn main() {
    let left = String::from("kept");
    let result;

    {
        let right = String::from("temporary");
        result = first(&left, &right);
    }

    println!("{result}");
}
```

The output is tied only to `left`, so `right` may be dropped earlier.

Precise annotations give callers more freedom.

## References in structs need lifetimes

A struct that stores a reference cannot outlive the borrowed value:

```rust
#[derive(Debug)]
struct Excerpt<'a> {
    text: &'a str,
}

fn main() {
    let document = String::from("first sentence. second sentence.");
    let first = document.split('.').next().unwrap_or("");
    let excerpt = Excerpt { text: first };

    println!("{excerpt:?}");
}
```

`Excerpt<'a>` means an `Excerpt` contains a reference valid for `'a`. The
excerpt cannot remain usable after `document` is dropped.

This fails:

```rust,compile_fail
#[derive(Debug)]
struct Excerpt<'a> {
    text: &'a str,
}

fn main() {
    let excerpt;

    {
        let document = String::from("temporary");
        excerpt = Excerpt { text: &document };
    }

    println!("{excerpt:?}");
}
```

Use an owned `String` field when the struct should be independent of its input.

## Implement methods on borrowing structs

Declare the lifetime on the `impl` block and use it on the type:

```rust
struct Excerpt<'a> {
    text: &'a str,
}

impl<'a> Excerpt<'a> {
    fn text(&self) -> &str {
        self.text
    }
}

fn main() {
    let document = String::from("hello");
    let excerpt = Excerpt { text: &document };

    println!("{}", excerpt.text());
}
```

The method's return lifetime is inferred from `&self` by the method elision
rule.

If the implementation does not need to name the stored lifetime, `'_` is a
concise placeholder:

```rust
# struct Excerpt<'a> { text: &'a str }
impl Excerpt<'_> {
    fn is_empty(&self) -> bool {
        self.text.is_empty()
    }
}
# fn main() {}
```

## Lifetime elision rules

Rust applies three main rules to function signatures:

1. Every input reference receives a lifetime.
2. If there is exactly one input lifetime, every elided output lifetime uses it.
3. For methods, an elided output lifetime uses the lifetime of `&self` or
   `&mut self`.

That is why these signatures need no annotations:

```rust,ignore
fn trim(text: &str) -> &str
fn bytes(text: &str) -> &[u8]
fn name(&self) -> &str
```

This one is ambiguous because it has two possible input lifetimes:

```rust,ignore
fn choose(left: &str, right: &str) -> &str
```

Elision only removes syntax. The references still have checked lifetimes.

## `'static` references

`&'static T` is a reference that can remain valid for the entire program:

```rust
fn greeting() -> &'static str {
    "hello"
}

fn main() {
    println!("{}", greeting());
}
```

String literals are embedded in the program, so they have static storage.

Do not add `'static` merely to satisfy an error. It is a strong requirement:

```rust,compile_fail
fn require_static(text: &'static str) {
    println!("{text}");
}

fn main() {
    let owned = String::from("hello");
    require_static(&owned);
}
```

The local `String` is not available for the entire program.

## A `'static` bound is different

`T: 'static` means the value contains no borrowed data shorter than the entire
program. It does not mean the value itself must live forever.

```rust
fn accept<T: 'static>(value: T) {
    drop(value);
}

fn main() {
    let text = String::from("hello");
    accept(text);
}
```

An owned `String` satisfies `'static` because it contains no non-static
references, even though this particular string is dropped inside `accept`.

A reference to a local value does not satisfy the bound:

```rust,compile_fail
fn accept<T: 'static>(value: T) {
    drop(value);
}

fn main() {
    let text = String::from("hello");
    accept(&text);
}
```

This distinction appears often in spawned threads and tasks, where work may
outlive the function that created it.

## Prefer ownership when borrowing adds complexity

This type borrows its name:

```rust
struct User<'a> {
    name: &'a str,
}
# fn main() {}
```

Every `User` is tied to storage owned elsewhere. That can avoid an allocation,
but it transfers a lifetime constraint to every caller.

An owned field is often simpler:

```rust
struct User {
    name: String,
}
# fn main() {}
```

Choose a reference when the type is truly a temporary view into existing data.
Choose ownership when the value should move freely, be stored independently,
or cross thread and task boundaries.

Lifetime annotations should express real borrowing relationships. They are not
a way to keep values alive, and adding more annotations cannot repair a
dangling reference.
