# Your first greeting

This tutorial writes a short script that greets a visitor, first plainly and
then formally. It assumes you have installed the library, as described in
[Getting started](../getting-started.md#install-the-library).

## Make a greeting

Create a file `visitor.py` and call [`greet`][hello_world.greet]:

```python
from hello_world import greet

greeting = greet("Ada", punctuation=".")
```

## Print the greeting

A [`Greeting`][hello_world.Greeting] prints as its words, so `print` needs no
extra step:

```python
print(greeting)  # Hello, Ada.
```

## Be formal

Swap in [`greet_formally`][hello_world.formal.greet_formally] when the visitor
deserves a title. The guide
[Greet someone formally](../guides/greet-formally.md#read-the-result)
explains what the result holds.

!!! note "Where the API pages come from"

    The pages under *API reference* (start at [`hello_world`](/api/hello_world/index.md))
    are generated from each library's docstrings when this site builds. To
    change them, edit the library's code, not this repository.
