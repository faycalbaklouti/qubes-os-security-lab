"""The code under review: git facts about it, and private copies for each reviewer."""

import subprocess
from collections.abc import Sequence
from dataclasses import dataclass
from pathlib import Path
from typing import Final

REPOS: Final = Path("/srv/qubes-lab/repos")
SCRATCH: Final = ".qsr-scratch"
GIT: Final = "/usr/bin/git"
SUDO: Final = "/usr/bin/sudo"


@dataclass(frozen=True, slots=True)
class Target:
    """A resolved review target: commit ids, never moving refs."""

    repo: Path
    label: str
    rev: str
    base: str | None


def _git(repo: Path, *args: str) -> str:
    done = subprocess.run([GIT, "-C", str(repo), *args], check=True, capture_output=True, text=True)
    return done.stdout.strip()


def _commit(repo: Path, ref: str) -> str:
    return _git(repo, "rev-parse", "--verify", f"{ref}^{{commit}}")


def _default_ref(repo: Path, remote: str) -> str:
    head = subprocess.run(
        [GIT, "-C", str(repo), "symbolic-ref", "--short", f"refs/remotes/{remote}/HEAD"],
        capture_output=True,
        text=True,
        check=False,
    )
    return head.stdout.strip() if head.returncode == 0 else f"{remote}/main"


def resolve(repo_name: str, rev: str | None, base: str | None, *, fetch: bool) -> Target:
    """Find the repository and turn the requested revisions into commit ids.

    Without a revision the target is the upstream default branch: the `upstream` remote when the
    lab clone has one (its `origin` may be a fork), else `origin`.
    """
    repo = Path(repo_name) if "/" in repo_name else REPOS / repo_name
    remote = "upstream" if "upstream" in _git(repo, "remote").split() else "origin"
    if fetch:
        _ = _git(repo, "fetch", "-q", remote)
    label = rev or _default_ref(repo, remote)
    return Target(repo=repo, label=label, rev=_commit(repo, label), base=_commit(repo, base) if base else None)


def focus_files(target: Target, focus: Sequence[str]) -> tuple[str, ...]:
    """List the files under the focus paths, or the changed files of a change review."""
    if target.base is not None and not focus:
        listing = _git(target.repo, "diff", "--name-only", "--diff-filter=AM", target.base, target.rev)
    else:
        listing = _git(target.repo, "ls-tree", "-r", "--name-only", target.rev, "--", *focus)
    return tuple(line for line in listing.splitlines() if line)


def change_diff(target: Target) -> str:
    """Return the diff that a change review looks at."""
    return _git(target.repo, "diff", f"{target.base}..{target.rev}")


def unpack(target: Target, dest: Path, owner: str) -> Path:
    """Unpack the tree at target.rev into dest, owned by owner, with an empty scratch folder.

    A `git archive` copy has no history, so a reviewer cannot read a later fix from the log.
    """
    _ = subprocess.run([SUDO, "/usr/bin/install", "-d", "-m", "755", "-o", owner, "-g", owner, str(dest)], check=True)
    archive = subprocess.run([GIT, "-C", str(target.repo), "archive", target.rev], check=True, capture_output=True)
    _ = subprocess.run([SUDO, "-u", owner, "/usr/bin/tar", "-x", "-C", str(dest)], input=archive.stdout, check=True)
    _ = subprocess.run([SUDO, "-u", owner, "/usr/bin/mkdir", str(dest / SCRATCH)], check=True)
    return dest


def put(dest: Path, owner: str, name: str, content: str) -> None:
    """Write a file into the scratch folder of an unpacked tree."""
    _ = subprocess.run(
        [SUDO, "-u", owner, "/usr/bin/tee", str(dest / SCRATCH / name)],
        input=content.encode(),
        stdout=subprocess.DEVNULL,
        check=True,
    )
