# Flow

Rust controls execution with expressions: `if`, `match`, and `loop` can produce
values as well as choose which code runs.

## `if`

An `if` condition must be `bool`:

```rust
fn main() {
    let temperature = 18;

    if temperature < 20 {
        println!("cold");
    } else {
        println!("warm");
    }
}
```

Rust does not treat numbers, strings, or collections as truthy or falsey.

An `if` expression can select a value:

```rust
fn main() {
    let enabled = true;
    let status = if enabled { "ready" } else { "disabled" };

    println!("{status}");
}
```

Every possible branch must produce the same type:

```rust,compile_fail
fn main() {
    let enabled = true;
    let value = if enabled { 1 } else { "one" };

    println!("{value:?}");
}
```

There is no separate ternary operator; use an `if` expression.

## `match`

`match` compares a value against patterns and must cover every possibility:

```rust
fn describe(number: i32) -> &'static str {
    match number {
        0 => "zero",
        1 => "one",
        _ => "many",
    }
}

fn main() {
    println!("{}", describe(4));
}
```

The first matching arm runs. `_` matches any remaining value without binding
it. Arms use commas, especially when their bodies are expressions.

Arms may contain blocks and produce a common result type:

```rust
fn price(level: u8) -> u32 {
    match level {
        0 => 0,
        1 => 10,
        2 | 3 => 20,
        other => {
            println!("unknown level: {other}");
            100
        }
    }
}

fn main() {
    println!("{}", price(3));
}
```

Enums and Patterns develop destructuring, guards, bindings, and refutable
patterns.

## `loop`

`loop` repeats until control leaves it:

```rust
fn main() {
    let mut count = 0;

    loop {
        count += 1;

        if count == 3 {
            break;
        }
    }

    println!("{count}");
}
```

`break` exits the nearest loop. `continue` skips directly to its next
iteration.

A `loop` can return a value through `break`:

```rust
fn main() {
    let mut number = 1;

    let power = loop {
        number *= 2;

        if number >= 16 {
            break number;
        }
    };

    println!("{power}");
}
```

An unconditional `loop` with no reachable `break` never returns and has type
`!`.

## `while`

`while` repeats while a Boolean condition remains true:

```rust
fn main() {
    let mut number = 3;

    while number > 0 {
        println!("{number}");
        number -= 1;
    }
}
```

Use `while let` to repeat while a pattern continues to match:

```rust
fn main() {
    let mut values = vec![10, 20, 30];

    while let Some(value) = values.pop() {
        println!("{value}");
    }
}
```

`pop` returns `Some(value)` until the vector is empty, then `None` ends the
loop.

## `for`

`for` consumes anything implementing `IntoIterator`:

```rust
fn main() {
    for number in 1..=3 {
        println!("{number}");
    }
}
```

The expression after `in` determines item ownership:

```rust
fn main() {
    let mut values = vec![1, 2, 3];

    for value in &values {
        println!("{value}");
    }

    for value in &mut values {
        *value *= 2;
    }

    for value in values {
        println!("{value}");
    }
}
```

| Loop source | Item | Collection afterward |
|---|---|---|
| `&values` | shared reference | usable |
| `&mut values` | mutable reference | usable |
| `values` | owned value | moved |

Prefer `for` to manual indexing when the index itself is not needed.

## Ranges

`start..end` excludes `end`; `start..=end` includes it:

```rust
fn main() {
    let exclusive: Vec<_> = (1..4).collect();
    let inclusive: Vec<_> = (1..=4).collect();

    assert_eq!(exclusive, [1, 2, 3]);
    assert_eq!(inclusive, [1, 2, 3, 4]);
}
```

Open-ended ranges appear in slicing and pattern matching:

```rust
fn main() {
    let values = [10, 20, 30, 40];

    println!("{:?}", &values[..2]);
    println!("{:?}", &values[2..]);
}
```

## Labels

Labels direct `break` or `continue` to an outer loop:

```rust
fn main() {
    'rows: for row in 0..3 {
        for column in 0..3 {
            if row == 1 && column == 1 {
                break 'rows;
            }

            println!("{row},{column}");
        }
    }
}
```

A label begins with an apostrophe but is not a lifetime. Use one when nested
control flow cannot be expressed clearly with the nearest loop alone.

## Exits

Several constructs transfer control rather than producing an ordinary value:

| Construct | Effect |
|---|---|
| `return value` | leave the function |
| `break value` | leave a loop |
| `continue` | start the next loop iteration |
| `?` | return early on `None` or `Err` |
| `panic!` | unwind or abort |

`return`, `break`, and `continue` may be conditional. The `?` operator is
covered with `Option` and `Result`; panic behavior belongs with Errors.
