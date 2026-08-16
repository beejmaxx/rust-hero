# Rust Hero curriculum

## Reader promise

Rust Hero builds a working mental model for the Rust concepts that show up in
ordinary code. Each chapter teaches the reader to predict what code will do,
explain why the compiler accepts or rejects it, and choose an idiomatic design.

## Scope

- **Essential:** understand deeply and use without having to revisit the
  chapter.
- **Important:** use competently and explain the main tradeoffs.
- **Recognition:** explain the purpose and vocabulary without studying the
  implementation machinery yet.

The scope labels describe depth, not reading order. Chapters are ordered so
that each idea has the concepts it depends on.

## Part I: Values, ownership, and views

### 1. Ownership, moves, and borrowing — Essential

- Stack values, heap-owning values, and drop.
- Move versus copy.
- Shared and mutable references.
- The aliasing rule: many readers or one writer.
- Reading common borrow-checker errors.
- Outcome: trace who owns a value at every line.

### 2. `String` and `&str` — Essential

- Owned, growable UTF-8 versus a borrowed string slice.
- String literals and `'static`.
- Borrowing a `String` as `&str`.
- Why string indexing is not supported.
- Choosing parameters and return types.
- Outcome: explain when an allocation is and is not required.

### 3. `Vec<T>` and slices — Essential

- Owned contiguous storage versus a borrowed view.
- `&Vec<T>` versus `&[T]`.
- Mutation, growth, capacity, and reference invalidation.
- Arrays, vectors, and slices as one family.
- Outcome: choose the least restrictive function signature.

## Part II: Modeling valid programs

### 4. Structs, enums, and methods — Essential

- Product types and sum types.
- Associated functions and methods.
- Destructuring and exhaustive matches.
- Newtypes and representing invariants.
- Outcome: replace flags and magic values with meaningful types.

### 5. `Option`, `Result`, matching, and `?` — Essential

- Absence versus failure.
- `match`, `if let`, and `let else`.
- Combinators such as `map`, `and_then`, and `unwrap_or`.
- Early return with `?` and compatible error types.
- Why `unwrap` is sometimes useful and often the wrong contract.
- Outcome: write a small fallible pipeline without losing context.

### 6. Traits, generics, and bounds — Essential

- Shared behavior without inheritance.
- Generic functions and `where` clauses.
- Static dispatch, `impl Trait`, and `dyn Trait` at a practical level.
- Associated types versus generic parameters.
- Derive traits and common standard-library bounds.
- Outcome: read a signature as a list of capabilities.

## Part III: Transformation and borrowing over time

### 7. Iterators and closures — Essential

- Lazy iterator adapters and terminal consumers.
- `iter`, `iter_mut`, and `into_iter` as borrowing choices.
- Closure capture and the `Fn`, `FnMut`, and `FnOnce` ladder.
- Rewriting loops as pipelines without harming readability.
- Outcome: predict ownership through an iterator chain.

### 8. Lifetimes without ceremony — Essential

- Lifetimes describe relationships, not elapsed time.
- Elision and why most references need no annotation.
- Returning references and tying outputs to inputs.
- Lifetimes in structs.
- `'static` values versus `'static` bounds.
- Outcome: explain what a lifetime annotation promises.

## Part IV: Shared state and concurrency

### 9. `Box`, `Arc`, and `Mutex` — Important

- Heap ownership with `Box<T>`.
- Shared ownership with `Arc<T>`.
- Interior mutability and locking with `Mutex<T>`.
- Why `Arc<Mutex<T>>` appears so often—and when channels are clearer.
- Outcome: assemble the wrappers from the ownership requirement.

### 10. `Send` and `Sync` — Important

- Marker traits as thread-safety contracts.
- Moving a value to another thread versus sharing a reference.
- How composed types inherit or lose these properties.
- Outcome: reason about a compiler error without memorizing lists.

### 11. Threads and channels — Important

- Spawning and joining threads.
- The role of `move` closures.
- Message passing and channel ownership.
- Shared-state versus message-passing designs.
- Outcome: build a small worker and explain its shutdown behavior.

### 12. Async tasks and `.await` — Important

- Futures as lazy values.
- `.await` as suspension, not thread blocking.
- Tasks versus operating-system threads.
- Spawning, ownership, cancellation, and runtime boundaries.
- Outcome: explain what runs, what waits, and what must be `Send`.

## Part V: Designing code other people can use

### 13. Ownership is API design — Important

- Borrowed versus owned parameters.
- Slices and traits as flexible inputs.
- Returning owned values versus references.
- When cloning is the honest design.
- Outcome: explain the tradeoffs in a public function signature.

### 14. Errors and invariants — Important

- Error types for libraries and applications.
- Preserving sources and adding context.
- Parse, validate, then construct.
- Making invalid states difficult to represent.
- Outcome: design a small fallible API and its error surface.

### 15. Unit tests as executable explanations — Important

- `#[test]`, assertions, and test modules.
- Testing success, failure, edge cases, and invariants.
- What belongs in unit tests versus integration tests.
- Keeping examples runnable as the book evolves.
- Outcome: write tests that reveal behavior rather than syntax.

### 16. Putting the model together — Essential review

- One compact program using the core concepts together.
- Ownership tracing and signature reading.
- Common misconceptions and misleading shortcuts.
- A checklist for explaining a Rust design aloud.

## Appendix: recognition, not mastery

One concise chapter distinguishes:

- `Pin` and `Unpin`;
- atomic memory ordering;
- manual `Future` implementations;
- unsafe Rust and safety invariants;
- lifetime variance; and
- declarative and procedural macros.

For each topic, answer only four questions: What problem does it solve? Where
will a reader encounter it? What is the safe public-facing mental model? When
should they study it more deeply?

## Reusable chapter shape

Every main chapter should follow the same rhythm:

1. Open with one concrete question or broken program.
2. Ask the reader to predict the compiler result or runtime output.
3. Run the smallest complete example.
4. Build the mental model from the observation.
5. Contrast two plausible API or implementation choices.
6. Include one compiler-error clinic.
7. End with exercises only when they add useful practice.

Examples should compile independently. Prefer standard-library examples until
an external crate teaches an idea the standard library cannot show clearly.
