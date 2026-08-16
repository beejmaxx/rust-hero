# Macros

Macros generate Rust code from Rust syntax. Many macros use a trailing `!`:

```rust
fn main() {
    println!("hello");
    let values = vec![10, 20, 30];
    assert_eq!(values.len(), 3);
}
```

Attributes such as `#[derive(Debug)]` can also invoke macros.

## Macros differ from functions

A function receives a fixed list of typed values:

```rust
fn add(left: i32, right: i32) -> i32 {
    left + right
}
# fn main() {}
```

A macro can accept variable syntax and generate different code shapes:

```rust
fn main() {
    println!("hello");
    println!("{}", 42);
    println!("{} + {} = {}", 2, 2, 4);
}
```

`println!` accepts a format string followed by any number of arguments. It
checks the format syntax during compilation and expands into formatting code.

Prefer a function when ordinary typed parameters can express the operation.
Use a macro when code generation or syntax-level flexibility is required.

## Common standard macros

These macros appear frequently:

```text
println!       print formatted output with a newline
format!        create a formatted String
vec!           construct a Vec
assert!        require a boolean in tests
assert_eq!     require two values to be equal
matches!       test whether a value matches a pattern
panic!         stop execution with an unrecoverable error
todo!          mark unfinished code
unreachable!   mark a path that should be impossible
```

```rust
fn main() {
    let values = vec![10, 20, 30];
    assert!(values.contains(&20));
    assert_eq!(values.len(), 3);
    assert!(matches!(values.first(), Some(10)));
}
```

Macros still obey ownership and borrowing rules in the code they generate.

## Derive macros

`#[derive(...)]` generates trait implementations for a struct or enum:

```rust
#[derive(Debug, Clone, PartialEq)]
struct User {
    name: String,
    level: u32,
}

fn main() {
    let user = User {
        name: String::from("Ferris"),
        level: 3,
    };

    let cloned = user.clone();

    println!("{user:?}");
    println!("{}", user == cloned);
}
```

Each requested trait adds a capability:

```text
Debug      {:?} diagnostic formatting
Clone      explicit .clone()
Copy       implicit copying instead of moves
PartialEq  == and !=
Eq         fully reflexive equality
Default    a default value
Hash       hashing for HashMap and HashSet keys
```

Deriving a trait works only when the relevant fields implement it. A struct
containing a non-`Clone` field cannot derive `Clone`.

Derived behavior follows the fields. For example, derived `PartialEq` compares
corresponding fields, and derived `Clone` clones every field.

## Attributes configure code

Attributes use `#[...]` syntax:

```rust
#[derive(Debug)]
struct User {
    name: String,
}

#[test]
fn addition_works() {
    assert_eq!(2 + 2, 4);
}

# fn main() {}
```

Not every attribute is a macro. Attributes are a general mechanism for
attaching instructions or metadata to items. Some, including custom derives
and attribute procedural macros, execute macro code.

Common built-in attributes include:

```text
#[test]             mark a test function
#[cfg(...)]         compile conditionally
#[allow(...)]       adjust a lint
#[must_use]         warn when a result is ignored
```

## Declarative macros

Declarative macros match syntax patterns and substitute captured fragments:

```rust
macro_rules! repeat_twice {
    ($expression:expr) => {{
        $expression;
        $expression;
    }};
}

fn main() {
    repeat_twice!(println!("hello"));
}
```

`$expression:expr` captures one Rust expression. The expansion repeats it.

Macros operate on syntax, so the expression appears twice in the generated
code and is evaluated twice. Avoid hiding surprising evaluation or ownership
behavior inside a macro.

Most application code uses existing declarative macros more often than it
writes new ones.

## Procedural macros

Procedural macros are Rust functions that receive and produce token streams.
They live in a dedicated procedural-macro crate.

There are three main forms:

```text
#[derive(MyTrait)]   derive macro
#[my_attribute]     attribute macro
my_macro!(...)      function-like macro
```

Libraries commonly use procedural macros to generate serialization,
command-line parsing, database mappings, and framework integration.

For example, Serde provides derive macros:

```rust,ignore
use serde::{Deserialize, Serialize};

#[derive(Deserialize, Serialize)]
struct User {
    name: String,
}
```

The generated implementations remain ordinary Rust trait implementations from
the caller's perspective.

## Expansion happens during compilation

Macros run before the generated code is type-checked. Compiler errors may refer
to the invocation, the expanded code, or a trait bound required by generated
code.

Useful tools include:

```text
cargo expand      show expanded Rust code when the tool is installed
rust-analyzer     inspect generated implementations and errors
cargo check       type-check the crate without producing a final binary
```

You normally do not need to read a complete expansion. Inspect it when a macro
hides the type, ownership operation, or generated API responsible for an error.

## Keep macros visible

Macros are useful, but generated behavior should remain understandable from
the call site. Prefer:

- names that indicate what code is generated;
- documented generated methods and trait implementations;
- compiler errors that point back to the invocation;
- functions for ordinary runtime behavior;
- derives for standard trait behavior that matches the fields.

Writing complex macros, parsing token streams, and macro hygiene are advanced
topics. Recognizing macro forms and understanding their generated public
behavior is enough for most Rust application code.
