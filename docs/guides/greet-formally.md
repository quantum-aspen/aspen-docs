# Greet someone formally

A plain greeting says "Hello, Ada!". For a letter or an introduction, you may
want "Good day, Dr. Ada." instead.

## Choose the formal function

[`greet_formally`][hello_world.formal.greet_formally] takes the same name as
[`greet`][hello_world.greet], plus a title to put before it:

```python
from hello_world.formal import greet_formally

greeting = greet_formally("Ada", title="Prof.")
```

The full signature is on the
[`formal` reference page](../api/hello_world/formal.md#hello_world.formal.greet_formally).

## Read the result

Both functions return a [`Greeting`][hello_world.Greeting]. Its
[`text`][hello_world.greeting.Greeting.text] holds the words, and its
[`recipient`][hello_world.greeting.Greeting.recipient] holds the name
without the title:

```python
print(greeting.text)       # Good day, Prof. Ada.
print(greeting.recipient)  # Ada
```

## Next

Put a greeting to use in the tutorial: see
[Your first greeting](../tutorials/first-greeting.md#print-the-greeting).
