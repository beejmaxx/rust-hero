# Docs

Rust documentation exposes the type contracts needed to use unfamiliar APIs.
Read the signature first; examples confirm how that contract is applied.

## Signatures

Given a method such as:

```rust,ignore
pub fn get<Q>(&self, key: &Q) -> Option<&V>
where
    K: Borrow<Q>,
    Q: Hash + Eq + ?Sized,
```

read it mechanically:

```text
receiver     &self                 borrows the map
argument     &Q                    borrows a lookup key
return       Option<&V>            maybe borrows a stored value
constraint   K: Borrow<Q>          stored key can lend the lookup form
constraint   Q: Hash + Eq          lookup form supports hash comparison
```

Substitute known concrete types before reasoning about a call. For
`HashMap<String, u32>` queried with `&str`, `V = u32` and the successful return
is `&u32`.

## Sections

A standard rustdoc page commonly contains:

- the item declaration and documentation;
- examples and panics or errors;
- methods and associated constants;
- trait implementations;
- blanket implementations; and
- source links.

Trait implementation lists explain why a method or operator is available even
when it is not defined directly on the type.

Blanket implementations apply to every type satisfying a bound. For example,
an implementation for every `T: Iterator` becomes available once the concrete
type implements `Iterator`.

## Source

Use the `Source` link when documentation hides an important detail:

- exact wrapper types or associated types;
- which operation allocates;
- how a default method composes other methods; or
- which error is produced by a branch.

Source is an implementation, not a permanent API contract. Depend on documented
behavior unless implementation detail is intentionally relevant.

## Comments

Triple-slash comments document the following item:

```rust
/// Returns the sum of two values.
///
/// # Examples
///
/// ```
/// assert_eq!(add(20, 22), 42);
/// ```
pub fn add(left: i32, right: i32) -> i32 {
    left + right
}

fn main() {
    println!("{}", add(1, 2));
}
```

`//!` documents the containing module or crate. Put crate-level documentation
near the top of `lib.rs`.

Common headings include `Examples`, `Errors`, `Panics`, and `Safety`. Use them
only when the contract needs that information.

## Links

Rustdoc resolves item names in documentation links:

```rust,ignore
/// Parses a [`Request`] and returns a [`Response`].
///
/// Returns [`ParseError`] when the input is invalid.
pub fn handle(input: &str) -> Result<Response, ParseError> { /* ... */ }
```

Intra-doc links are checked when documentation builds, so renamed or missing
items can be caught automatically.

## Doctests

Rust code blocks in documentation are compiled and run by `cargo test`:

```rust,ignore
/// ```
/// use my_crate::double;
/// assert_eq!(double(21), 42);
/// ```
```

Use hidden lines beginning with `#` for setup needed by compilation but not by
the explanation. Mark examples `no_run` when they should compile but not
execute, `compile_fail` when rejection is the lesson, and `ignore` only when
the environment cannot support the example.

Doctests verify public usage, not private implementation. Keep them small and
focused on one contract.

## Building

Build documentation for the current package and its dependencies:

```sh
cargo doc --open
```

Use `--no-deps` to document only workspace packages. Private items are hidden
unless `--document-private-items` is supplied.

docs.rs builds documentation for published crates. Check its feature and target
menus: an item may be absent because it is gated behind a feature or operating
system.

## Searching

Search by type or trait when a method name is unknown. Useful questions include:

```text
What type do I have?
Which traits does it implement?
What type does this method return?
Does it borrow, mutate, or consume self?
Which feature enables this item?
```

Compiler hover, autocomplete, and “go to definition” answer API-location
questions quickly. The deeper task is still reading the discovered signature
and following its concrete types.

## Examples

Examples are evidence, not the complete contract. Before copying one, check:

1. receiver ownership;
2. argument and return types;
3. error and panic behavior;
4. feature requirements; and
5. whether omitted setup changes the lifetime or thread model.

Prefer the simplest documented API that expresses the needed behavior. Avoid
reimplementing a utility merely because its method name was unfamiliar.
