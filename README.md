# aspen-docs

The ASPEN-NET documentation site: hand-written guides, plus the API reference
of every ASPEN-NET Python library, generated from each library's source code.
An API reference is the set of pages that list a library's modules, classes
and functions, with their signatures and the docstrings (the comments written
at the top of each module, class and function).

The site is built with [Zensical](https://zensical.org/), a static site
generator, and served by Cloudflare Workers as plain static files. Every pull
request gets its own preview address.

## How the repositories fit together

| Repository | What it holds |
| --- | --- |
| `aspen-docs` (this one) | The guides in `docs/`, the site configuration (`zensical.toml`), the theme (`overrides/`), the shared GitHub workflows, and one git submodule per library under `libs/python/`. |
| `example-hello-world` | An example Python package, `hello_world`, documented with Google-style docstrings. It stands in for real ASPEN-NET code. |
| `example-hello-friends` | A second example package, `hello_friends`, which uses `hello_world`'s `Greeting` type. It exists to show links from one library's API pages into another's. |

A git submodule is a pointer, stored in this repository, to an exact commit of
another repository. Each library's submodule should point at one of its
release tags, so the site documents released code.

A page gets from a library to the site in five steps:

1. A library author changes docstrings and opens a pull request in the
   library.
2. The library's workflow builds the whole site with the pull request's code
   and publishes a preview. A broken reference, or a rename that breaks a
   guide, fails the pull request here.
3. The library publishes a release, and its workflow notifies this repository.
4. This repository opens a pull request that moves the library's submodule to
   the new release tag. That pull request builds, checks and previews the
   site.
5. A person reviews the preview and merges the pull request, which publishes
   the site. These pull requests are never merged automatically.

## Tools and tasks

[mise](https://mise.jdx.dev/) installs the tools this repository needs, at the
versions pinned in `mise.toml`, and runs its tasks. Python packages are pinned
in `pyproject.toml` and `uv.lock` (installed by uv), and `wrangler`,
Cloudflare's command-line tool, in `package.json` and `pnpm-lock.yaml`. The
GitHub workflows call the same tasks a person runs, so a change to how the
site builds is made in one place.

To start, run `mise install` once in a fresh clone.

| Task | What it does |
| --- | --- |
| `mise run dev` | Serves the site at `http://localhost:8000/` and rebuilds it as pages change. |
| `mise run build` | The strict build into `site/`. It fails on any broken link to a page or an anchor, a missing image, or an API reference that does not resolve. |
| `mise run check-links` | Checks every link, anchor and image in `site/` with lychee, a link checker. Full addresses into the site itself (those starting with `site_url`) are checked against `site/`; links to other sites are skipped. |
| `mise run check` | `build`, then `check-links`: what every pull request runs. |
| `mise run serve-built` | Builds, then serves `site/` through `wrangler dev` at `http://127.0.0.1:8787/`, the way Cloudflare serves it, including the 404 page. |
| `mise run dev-with <path>` | Serves the site with a local checkout of one library in place of its pinned release, so an author sees unreleased docstrings. The library does not have to be on the site yet. The working tree is left unchanged when it stops. |
| `mise run deploy` | Uploads `site/` as the live site. |
| `mise run preview <name>` | Uploads `site/` as the preview `<name>` and prints its address. |
| `mise run preview-delete <name>` | Deletes the preview `<name>`. |
| `mise run add-library <repository>` | Adds a library to the site (see the next section). |

`DOCS_PORT` sets the port for `dev`, `dev-with` and `serve-built`, for
example `DOCS_PORT=8001 mise run dev`.

`deploy`, `preview` and `preview-delete` need `CLOUDFLARE_API_TOKEN` and
`CLOUDFLARE_ACCOUNT_ID` in the environment. The workflows call them; a person
should only need them if a workflow is broken.

`scripts/planted.sh all` checks the checks: it plants six known errors one at
a time (a broken relative link, a broken anchor, a bad object reference, a
missing image, a broken full address into the site that only lychee catches,
and a rename in `hello_world` that breaks a guide), confirms that each one
fails `mise run check`, and restores the files.

## How a library joins the site

A library can join if it follows the shared conventions: one package under
`src/<package>/`, Google-style docstrings, and release tags named `vX.Y.Z`.

The site reads a docstring's `Returns:` or `Yields:` section as one
description, set by `returns_multiple_items = false` in `zensical.toml`, so a
description may wrap onto unindented lines. A function that returns several
values should describe them as a list inside that one description:

```python
    Returns:
        The two parts of the greeting, in order:

        - the salutation, such as `"Hello"`;
        - the name, such as `"Ada"`.
```

Google's other form, one `name: description` line per value, renders as a
single run-on row here.

1. The library adds a short workflow, `.github/workflows/docs.yml`, that calls
   this repository's `python-library.yml` (the comment at the top of that file
   shows the whole file). From then on its pull requests build and preview the
   whole site with its pages in it, even before it is added here.
2. Its first release notifies this repository, which runs
   `mise run add-library <repository> --tag <release tag>` and opens a pull
   request that adds the library ("feat: add <repository> (<release tag>)").
   A person reviews that pull request's preview and merges it; that merge is
   where someone decides the library belongs on the site.

`add-library` can also be run by hand. It finds the package in `src/`, adds
the submodule under `libs/python/<repository>` at the library's latest
release tag (or `--tag vX.Y.Z`), and adds the package to the two lists in
`zensical.toml`: the `modules` of the plugin that creates the API pages, and
the `paths` of the plugin that reads the docstrings. It refuses repositories
outside the quantum-aspen organization. The changes are staged for you to
commit.

A new library appears at the end of the "API reference" section of the
sidebar. To put it in a category, add its package name under one in
`docs/api/.nav.yml`. Removing or renaming a library needs a matching edit of
that file, because the strict build fails on a name it lists that does not
exist.

Rust crates are documented on docs.rs, which builds the documentation of every
crate published to crates.io. Such a crate should get a link in
`docs/api/.nav.yml` (the file has an example) and nothing else.

## Writing guides

Links should point at source files, not at addresses, because the strict
build checks source-file links and lychee only sees addresses after the
build:

- Link to another page by its relative `.md` path:
  `[Getting started](../getting-started.md#install-the-library)`.
- Link to an API object by its Python name:
  ``[`greet`][hello_world.greet]``.
- A link from the site root to a generated API page is fine for deep
  targets: `[hello_world](/api/hello_world/index.md)`.
- Never write the site's own address into a page. It is set once, as
  `site_url` in `zensical.toml`.

## Secrets and variables

The workflows read three organization secrets and one organization variable.
Each is set once for the quantum-aspen organization, with access for all
repositories rather than a selected list, so a new library repository gets
them without anyone editing which repositories may use them.

| Name | Kind | What it is |
| --- | --- | --- |
| `CLOUDFLARE_API_TOKEN` | Organization secret | A Cloudflare API token that can edit Workers in the account that runs the site. |
| `CLOUDFLARE_ACCOUNT_ID` | Organization secret | That Cloudflare account's ID. It is not written in `wrangler.jsonc`. |
| `DOCS_APP_CLIENT_ID` | Organization variable | The client ID (not the numeric App ID) of the documentation GitHub App (see the next section). The workflows pass the client ID because `actions/create-github-app-token`, the action that makes the App's tokens, has deprecated its App ID input. |
| `DOCS_APP_PRIVATE_KEY` | Organization secret | The App's private key. |

Every repository in the organization can read these, which is safe because
of three limits:

- The Cloudflare API token can edit Workers and nothing else, and only in the
  one Cloudflare account that runs the site. That account, currently one
  named aspen-net, holds only the documentation site.
- The GitHub App is installed on `aspen-docs` only, so its tokens can act on
  no other repository.
- `main` in `aspen-docs` should have branch protection that requires a review
  before a merge, so that a token made from the App's key cannot change the
  live site on its own. It is not turned on yet.

Pull requests from forks get no secrets. Their builds and checks still run;
only the preview is skipped.

## The GitHub App

A GitHub App is an account that workflows can act as, with its own
permissions, through short-lived tokens made from its private key. Two steps
use a token from the organization's documentation App, `aspen-docs-bot`,
because the token that GitHub gives every workflow run cannot do them:

- A library's release notifies `aspen-docs` (the `notify-release` job in
  `python-library.yml`). The default token can act only on the repository
  whose workflow is running, so it cannot reach `aspen-docs`.
