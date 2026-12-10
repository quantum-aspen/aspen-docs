# ASPEN-NET documentation

This site holds the guides for ASPEN-NET software and the API reference of
every ASPEN-NET Python library. For now it documents one small example
library, `hello_world`, which turns a name into a greeting. It stands in for
real ASPEN-NET code while the documentation setup is being built.

!!! note "Preview test"

    This note exists only on the pull request preview. It should not reach
    the live site.

<div class="grid cards" markdown>

- **Getting started**

    Install a library and greet someone in
    [Getting started](getting-started.md).

- **Guides**

    Task-focused walkthroughs, such as
    [greeting someone formally](guides/greet-formally.md).

- **Tutorials**

    Start with [your first greeting](tutorials/first-greeting.md).

- **API reference**

    Generated from the code of each library: [`hello_world`][hello_world].

</div>

## How the pieces fit

Each library lives in its own repository and documents itself in docstrings,
the comments written at the top of each module, class and function. This site
pulls every library at a release and renders its API reference, so one search
box covers the guides and the API pages alike.
