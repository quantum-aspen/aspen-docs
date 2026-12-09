"""Read and edit zensical.toml, keeping its comments and layout.

Each library appears twice in zensical.toml: its package folder in the
api-autonav `modules` list (which pages to generate) and its `src` folder in
the mkdocstrings `paths` list (where the docstring reader looks).

    uv run python scripts/site_config.py site-url
    uv run python scripts/site_config.py package <library checkout>
    uv run python scripts/site_config.py add <library checkout>
    uv run python scripts/site_config.py with-library <library checkout> <output file>
"""

import argparse
import os
import sys
from pathlib import Path

import tomlkit
from tomlkit.items import Array

REPO_ROOT = Path(__file__).resolve().parent.parent
CONFIG_PATH = REPO_ROOT / "zensical.toml"


class SiteConfigError(Exception):
    """A library or the config is not in the shape this script expects."""


def load_config(path: Path = CONFIG_PATH) -> tomlkit.TOMLDocument:
    return tomlkit.parse(path.read_text())


def site_url(config: tomlkit.TOMLDocument) -> str:
    return str(config["project"]["site_url"])


def find_package(library_dir: Path) -> str:
    """Return the one package under the library's `src/` folder."""
    src_dir = library_dir / "src"
    if not src_dir.is_dir():
        raise SiteConfigError(f"{library_dir} has no src/ folder")
    packages = sorted(
        child.name for child in src_dir.iterdir() if (child / "__init__.py").is_file()
    )
    if len(packages) != 1:
        raise SiteConfigError(
            f"expected exactly one package in {src_dir}, found {packages or 'none'}"
        )
    return packages[0]


def library_lists(config: tomlkit.TOMLDocument) -> tuple[Array, Array]:
    plugins = config["project"]["plugins"]
    modules = plugins["api-autonav"]["modules"]
    paths = plugins["mkdocstrings"]["handlers"]["python"]["paths"]
    return modules, paths


def module_index(modules: Array, package: str) -> int | None:
    for index, module_dir in enumerate(modules):
        if Path(str(module_dir)).name == package:
            return index
    return None


def config_path_for(directory: Path) -> str:
    """Write a folder as zensical.toml lists it: relative to the repository root."""
    return Path(os.path.relpath(directory.resolve(), REPO_ROOT)).as_posix()


def add_library(config: tomlkit.TOMLDocument, library_dir: Path) -> str:
    """Add a library's two entries. Returns its package name."""
    package = find_package(library_dir)
    modules, paths = library_lists(config)
    if module_index(modules, package) is not None:
        raise SiteConfigError(f"zensical.toml already lists the package {package}")
    src_dir = config_path_for(library_dir / "src")
    modules.add_line(f"{src_dir}/{package}", indent="  ")
    paths.add_line(src_dir, indent="  ")
    return package


def replace_library(config: tomlkit.TOMLDocument, library_dir: Path) -> str:
    """Point a library's entries at another checkout, adding them if missing."""
    package = find_package(library_dir)
    modules, paths = library_lists(config)
    index = module_index(modules, package)
    if index is None:
        return add_library(config, library_dir)
    old_src_dir = Path(str(modules[index])).parent.as_posix()
    new_src_dir = config_path_for(library_dir / "src")
    modules[index] = f"{new_src_dir}/{package}"
    paths_as_text = [str(path) for path in paths]
    if old_src_dir in paths_as_text:
        paths[paths_as_text.index(old_src_dir)] = new_src_dir
    else:
        paths.add_line(new_src_dir, indent="  ")
    return package


def run_site_url(args: argparse.Namespace) -> None:
    print(site_url(load_config()))


def run_package(args: argparse.Namespace) -> None:
    print(find_package(args.library))


def run_add(args: argparse.Namespace) -> None:
    config = load_config()
    package = add_library(config, args.library)
    CONFIG_PATH.write_text(tomlkit.dumps(config))
    print(package)


def run_with_library(args: argparse.Namespace) -> None:
    config = load_config()
    package = replace_library(config, args.library)
    args.output.write_text(tomlkit.dumps(config))
    print(f"{package} is read from {args.library.resolve()}", file=sys.stderr)


COMMANDS = {
    "site-url": run_site_url,
    "package": run_package,
    "add": run_add,
    "with-library": run_with_library,
}


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("site-url", help="print the site's address")
    package = commands.add_parser("package", help="print a library's package name")
    package.add_argument("library", type=Path)
    add = commands.add_parser("add", help="add a library to zensical.toml")
    add.add_argument("library", type=Path)
    with_library = commands.add_parser(
        "with-library",
        help="write a copy of zensical.toml that reads one library from a checkout",
    )
    with_library.add_argument("library", type=Path)
    with_library.add_argument("output", type=Path)
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    try:
        COMMANDS[args.command](args)
    except SiteConfigError as error:
        sys.exit(f"error: {error}")


if __name__ == "__main__":
    main()
