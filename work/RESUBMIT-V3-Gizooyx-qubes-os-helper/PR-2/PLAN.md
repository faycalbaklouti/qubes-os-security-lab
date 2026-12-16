# PLAN: revision of Gizooyx/qubes-os-helper#2 (code and commits)

Author: Claude Opus 5.5 (writer gate; Fable 5.2 access constrained). Base `main` 53da352. PR head ddc2c72 (one commit, patch by Gemini 4 Carbon, no reviews or comments).

## Problem

When the user fetches a folder (File transfer tab) or copies a Salt formula (Salt formulas tab) from a qube, dom0 runs the script `build_safe_remote_tar_extract_script()` generates, and a compromised qube decides what lands in dom0. Every member of its archive is extracted (`~/.bashrc` beside a folder fetched into `~`; `top.sls` and `_modules/` into `/srv/salt` as root), the symlink check passes when its pipeline fails (truncated archive, or SIGPIPE on a long listing), hard links pass, and formula detection lists any name the qube prints (`_grains`, `_modules`, `top.sls`).

## Options

A. Keep ddc2c72 as is. Not allowed: Gemini wrote it (14 Dec rule). It also adds flags and guards the bug doesn't need (`--no-same-owner --no-same-permissions --no-wildcards`, a guard on the user's own name, `[ -z ]`, a re-quoted qube name) and no test.

B. The earlier Opus 5.5 rewrite, unchanged in content, as two commits:
1. Fix, `core.py` only (+21/-7; 6 code lines, the rest docstrings and the message): `tar xzf "$TMP" --no-unquote -C <dest> -- <name>`; `TYPES=$(tar tvzf "$TMP" | cut -c1)` then `grep -qv '^[-d]' <<<"$TYPES"` (only plain files and folders; the stock message keeps "symlink" and the CVE reference and names hard links and special files); `FORMULA_NAME_RE = ^[A-Za-z0-9][A-Za-z0-9_-]*$` beside `FORMULA_STATE_RE`/`FORMULA_TARGET_RE`, applied in `detect_formulas()`.
2. Tests, `tests/test_core.py` only (+52): four tests in the existing classes `TestSafeRemoteTarExtractScript` (reusing `_run_against_local_archive()`) and `TestFormulaScanSnippet` (temp dir plus real shell): extra member beside the requested folder; hard link to a file already in the destination; truncated archive holding a symlink; `_grains`, `_modules`, `top.sls` folders in the scan. All four fail on main, so none can come before the fix.

B2. As B with a denylist (add `h`, `p`, `b`, `c` to the symlink check) instead of the allow-list.

C. Extract in Python with `tarfile` and `filter="data"` instead of the bash script.

## Trade-offs

- B against A: B fixes the reported cases with fewer moving parts and has tests that fail without it; A's extra flags cross no boundary (dom0's user has passwordless root) and its guards repeat what naming the member already does.
- B against B2: same size. The allow-list also refuses entry types no ordinary folder holds and any type tar adds later; the denylist has to list them. Both refuse a folder holding two names for one file. Allow-lists are the usual Qubes preference (omeg, QubesOS/qubes-core-agent-windows#21).
- B against C: C replaces the bash pipeline the tabs run through `CommandRunner` (including the `sudo` path) with a new code path in the GUI process: far more than the bug needs.
- One commit against two: the repository's history has one commit per change, but our standing rule (user, 15 Dec) puts tests in their own commit; each commit passes the suite on its own.

## Maintainers' preference (evidence)

One author (Gizooyx, 14 commits on main, no PRs or reviews). The code shows the shape: `core.py` builds bash scripts as f-strings and documents the reason for each check in its docstring (the CVE-2025-45582 paragraph); `tests/test_core.py` runs the generated script "through a real shell" against local archives ("standing in for the 'qvm-run ... > file' line with a plain 'cat'") and the scan snippet "against a real filesystem and a real shell, not a mock". `validate_formula_step()` already restricts names so a manifest can't point "at some unrelated state elsewhere in /srv/salt". So: fix inside the two functions, tests in those two classes.

Chosen: B.

## Proof

Tree after commit 2 = `afb571a8`, the tree of the earlier one-commit rewrite; commit 1's `core.py` = blob `7528f45`, which the earlier lane's live run on bare-metal Qubes OS 4.3.2 tested as "patched" (15 Dec 15:22 UTC, with main and the revert). That run still holds; it is published with a README that names both commits. If a council point changes `core.py`, the live run is repeated on the same host with the same harness.
