# Strings

Rust has two main string types:

```text
String  owns growable UTF-8 text
&str    borrows a view of UTF-8 text
```

Use `String` when code needs to own or change text. Use `&str` when code only
needs to read text owned somewhere else.

## String literals are `&str`

Text written directly in the source is a string literal:

```rust
fn main() {
    let message = "hello";
    println!("{message}");
}
```

The type of `message` is `&str`. The compiled program stores the text, and the
variable contains a borrowed view of it.

```rust
fn show_type(_: &str) {}

fn main() {
    let message = "hello";
    show_type(message);
}
```

String literals remain available for the entire program, so their full type is
often written `&'static str`. Most code can simply write `&str`; lifetime
elision fills in the relationship.

Not every `&str` is static. A string slice can also borrow from a local
`String` and remain valid only as long as that `String`.

## `String` owns its text

Create an owned string with `String::from`, `.to_string()`, or `.to_owned()`:

```rust
fn main() {
    let first = String::from("hello");
    let second = "hello".to_string();
    let third = "hello".to_owned();

    println!("{first} {second} {third}");
}
```

All three values have type `String` and own separate UTF-8 buffers.

An empty string can grow later:

```rust
fn main() {
    let mut message = String::new();
    message.push_str("hello");

    println!("{message}");
}
```

As covered in Memory, a `String` is conceptually a pointer, a length, and a
capacity. Its text bytes normally live in a heap allocation.

## `String` is built on `Vec<u8>`

The standard library implements `String` using a `Vec<u8>` internally. The
vector stores bytes, not `char` values:

```rust
fn main() {
    let text = String::from("Aé🦀");
    println!("{:?}", text.as_bytes());
}
```

The output is:

```text
[65, 195, 169, 240, 159, 166, 128]
```

The three Unicode scalar values require seven UTF-8 bytes. A Rust `char` is a
four-byte Unicode scalar value, so representing text as `Vec<char>` would have
different memory use and would not match UTF-8 files, network data, or string
literals.

Conceptually, the relationship looks like this:

```rust,ignore
struct String {
    bytes: Vec<u8>,
}
```

The real field is private. Code should rely on the public contract rather than
accessing the representation directly.

`String` adds one critical invariant to `Vec<u8>`:

```text
every byte in a String must form valid UTF-8
```

Safe `String` methods preserve that invariant. `push(char)` encodes the
character as UTF-8 before appending it. `push_str(&str)` is safe because every
`str` is already valid UTF-8.

Converting arbitrary bytes into text requires validation:

```rust
fn main() {
    let valid = vec![104, 101, 108, 108, 111];
    let invalid = vec![0xff, 0xfe];

    println!("{:?}", String::from_utf8(valid));
    println!("{:?}", String::from_utf8(invalid));
}
```

`String::from_utf8` returns `Result<String, FromUtf8Error>`. It reuses the
vector's allocation when the bytes are valid. Invalid bytes are returned in the
error instead of being placed in a `String`.

The reverse conversion consumes the string and returns its byte vector without
needing to copy the buffer:

```rust
fn main() {
    let text = String::from("hello");
    let bytes: Vec<u8> = text.into_bytes();

    println!("{bytes:?}");
}
```

The UTF-8 invariant explains several parts of the API:

- `.len()` reports bytes because the underlying sequence is bytes;
- indexing by one integer is not provided because a byte may be only part of a
  character;
- string slices must begin and end at UTF-8 boundaries;
- unrestricted safe mutation of the underlying `Vec<u8>` is not exposed,
  because it could create invalid text.

## Borrow a `String` as `&str`

A `String` can lend a view of its text:

```rust
fn print_text(text: &str) {
    println!("{text}");
}

fn main() {
    let owned = String::from("hello");

    print_text(&owned);
    print_text("world");

    println!("still owned: {owned}");
}
```

`print_text` accepts both a borrowed `String` and a string literal. Rust
coerces `&String` to `&str` at the call site.

This is why read-only parameters should usually use `&str` instead of
`&String`:

```rust,ignore
fn print_text(text: &str)     // accepts String data and other string slices
fn print_text(text: &String)  // unnecessarily requires a String
```

Both signatures borrow rather than take ownership, but `&str` is more
flexible.

## A string slice can view part of a string

Range syntax borrows a section of the text:

```rust
fn main() {
    let message = String::from("hello world");
    let hello = &message[0..5];
    let world = &message[6..11];

    println!("{hello} {world}");
}
```

Neither slice copies the text:

```text
message buffer: h e l l o   w o r l d
                └──hello─┘ └──world─┘
```

A `&str` records a pointer to the first visible byte and the number of visible
bytes.

The range forms work like other Rust ranges:

```rust
fn main() {
    let text = "hello";

    let first = &text[..2];
    let rest = &text[2..];
    let all = &text[..];

    println!("{first} {rest} {all}");
}
```

## Strings are UTF-8

`String` and `str` always contain valid UTF-8. One visible character may use
more than one byte:

```rust
fn main() {
    let text = "Aé🦀";

    println!("bytes: {}", text.len());
    println!("chars: {}", text.chars().count());
}
```

The output is:

