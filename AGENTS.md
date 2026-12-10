# aspen-docs

## How the parts fit

This repository is ASPEN-NET's central documentation site. Libraries do not
publish documentation of their own: each one joins as a git submodule (a
pointer to an exact commit of another repository) under
`libs/<language>/<repository>`, pinned to one of its release tags, so the site
always documents released code. Only Python is wired up so far
(`libs/python/`). Rust crates are documented on docs.rs and get only a link in
`docs/api/.nav.yml`. A JavaScript library would get its own folder under
`libs/` and its own reusable workflow once one exists; `build-site.yml` marks
where its API build would go. The README describes the repositories, the
tasks and the secrets.

A reusable workflow is a workflow file that other repositories call as one of
their jobs. Every library's `.github/workflows/docs.yml` calls
`python-library.yml` from this repository at `@main`, and `python-library.yml`
calls `build-site.yml` at `@main` too. A change to either file reaches every
library on its next run, so test it with a library pull request before relying
on it: point that library's `docs.yml` at the branch (`@<branch>`), and when
`build-site.yml` changed, point the `uses:` line in `python-library.yml` at the
branch as well. This repository's own pull requests run `build-site.yml` from
the branch, but never with a library's code swapped in, and never run
`python-library.yml`.

A library's pages reach the site like this:

1. The library publishes a release, and `python-library.yml` sends a
   `library-released` dispatch (a message that starts a workflow in another
   repository) to `aspen-docs`.
2. The `library-released` job in `docs.yml` opens a pull request that moves
   the library's submodule to the new tag, or, for a library the site does not
   have yet, one that adds it through `add-library`. The documentation GitHub
   App (an account that workflows act as) opens it, because a pull request opened with the default workflow token
   would start no checks (see the README's "The GitHub App").
3. That pull request builds, checks and gets a Preview: a separate Cloudflare
   address for one upload of the site.
4. A person reviews the Preview and merges, which deploys the live site.

These pull requests are never merged automatically. That is Jasper's
decision: the merge is where a person looks at the rendered pages and, for a
new library, decides that it belongs on the site. Don't add auto-merge.

## Working here

- Run everything through `mise run <task>`. The tasks are the one set of
  commands that both the workflows and people use, so a local run matches CI.
  Don't call `zensical` or `wrangler` directly: the scripts behind the tasks
  add the strict build, the swap of a library checkout (`DOCS_LIBRARY`), and
  the supervision that stops servers. Change a command in `mise.toml` or
  `scripts/`, not in a workflow.
- The build is strict and every link is checked (`mise run check`). The
  sidebar comes from the folder layout, and `.nav.yml` files set order,
  labels and categories. They set `append_unmatched: true`, so a library they
  don't list still appears at the end. A name or glob in them that matches
  nothing aborts the build, so removing or renaming a library needs an edit
  there, and a catch-all glob such as `*` is a trap.
- The site's address is written in one place, `site_url` in `zensical.toml`.
  The planned move to docs.quantum-aspen.net is described in the README.
- Use git worktrees only under `.worktrees/<name>`.
- Don't push, open pull requests, or call Cloudflare (`mise run deploy`,
  `preview` or `preview-delete`) unless the developer asks. Local
  `wrangler dev` through `mise run serve-built` is fine.

## Pitfalls

- Zensical's dev server exits on the first rebuild after a Python source file
  changes, so `scripts/zensical.sh` restarts it. A restart message in the log
  is that, not a crash.
- `wrangler preview` refuses to run unless `wrangler.jsonc` has a `previews`
  block, even an empty one.
- With `--json`, wrangler writes its errors and its upload progress to
  standard output along with the JSON. That is why `scripts/preview.sh` prints
  the whole output when wrangler fails, and reads the JSON from its first line
  that starts with `{`.
- Deleting a Preview that never existed fails with code 10025 ("Preview not
  found"), for example after a pull request whose build failed. `preview.sh`
  counts that as done.
- The very first `wrangler deploy` of a new Worker can fail with code 10007
  ("This Worker does not exist") on the step that turns on its workers.dev
  address, after the upload itself succeeded. Re-running the deploy fixes it.
- In a clone of a local folder, the relative submodule addresses are local
  folders too, and git refuses to clone them without
  `-c protocol.file.allow=always` (see the README's "Local testing notes").
