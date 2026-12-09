# Getting started

`hello_world` turns a name into a greeting. It is an example library: it has
no real use, and it exists so the documentation site has something small to
publish.

## Install the library

The library is not on a package index. Install it from its repository with
[uv](https://docs.astral.sh/uv/), a Python package manager:

```sh
uv add "example-hello-world @ git+https://github.com/quantum-aspen/example-hello-world"
```

## Greet someone

Call [`greet`][hello_world.greet] with a name. It returns a
[`Greeting`][hello_world.Greeting], which holds the person's name and the
words of the greeting:

```python
from hello_world import greet

greeting = greet("Ada")
print(greeting.text)  # Hello, Ada!
```

A greeting cannot be changed after it is created, so it is safe to pass
around.

## Next

- [Greet someone formally](guides/greet-formally.md), with a title.
- Follow the tutorial, [Your first greeting](tutorials/first-greeting.md).