- `aspen-docs` then opens the pull request that moves or adds the library
  (the `library-released` job in `docs.yml`). A pull request opened with the
  default token starts no workflows, so it would get no build, checks or
  preview.

The App needs read and write access to two repository permissions: Contents,
to receive the release notice and push the pull request's branch, and Pull
requests, to open the pull request. It is installed on `aspen-docs` only, and
its pull requests appear as opened by `aspen-docs-bot`.

The App's private key is kept only in the organization secret
`DOCS_APP_PRIVATE_KEY`. GitHub can generate a new key at any time, so no other
copy is needed. To replace the key:

1. In the organization's settings, open Developer settings, then GitHub Apps,
   and click Edit next to `aspen-docs-bot`. Generate a new private key there;
   GitHub downloads it as a `.pem` file.
2. Store it in the secret, keeping its access for all repositories:
   `gh secret set DOCS_APP_PRIVATE_KEY --org quantum-aspen --visibility all < <file>.pem`.
3. Delete the downloaded file, and delete the old key on the App's settings
   page.

## Where the site lives

While the setup is being developed, the live site is the Worker's own
address, `https://aspen-docs.aspen-net.workers.dev/`, in the aspen-net
Cloudflare account. `site_url` in `zensical.toml` holds that address.

Previews are served at
`https://<preview name>-aspen-docs.aspen-net.workers.dev/`, for
example `pr-12-aspen-docs…` for this repository's pull request 12 and
`example-hello-world-pr-3-aspen-docs…` for a library's. Cloudflare marks
`workers.dev` previews with a header that tells search engines not to index
them. Preview addresses are public. `preview_urls` in `wrangler.jsonc` turns
these addresses on, and `wrangler preview` also needs the `previews` block
there to run at all, even though it is empty.

