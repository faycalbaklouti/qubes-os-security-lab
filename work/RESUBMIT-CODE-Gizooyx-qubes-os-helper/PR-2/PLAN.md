# PLAN: revision of Gizooyx/qubes-os-helper#2 (code)

Author: Claude Opus 5.5 (writer gate; Fable 5.2 constrained). Base `main` 53da352. PR head ddc2c72 (Gemini-written, no reviews). Revised 15 Dec 15:15 UTC after the hard-link check in `exp/hardlink_alias.out`; this replaces the 14:16 draft, which no critic read.

## Problem

When the user copies a folder (File transfer, Fetch) or a Salt formula (Salt formulas, Copy) from a qube, dom0 runs the script from `build_safe_remote_tar_extract_script()`, and a compromised qube decides what lands in dom0. Every member of its tar stream is extracted, so it can add `.bashrc` next to a folder fetched into the default destination `~`, or `top.sls` and `_modules/` into `/srv/salt` as root. Its symlink check passes whenever the listing pipeline fails (a truncated archive) or is cut short (SIGPIPE after `grep -q` exits on a long listing). A hard link inside the requested folder can name a file dom0 already has there (`~/.bash_history`), which then travels with the folder. Formula detection lists any name the qube prints, including `_grains`, `_modules` and `top.sls`. Live run on Qubes OS 4.3.2: `evidence/e2e/trace-run1.log` (stock and reverted show each case except the hard link, which `exp/hardlink_alias.out` shows with GNU tar 1.35).

## Options

A. Keep the PR's commit (+8/-4): allow-list `^[-d]`; `--no-same-owner --no-same-permissions --no-wildcards --no-unquote -C <dest> -- <name>`; a guard for empty, `.`, `..`, `/` and NUL names; quoted qube name in a new message; the formula-name pattern. No tests.

B. Rewrite in the two functions that own the state, keeping the stock check's denylist:
1. `{sudo}tar xzf "$TMP" --no-unquote -C <dest> -- <name>`: extract only what was asked for. `--` because a name can start with `-`; `--no-unquote` so a name such as `\056`, picked from the qube's own listing, isn't decoded to `.`, which matches every `./` member.
2. `TYPES=$(tar tvzf "$TMP" | cut -c1)`, then grep the variable: a tar error ends the script under `set -e`, and nothing in the pipe exits early.
3. `FORMULA_NAME_RE = ^[A-Za-z0-9][A-Za-z0-9_-]*$` beside `FORMULA_STATE_RE` and `FORMULA_TARGET_RE`, applied in `detect_formulas()`. It has to be on the dom0 side: the scan snippet runs in the qube.
4. Docstring lines saying why the name is passed and why the listing is read first.
5. Tests in the existing classes, each failing on `main`, passing with the fix and failing with its part reverted: an extra top-level member isn't extracted; a truncated archive holding a symlink is refused before anything is extracted; `detect_formulas()` over the real scan snippet drops `_grains`, `_modules` and `top.sls` folders.

B'. As B, with the PR's allow-list instead of the symlink denylist: `if grep -qv '^[-d]' <<<"$TYPES"`, the stock message naming hard links and special files next to symlinks (it keeps "symlink" and the CVE reference, which the existing test checks), the docstring's first sentence to match, and a fourth test: a hard link to a file already in the destination is refused. About +10/-5 code lines and 50 test lines.

C. Extract in Python with `tarfile` and `filter="data"` instead of the generated bash script.

## Trade-offs

- A against B and B': A changes behaviour beyond the bug. Its owner and permission flags only matter under `sudo`, where dom0's user already has root. It guards the user's own input. `--no-wildcards` is already tar's default for member names, and the `[ -z ]` test is covered by the grep. It adds no test.
- B against B': B leaves the hard-link alias open (`hardlink_alias.out`: `payload/notes.txt` becomes a second name for the destination's `.bash_history`, and the tab's dom0 -> qube command then sends its content). B' closes it and also refuses FIFOs and device nodes, which no ordinary folder needs. Both refuse nothing else; B' also refuses a folder holding two names for one file (a `cp -al` backup, `plan_checks.out` listing `d-h`), which fails closed with the message. Allow-lists are the usual Qubes preference (omeg, QubesOS/qubes-core-agent-windows#21). Same size apart from the test.
- B' against C: C moves the root extraction into `/srv/salt` out of the bash script the tab runs through `CommandRunner` today. That's a new code path and far more than the bug needs.

## Maintainers' preference (evidence)

The repository has one author (Gizooyx, all 14 commits on `main`) and no review history. Its code shows the shape a change should take. `core.py` builds bash scripts as f-strings. `tests/test_core.py` runs them "through a real shell" with "a plain 'cat' of a local file" (`TestSafeRemoteTarExtractScript` docstring) and checks the scan snippet "against a real filesystem and a real shell, not a mock" (`TestFormulaScanSnippet`). The extract docstring targets symlinks (CVE-2025-45582) and says the "qube is not assumed trustworthy here". `validate_formula_step()` "stops a manifest from pointing at some unrelated state elsewhere in /srv/salt". No style guide exists for this repository, so the general norms of `qubes-code-quality` apply: smallest diff (QubesOS/qubes-desktop-linux-manager#362), no behaviour change beyond the bug, tests in the existing fixtures, allow-lists over denylists.

Chosen: B', pending this round.

## Commit and proof

One commit, as the history has one commit per change. The subject is a capitalized imperative without a prefix, at most 60 characters. The body is wrapped at 72 with `Fixes #1` last. Author and committer are faycalbaklouti's noreply address, with no trailer.

End-to-end proof on a bare-metal Qubes OS 4.3.2 dom0 (KSM off) with a throwaway source qube without network. The `core.py` of `main`, of the rewrite and of the rewrite reverted run over real `qvm-run --pass-io`, each case calling the function the tab calls with its arguments, through `bash -c` as `CommandRunner` does, with scratch directories standing in for `~` and `/srv/salt`. Cases: `detect_formulas()` over `qvm-run`; an extra `.bashrc` next to a fetched folder; extra `top.sls` and `_modules/` in a formula copy under `sudo`; a truncated archive, then a second fetch that writes through the left-over link; a link followed by 100,000 entries, three runs; a hard link to the destination's `.bash_history`, then the tab's dom0 -> qube command for that folder. Regression: a plain folder, a folder with a space in its name, a single file, a valid formula, each checked by SHA-256; a folder with hard-linked files, refused by the rewrite as described.
