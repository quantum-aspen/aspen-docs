"""Add a Python library to the site: its submodule and its two config entries.

    uv run python scripts/add_library.py <repository> [--tag vX.Y.Z]

<repository> is one of:

- a GitHub name, `example-hello-friends` or `quantum-aspen/example-hello-friends`.
  Only repositories in the quantum-aspen organization are accepted.
- a local path or a URL, to test with a copy that is not on GitHub.

The submodule goes in libs/python/<repository>, checked out at the given tag
or else the library's latest release tag (the highest vX.Y.Z). Its URL in
.gitmodules is always `../<repository>`, relative to this repository's own
address, so it resolves to the library's repository in the same organization.
The changes are staged, not committed.
"""

import argparse
import re
import subprocess
import sys
from pathlib import Path
from urllib.parse import urlparse

import tomlkit
from site_config import (
    CONFIG_PATH,
    REPO_ROOT,
    SiteConfigError,
    add_library,
    load_config,
)

ORGANIZATION = "quantum-aspen"
LIBRARY_ROOT = Path("libs/python")
REPOSITORY_NAME = re.compile(r"^[A-Za-z0-9._-]+$")
RELEASE_TAG = re.compile(r"^v\d+\.\d+\.\d+$")
GITHUB_HOSTS = {"github.com", "www.github.com"}


def git(*args: str, cwd: Path = REPO_ROOT) -> str:
    result = subprocess.run(
        ["git", *args], cwd=cwd, check=True, capture_output=True, text=True
    )
    return result.stdout.strip()


def check_repository_name(name: str) -> str:
    if not REPOSITORY_NAME.match(name):
        raise SiteConfigError(f"not a repository name: {name!r}")
    return name


def check_organization(owner: str, name: str) -> None:
    if owner != ORGANIZATION:
        raise SiteConfigError(
            f"{owner}/{name} is outside the {ORGANIZATION} organization; "
            "only its repositories can join the site"
        )


def resolve_source(repository: str) -> tuple[str, str]:
    """Return the library's repository name and where to clone it from.

    A GitHub name is cloned through the relative URL ../<name>, which git
    resolves against this repository's own remote.
    """
    if Path(repository).exists():
        path = Path(repository).resolve()
        return check_repository_name(path.name), str(path)
    url = urlparse(repository)
    if url.scheme:
        owner_and_name = url.path.strip("/").removesuffix(".git").split("/")
        name = check_repository_name(owner_and_name[-1])
        if url.hostname in GITHUB_HOSTS:
            check_organization(owner_and_name[0], name)
        return name, repository
    owner, _, name = repository.rpartition("/")
    if owner:
        check_organization(owner, name)
    return check_repository_name(name), f"../{name}"


def latest_release_tag(library_dir: Path) -> str:
    tags = git("tag", "--list", "v*", "--sort=-version:refname", cwd=library_dir)
    releases = [tag for tag in tags.splitlines() if RELEASE_TAG.match(tag)]
    if not releases:
        raise SiteConfigError(f"{library_dir} has no release tag (vX.Y.Z)")
    return releases[0]


def is_local(source: str) -> bool:
    """Whether git would clone `source` from a local folder.

    git refuses that for submodules unless file transport is allowed, which
    this script does for its own commands only. A relative source resolves
    against this repository's origin, which is a local folder in a test clone.
    """
    if source.startswith("../"):
        origin = subprocess.run(
            ["git", "remote", "get-url", "origin"],
            cwd=REPO_ROOT,
            capture_output=True,
            text=True,
        ).stdout.strip()
        source = origin or str(REPO_ROOT)
    return Path(source).is_absolute() or source.startswith("file://")


def add_submodule(name: str, source: str, tag: str | None) -> Path:
    library_dir = LIBRARY_ROOT / name
    allow_local = ["-c", "protocol.file.allow=always"] if is_local(source) else []
    git(*allow_local, "submodule", "add", "--quiet", source, str(library_dir))
    relative_url = f"../{name}"
    if source != relative_url:
        git(
            "config",
            "--file",
            ".gitmodules",
            f"submodule.{library_dir}.url",
            relative_url,
        )
        git("add", ".gitmodules")
    absolute_dir = REPO_ROOT / library_dir
    release = tag or latest_release_tag(absolute_dir)
    git("checkout", "--quiet", release, cwd=absolute_dir)
    git("add", str(library_dir))
    print(f"added {library_dir} at {release}", file=sys.stderr)
    return absolute_dir


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description=__doc__.splitlines()[0],
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="\n".join(__doc__.splitlines()[2:]),
    )
    parser.add_argument("repository")
    parser.add_argument("--tag", help="release tag to check out (default: the latest)")
    return parser.parse_args()


def remove_submodule(name: str) -> None:
    """Undo a half-finished add, so a failed run leaves the tree as it was."""
    library_dir = LIBRARY_ROOT / name
    subprocess.run(["git", "rm", "--quiet", "--force", str(library_dir)], cwd=REPO_ROOT)
    git_dir = Path(git("rev-parse", "--git-common-dir")).resolve()
    subprocess.run(["rm", "-rf", str(git_dir / "modules" / library_dir)], check=True)


def main() -> None:
    args = parse_args()
    try:
        name, source = resolve_source(args.repository)
        config = load_config()
        if (REPO_ROOT / LIBRARY_ROOT / name).exists():
            raise SiteConfigError(f"{LIBRARY_ROOT / name} already exists")
        try:
            library_dir = add_submodule(name, source, args.tag)
            package = add_library(config, library_dir)
        except Exception:
            remove_submodule(name)
            raise
    except (SiteConfigError, subprocess.CalledProcessError) as error:
        details = getattr(error, "stderr", "") or ""
        sys.exit(f"error: {error}\n{details}".rstrip())
    CONFIG_PATH.write_text(tomlkit.dumps(config))
    git("add", CONFIG_PATH.name)
    print(f"added package {package} to zensical.toml", file=sys.stderr)


if __name__ == "__main__":
    main()