```text
bytes: 7
chars: 3
```

`str::len` reports bytes, not Unicode characters. Here `A` uses one byte, `é`
uses two, and `🦀` uses four.

A Unicode `char` is a Unicode scalar value. A user-perceived character can
still contain multiple scalar values, such as a letter plus a combining mark.
Code that needs grapheme clusters should use a Unicode segmentation library.

## Strings cannot be indexed by one integer

This does not compile:

```rust,compile_fail
fn main() {
    let text = String::from("hello");
    let first = text[0];
    println!("{first}");
}
```

An index such as `0` would be ambiguous: should it select a byte, a Unicode
scalar value, or a displayed grapheme? Character lookup would also require
scanning from the beginning because UTF-8 characters have variable widths.

Choose the representation the operation actually needs:

```rust
fn main() {
    let text = "Aé🦀";

    let first_byte = text.as_bytes()[0];
    let first_char = text.chars().next();

    println!("byte: {first_byte}");
    println!("char: {first_char:?}");
}
```

## Slice only at UTF-8 boundaries

String ranges use byte positions, and both ends must fall on UTF-8 character
boundaries:

```rust
fn main() {
    let text = "éclair";
    let first = &text[0..2];

    println!("{first}");
}
```

`é` occupies bytes `0..2`, so this slice is valid. `&text[0..1]` would panic at
runtime because byte 1 is inside the encoding of `é`.

Use `.get()` when a range may come from outside the program:

```rust
fn main() {
    let text = "éclair";

    println!("{:?}", text.get(0..2));
    println!("{:?}", text.get(0..1));
}
```

The output is:

```text
Some("é")
None
```

`get` returns `None` for an out-of-bounds range or a range that splits a UTF-8
character.

## Iterate as bytes or characters

Use `.bytes()` when processing encoded bytes:

```rust
fn main() {
    for byte in "Rust".bytes() {
        println!("{byte}");
    }
}
```

Use `.chars()` when processing Unicode scalar values:

```rust
fn main() {
    for character in "Aé🦀".chars() {
        println!("{character}");
    }
}
```

Do not convert to characters merely to find byte positions required by another
API. Be explicit about whether the program works with UTF-8 bytes, scalar
values, or user-perceived characters.

## Mutating a `String`

The binding must be mutable before its owned buffer can change:

```rust
fn main() {
    let mut message = String::from("hello");

    message.push('!');
    message.push_str(" welcome");

    println!("{message}");
}
```

`push` appends one `char`. `push_str` appends a `&str`.

Other common operations include:

```rust
fn main() {
    let mut text = String::from("rust");

    text.insert(0, 'R');
    text.remove(1);
    text.truncate(4);

    println!("{text}");
}
```

These methods use byte indices and require valid character boundaries.

Appending may require the `String` to allocate a larger buffer. Any reference
into the old buffer would become invalid, so Rust prevents mutation while such
a reference is still in use:

```rust,compile_fail
fn main() {
    let mut message = String::from("hello");
    let first = &message[..1];

    message.push_str(" world");
    println!("{first}");
}
```

## Build formatted strings with `format!`

`format!` uses the same formatting syntax as `println!` but returns a `String`:

```rust
fn label(name: &str, level: u32) -> String {
    format!("{name} · level {level}")
}

fn main() {
    let text = label("Ferris", 3);
    println!("{text}");
}
```

It is often clearer than a chain of small `push_str` calls when combining
different formatted values.

For repeated appends, reserve capacity when the approximate final size is
known:

```rust
fn main() {
    let mut path = String::with_capacity(16);
    path.push_str("users/");
    path.push_str("ferris");

    println!("{path}");
}
```

Capacity is the number of bytes the current allocation can hold before it must
grow. Length is the number of bytes currently used.

## Converting between owned and borrowed text

Borrowing a `String` as `&str` does not allocate:

```rust
fn main() {
    let owned = String::from("hello");
    let borrowed: &str = owned.as_str();

    println!("{borrowed}");
}
```

Creating a `String` from `&str` allocates and copies the text:

```rust
fn main() {
    let borrowed = "hello";
    let owned = borrowed.to_owned();

    println!("{owned}");
}
```

Conversions involving `String` are common ownership boundaries. A parser can
borrow its input while an object that stores the text usually needs ownership.

## Choose parameters by what the function needs

Read-only text processing usually accepts `&str`:

```rust
fn is_blank(text: &str) -> bool {
    text.trim().is_empty()
}
```

Changing the caller's existing string uses `&mut String`:

```rust
fn normalize(text: &mut String) {
    text.make_ascii_lowercase();
    text.truncate(text.trim_end().len());
}

fn main() {
    let mut text = String::from("HELLO   ");
    normalize(&mut text);
    println!("{text}");
}
```

Storing or consuming the text uses `String`:

```rust
struct User {
    name: String,
}

impl User {
    fn new(name: String) -> Self {
        Self { name }
    }
}

fn main() {
    let name = String::from("Ferris");
    let user = User::new(name);

    println!("{}", user.name);
}
```

Returning generated text normally uses `String`. Returning `&str` means the
result must borrow from data that outlives the function call.
