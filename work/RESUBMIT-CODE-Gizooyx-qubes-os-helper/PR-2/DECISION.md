# PR-2 decision: rewrite

PR: https://github.com/Gizooyx/qubes-os-helper/pull/2 (open, head `ddc2c72b49029fa0d15bf046dc3d1365103b48a4`, base `main` = `53da352311b1644cb6a540229494e5bfd26d3c6c`, one commit, `qubes_helper/core.py` +8/-4). No reviews, no comments (GitHub snapshot taken 2026-12-15T13:08:50Z), so no maintainer request and no reply is owed. No other issue or PR on the repository besides our issue #1 and this PR (anonymous search, 15 Dec).

Written by: Claude Opus 5.5 (the writer gate picked Opus 5.5 while Fable 5.2 access is constrained, 15 Dec rule).

## Why not keep

1. Gemini wrote the code. `RESUBMIT-ATTRIB/attribution.json` item 159: "patch by Gemini 4 Carbon" (5 of the commit's 8 distinct added lines, session "Carbon adversarial verify Gizooyx dom0 helper", 12 Dec 04:07 UTC). The 14 Dec rule: submitted code a Gemini model wrote gets a Fable or Opus rewrite before it goes out.
2. It does more than the bug needs (C3.1, C3.3). Checked with `work/exp/tar_behaviour.py` and `work/exp/plan_checks.sh` (GNU tar 1.35, bash 5.2):
   - `--no-same-owner --no-same-permissions`: only matter under `sudo`, for ownership and setuid bits of files in `/srv/salt`. dom0's user already has passwordless root, so no qube-to-dom0 boundary is crossed by them; the PR's proof doesn't show one.
   - `--no-wildcards`: GNU tar already matches member names on the command line literally (`-- 'pa*'` extracted only the member `pa*`).
   - The `remote_name` guard (empty, `.`, `..`, `/`, NUL): `remote_name` is the user's own path (File transfer) or a name `detect_formulas()` accepted. Once the extraction names the member, `..` extracts nothing ("Not found in archive"), and `.` or an empty name only arise when the user asks for a whole directory.
   - `[ -z "$LISTING" ]`: redundant; the here-string gives grep one empty line, which `grep -qv '^[-d]'` already refuses.
   - The allow-list `^[-d]` refuses hardlinks, FIFOs and device nodes. None of them gets a qube's data or code outside the destination with GNU tar's defaults (tar unlinks before it overwrites, so it never writes through a hardlink), and the PR's proof shows tar itself failing on its crafted hardlink. It also refuses ordinary folders that hold hardlinked files (a `cp -al` backup, a pnpm store): `plan_checks.out`, "hardlink listing types: d-h", which the stock check and the rewrite copy.
   - `'{_shquote(qube)}'` in the message: qube names are validated by qubesd (letters, digits, `_.-`), so the stock `'{qube}'` inside double quotes can't inject anything; the line changed only because the message text changed.
3. It has no test, while the repository keeps real-shell tests for exactly this function (`tests/test_core.py`, `TestSafeRemoteTarExtractScript`, which runs the generated script against local archives) and real-filesystem tests for formula detection (`TestFormulaScanSnippet`). C4.2/C4.3 need a test that fails without the fix.
4. Its proof doesn't show the boundary crossing issue #1 is about: a qube writing files outside the requested folder (with the default Fetch destination `~` that is `~/.bashrc`; for a formula copy it is `/srv/salt/top.sls` or `/srv/salt/_modules/`). It shows FIFO, hardlink and `..` cases instead.

## What the rewrite keeps from the PR

The three changes that close the boundary, each needed:

| Change | Why it is needed | Evidence |
|---|---|---|
| Extract only the requested name: `tar xzf "$TMP" --no-unquote -C <dest> -- <name>` | Stock extracts every member the qube sends, so it can add `.bashrc`, `top.sls` or `_modules/` next to the requested folder. `--` keeps a name starting with `-` from being read as a tar option; `--no-unquote` keeps a qube-chosen name such as `\056` from being decoded to `.`, which matches every `./` member | `plan_checks.out`: no member arg extracts `./.bashrc ./_modules/m.py ./top.sls`, `-- payload` extracts only `payload`; `tar_behaviour.py`: `-- '\056'` extracted `.bashrc`, `--no-unquote -- '\056'` only `\056`; `-x` without `--` extracted everything |
| Read the listing before checking it: `TYPES=$(tar tvzf "$TMP" \| cut -c1)` then `grep -q '^l' <<<"$TYPES"` | Under `set -o pipefail` the check's pipeline fails when tar fails (a truncated archive) or is killed by SIGPIPE after `grep -q` exits early (a long listing after the link), and a failing `if` condition means "no symlink": the symlink reaches `tar xzf` | `plan_checks.out`: truncated archive, stock check PASSED, new check stops with rc=2; 200,000 entries after the link, stock PASSED 3/3, new REFUSED 3/3; `truncated.sh` (attempt 1): the symlink is created in the destination even though the stock script exits 2 |
| Accept only formula names matching `^[A-Za-z0-9][A-Za-z0-9_-]*$` in `detect_formulas()` | The qube prints the names its scan finds, and the Copy button copies whichever the user selects into `/srv/salt` as root, including names Salt treats specially (`_grains`, `_modules`, `top.sls`) | PR proof of 12 Dec, TEST 1: stock returned `['_grains', '_modules', 'my-valid-formula', 'top.sls']` over real `qvm-run` |

The rewrite keeps the stock symlink denylist and message (the docstring and `CVE-2025-45582` message stay as the owner wrote them).

## Owner note (C1.2)

- Owner: `build_safe_remote_tar_extract_script()` in `qubes_helper/core.py` decides what of a qube's tar stream reaches dom0; both callers (Fetch in `tabs/file_transfer.py`, Copy in `tabs/salt_formulas.py`) use it. `detect_formulas()` parses the names both formula-detection paths report.
- Existing helpers and fixtures: `_shquote()`; the existing symlink check; the `FORMULA_STATE_RE`/`FORMULA_TARGET_RE` constants (the new pattern sits beside them); `TestSafeRemoteTarExtractScript._run_against_local_archive()`; `TestFormulaScanSnippet`'s temp-dir-plus-real-shell pattern.
- Siblings: the "to qube" direction extracts inside the qube, not dom0 (not touched). `RemoteBrowseDialog` only lists names for the user to pick.
- Places this patch will change: the listing check and the `tar xzf` line of `build_safe_remote_tar_extract_script()`, the name filter in `detect_formulas()` and one constant; tests in `TestSafeRemoteTarExtractScript` and `TestFormulaScanSnippet`.

## Noticed, not in scope

A qube can also offer a formula whose name passes the pattern but matches a Salt state tree dom0 already uses through `/srv/salt`'s place first in `file_roots`. Copying it shadows that tree. That needs the user to copy it and a later run of the shadowed state. Not shown; left out of this PR, noted here only.
