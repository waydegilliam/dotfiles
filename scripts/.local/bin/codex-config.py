#!/usr/bin/env -S uv run --script
#
# /// script
# requires-python = ">=3.13"
# dependencies = ["click==8.2.1", "tomlkit==0.13.3"]
# ///

import copy
import difflib
import os
import stat
import sys
import tempfile
import tomllib
from collections.abc import Mapping, MutableMapping
from dataclasses import dataclass
from pathlib import Path
from typing import cast

import click
import tomlkit
from tomlkit.container import Container, OutOfOrderTableProxy
from tomlkit.exceptions import TOMLKitError
from tomlkit.items import AbstractTable, Item

DEFAULT_FILE_MODE = 0o600
DEFAULT_SEED_PATH = Path(__file__).resolve().parents[3] / "codex" / "config.seed.toml"


@dataclass(frozen=True)
class ReconcileResult:
    created: bool
    detached_symlink: bool
    added: int
    updated: int
    original_text: str
    rendered_text: str

    @property
    def needs_write(self) -> bool:
        return self.created or self.detached_symlink or bool(self.added or self.updated)


def default_target_path() -> Path:
    codex_home = os.environ.get("CODEX_HOME")
    return (Path(codex_home).expanduser() if codex_home else Path.home() / ".codex") / "config.toml"


def load_toml_data(content: str, *, label: str) -> dict[str, object]:
    try:
        return tomllib.loads(content)
    except tomllib.TOMLDecodeError as exc:
        raise click.ClickException(f"Invalid TOML in {label}: {exc}") from exc


def parse_toml(content: str, *, label: str) -> tomlkit.TOMLDocument:
    load_toml_data(content, label=label)
    try:
        return tomlkit.parse(content)
    except TOMLKitError as exc:
        raise click.ClickException(f"Failed to parse {label}: {exc}") from exc


def count_leaves(mapping: Mapping[str, object]) -> int:
    return sum(count_leaves(cast(Mapping[str, object], v)) if isinstance(v, Mapping) else 1 for v in mapping.values())


def normalize_value(value: object) -> object:
    value = value.unwrap() if isinstance(value, (Container, Item, OutOfOrderTableProxy)) else value
    if isinstance(value, dict):
        return {k: normalize_value(v) for k, v in cast(dict[object, object], value).items()}
    if isinstance(value, list):
        return [normalize_value(v) for v in cast(list[object], value)]
    return (type(value), value)


def clone_seed_value(value: object) -> object:
    return tomlkit.item(value.unwrap()) if isinstance(value, OutOfOrderTableProxy) else copy.deepcopy(value)


def merge_tables(
    target: MutableMapping[str, object], seed: MutableMapping[str, object], *, missing_only: bool
) -> tuple[int, int]:
    added = updated = 0
    for key in seed:
        seed_value: object = seed.item(key) if isinstance(seed, (Container, AbstractTable)) else seed[key]
        if key not in target:
            target[key] = clone_seed_value(seed_value)
            added += 1
            continue

        target_value = target[key]
        if isinstance(target_value, MutableMapping) and isinstance(seed_value, MutableMapping):
            child_added, child_updated = merge_tables(
                cast(MutableMapping[str, object], target_value),
                cast(MutableMapping[str, object], seed_value),
                missing_only=missing_only,
            )
            added += child_added
            updated += child_updated
            continue

        if missing_only or normalize_value(target_value) == normalize_value(seed_value):
            continue

        target[key] = clone_seed_value(seed_value)
        updated += 1

    return added, updated


