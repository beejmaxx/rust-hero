# Contributing

Contributions that make Rust Hero clearer, faster to read, or more accurate are
welcome.

New and revised chapters should follow [the chapter guidelines](AUTHORING.md).

## Set up the book

Install Rust and [mdBook](https://rust-lang.github.io/mdBook/), then clone the
repository and start the local server:

```sh
mdbook serve --open
```

The server rebuilds the book when Markdown or theme files change.

## Make a change

- Keep explanations direct and focused on practical understanding.
- Prefer one-word chapter titles when the meaning remains clear.
- Use small, independently compilable Rust examples.
- Do not frame material as interview preparation.
- Do not copy prose or examples from other books.
- Keep advanced internals out of introductory chapters unless they explain an
  observable behavior.

Before opening a pull request, run:

```sh
mdbook test
mdbook build
```

Describe what the change teaches and why it belongs at that point in the
reading order.

## Report a problem

Open an issue for technical inaccuracies, confusing explanations, broken
examples, navigation problems, or suggested topics. Include the chapter URL
and the smallest correction or example that demonstrates the issue.
