# Rust Hero

Rust Hero is a fast, practical guide to the Rust concepts that appear
constantly in real programs.

Read it online at **https://beejmaxx.github.io/rust-hero/**.

## Read locally

Install [mdBook](https://rust-lang.github.io/mdBook/), then run:

```sh
mdbook serve --open
```

The server rebuilds the book whenever its source changes.

## Validate the book

```sh
mdbook test
mdbook build
```

`mdbook test` compiles the Rust examples. `mdbook build` renders the site into
the ignored `book/` directory.

## Structure

- [`book-src/SUMMARY.md`](book-src/SUMMARY.md) controls the reading order.
- [`book-src/`](book-src/) contains the chapters.
- [`theme/guidebook.css`](theme/guidebook.css) contains the small visual layer
  added to mdBook.
- [`OUTLINE.md`](OUTLINE.md) records the curriculum and planned coverage.

## Contributing

Corrections and focused teaching improvements are welcome. See
[`CONTRIBUTING.md`](CONTRIBUTING.md) before opening an issue or pull request.

## License

Rust Hero is available under the [MIT License](LICENSE).