The move to `docs.quantum-aspen.net` should be one pull request with three
changes:

1. `site_url` in `zensical.toml` becomes `https://docs.quantum-aspen.net/`.
2. `wrangler.jsonc` gains the custom domain. Cloudflare creates the DNS record
   itself, provided the Worker runs in the Cloudflare account that holds
   `quantum-aspen.net`. If it runs in another account, the move also means
   changing `CLOUDFLARE_ACCOUNT_ID` and `CLOUDFLARE_API_TOKEN` and deploying
   once more.
3. `workers_dev` in `wrangler.jsonc` becomes `false`, so the site is not
   reachable at two addresses. `preview_urls` should stay `true`: Cloudflare
   documents the production and preview `workers.dev` settings as separate,
   but whether previews keep working with `workers_dev` off has not been
   tried, and should be before the move.

The site sits at the root of both addresses, so no page or link changes.

## The theme

`overrides/` gives the site the ASPEN look, which matches the ASPEN Starlight
theme: `main.html` adds the heading font and the stylesheet, and
`assets/aspen/aspen.css` holds the look. It was ported from the
`aspen-zensical-theme` repository of the Zensical trial at its `v0.1.6` tag.
Since then, the sidebar indents every level by 16px, so libraries inside a
category line up.

## Local testing notes

- **Local clones and submodules.** The submodule addresses are relative
  (`../example-hello-world`), so git resolves them against the address this
  clone came from. In a clone of a local folder they are local folders too,
  which git refuses to clone unless file transport is allowed. `dev-with` and
  `add-library` allow it for their own git commands only. For a fresh clone,
  pass the setting to that one command:
  `git -c protocol.file.allow=always clone --recurse-submodules <path>`.
- **Live reload after code edits.** The pinned Zensical release stops
  `serve` on the first rebuild after a Python source file changes ("Address
  already in use"). `dev` and `dev-with` restart it, so the page shows the
  change after a reload. `SUPERVISE_RESTART_ON` in `scripts/zensical.sh`
  should go once a Zensical release fixes this.
- **Stopping servers.** Killing a `mise run` task does not stop the
  processes it started, so `dev`, `dev-with` and `serve-built` run their
  server through `scripts/lib/supervise.sh`. It stops the server when it gets
  Ctrl-C, SIGTERM or SIGHUP, or when the `mise run` that started it (or a
  library's `mise run docs` around it) goes away.
- **actionlint.** `.github/actionlint.yaml` silences two messages that come
  from actionlint being older than GitHub's current features. Each entry says
  when it can go.