def reconcile_file(seed_path: Path, target_path: Path, *, missing_only: bool = False) -> ReconcileResult:
    if not seed_path.is_file():
        raise click.ClickException(f"Seed config not found: {seed_path}")

    seed_text = seed_path.read_text(encoding="utf-8")
    detached_symlink = target_path.is_symlink()

    if not target_path.exists():
        seed_data = load_toml_data(seed_text, label="seed config")
        return ReconcileResult(
            created=True,
            detached_symlink=detached_symlink,
            added=count_leaves(seed_data),
            updated=0,
            original_text="",
            rendered_text=seed_text,
        )

    if not target_path.is_file():
        raise click.ClickException(f"Target path is not a regular file: {target_path}")

    target_text = target_path.read_text(encoding="utf-8")
    target_doc = parse_toml(target_text, label="target config")
    seed_doc = parse_toml(seed_text, label="seed config")
    added, updated = merge_tables(target_doc, seed_doc, missing_only=missing_only)

    rendered_text = tomlkit.dumps(target_doc) if (added or updated) else target_text
    if added or updated:
        if rendered_text and not rendered_text.endswith("\n"):
            rendered_text += "\n"
        load_toml_data(rendered_text, label="reconciled output")

    return ReconcileResult(
        created=False,
        detached_symlink=detached_symlink,
        added=added,
        updated=updated,
        original_text=target_text,
        rendered_text=rendered_text,
    )


def write_atomically(target_path: Path, content: str) -> None:
    target_path.parent.mkdir(parents=True, exist_ok=True)
    mode = (
        stat.S_IMODE(target_path.stat().st_mode)
        if target_path.exists() and not target_path.is_symlink()
        else DEFAULT_FILE_MODE
    )
    fd, tmp_name = tempfile.mkstemp(prefix=f".{target_path.name}.", dir=target_path.parent)
    tmp_path = Path(tmp_name)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(content)
        tmp_path.chmod(mode)
        tmp_path.replace(target_path)
    except BaseException:
        tmp_path.unlink(missing_ok=True)
        raise


def format_summary(result: ReconcileResult, target_path: Path, *, dry_run: bool) -> str:
    if not result.needs_write:
        return f"Already up to date: {target_path}"
    if result.created:
        verb = "Would create" if dry_run else "Created"
        suffix = " (detaching broken symlink)" if result.detached_symlink else ""
        return f"{verb} {target_path} ({result.added} keys){suffix}"
    details = [
        text
        for cond, text in (
            (result.added, f"{result.added} added"),
            (result.updated, f"{result.updated} updated"),
            (result.detached_symlink, "detached symlink"),
        )
        if cond
    ]
    verb = "Would update" if dry_run else "Updated"
    return f"{verb} {target_path} ({', '.join(details)})"


@click.command(help="Seed and reconcile ~/.codex/config.toml from the dotfiles seed without tracking it in git.")
@click.option(
    "--seed",
    "seed_path",
    type=click.Path(path_type=Path),
    default=DEFAULT_SEED_PATH,
    show_default=True,
    help="Path to the seed TOML file.",
)
@click.option(
    "--target",
    "target_path",
    type=click.Path(path_type=Path),
    default=None,
    help="Path to config.toml (defaults to $CODEX_HOME/config.toml or ~/.codex/config.toml).",
)
@click.option("--dry-run", "-n", is_flag=True, help="Preview changes without writing the target file.")
@click.option("--check", is_flag=True, help="Exit with status 1 if target is missing, symlinked, or out of sync.")
@click.option(
    "--missing-only", is_flag=True, help="Only insert keys that are missing from target; keep existing managed values."
)
@click.option("--diff/--no-diff", "show_diff", default=True, show_default=True, help="Show unified diff of changes.")
def main(
    seed_path: Path, target_path: Path | None, dry_run: bool, check: bool, missing_only: bool, show_diff: bool
) -> None:
    resolved_target = target_path.expanduser() if target_path is not None else default_target_path()
    result = reconcile_file(seed_path.expanduser(), resolved_target, missing_only=missing_only)
    click.echo(format_summary(result, resolved_target, dry_run=dry_run or check))

    if show_diff and result.original_text != result.rendered_text:
        diff_text = "".join(
            difflib.unified_diff(
                result.original_text.splitlines(keepends=True),
                result.rendered_text.splitlines(keepends=True),
                fromfile=f"a/{resolved_target.name}",
                tofile=f"b/{resolved_target.name}",
            )
        )
        if diff_text:
            click.echo(diff_text, nl=False)

    if check:
        sys.exit(1 if result.needs_write else 0)
    if not dry_run and result.needs_write:
        write_atomically(resolved_target, result.rendered_text)


if __name__ == "__main__":
    main()
