# PR-2 decision: rewrite

PR: https://github.com/Gizooyx/qubes-os-helper/pull/2 (open, head `ddc2c72b49029fa0d15bf046dc3d1365103b48a4`, base `main` = `53da352311b1644cb6a540229494e5bfd26d3c6c`, one commit, `qubes_helper/core.py` +8/-4). No reviews and no comments (GitHub snapshot taken 2026-12-15T14:13:10Z), so no maintainer asked for anything and no reply is owed. The repository has no other issue or PR besides our issue #1 and this PR.

Written by: Claude Opus 5.5 (the writer gate picked Opus 5.5 while Fable 5.2 access is constrained, 15 Dec rule).

## Why not keep

1. Gemini wrote the code. `RESUBMIT-ATTRIB/attribution.json` item 159: "patch by Gemini 4 Carbon" (5 of the commit's 8 distinct added lines, session "Carbon adversarial verify Gizooyx dom0 helper", 12 Dec 04:07 UTC). The 14 Dec rule: submitted code a Gemini model wrote gets a Fable or Opus rewrite before it goes out.
2. It does more than the bug needs (C3.1, C3.3). Checked with `exp/tar_behaviour.py` and `exp/plan_checks.sh` (GNU tar 1.35, bash 5.2):
   - `--no-same-owner --no-same-permissions` only matter under `sudo`, for ownership and setuid bits of files in `/srv/salt`. dom0's user already has passwordless root, so they cross no boundary, and the PR's proof doesn't show one.
   - `--no-wildcards`: GNU tar already matches member names on the extraction command line literally (`-- 'pa*'` extracted only the member `pa*`).
   - The `remote_name` guard (empty, `.`, `..`, `/`, NUL): `remote_name` is the user's own path (File transfer) or a name `detect_formulas()` accepted. Once the extraction names the member, `..` extracts nothing ("Not found in archive"), and `.` or an empty name only arise when the user asks for a whole directory.
   - `[ -z "$LISTING" ]` is redundant: the here-string gives grep one empty line, which `grep -qv '^[-d]'` already refuses.
   - `'{_shquote(qube)}'` in the message: qubesd validates qube names (letters, digits, `_.-`), so the stock `'{qube}'` inside double quotes can't inject anything.
3. It has no test, while the repository keeps real-shell tests for exactly this function (`TestSafeRemoteTarExtractScript` runs the generated script against local archives) and real-filesystem tests for formula detection (`TestFormulaScanSnippet`). C4.2 and C4.3 need tests that fail without the fix.
4. Its proof doesn't show the boundary crossing issue #1 is about: a qube writing files outside the requested folder (`~/.bashrc` with the default Fetch destination `~`; `/srv/salt/top.sls` or `/srv/salt/_modules/` for a formula copy). It shows FIFO, crafted hardlink and `..` cases instead, and its first hardlink case extracted with rc=0 on both versions.

## What the rewrite keeps from the PR

| Change | Why it is needed | Evidence |
|---|---|---|
| Extract only the requested name: `tar xzf "$TMP" --no-unquote -C <dest> -- <name>` | Stock extracts every member the qube sends, so it can add `.bashrc`, `top.sls` or `_modules/` next to the requested folder. `--` keeps a name starting with `-` from being read as an option; `--no-unquote` keeps a name such as `\056` (a folder the user picked in the qube's own listing) from being decoded to `.`, which matches every `./` member | `exp/plan_checks.out`, `exp/tar_behaviour.out`; live run 1: stock TEST 2 and 3 |
| Read the listing before checking it: `TYPES=$(tar tvzf "$TMP" \| cut -c1)`, then grep the variable | Under `set -o pipefail` the stock pipeline fails when tar fails (a truncated archive) or is killed by SIGPIPE after `grep -q` exits early (a long listing after the link), and a failing `if` condition means "no symlink" | live run 1: stock TEST 4a/4b (a second fetch wrote `planted.txt` outside the destination through the left-over link) and TEST 5 (3 of 3 runs) |
| Refuse anything that isn't a plain file or folder: `grep -qv '^[-d]'` | A hard link inside the requested folder can name a file dom0 already has in the destination, such as `~/.bash_history`; the fetched folder then holds dom0's file, and sending the folder to a qube sends its content. Absolute and `../` link targets fail on their own | `exp/hardlink_alias.out` (GNU tar 1.35, the patched extraction line) |
| Accept only formula names matching `^[A-Za-z0-9][A-Za-z0-9_-]*$` in `detect_formulas()` | The qube prints the names its scan finds, and Copy writes the selected ones into `/srv/salt` as root, including names Salt treats specially (`_grains`, `_modules`, `top.sls`) | live run 1: stock TEST 1 |

Correction, 15 Dec 15:15 UTC: the first draft of this file (14:12 UTC) dropped the allow-list because "hardlinks, FIFOs and device nodes get nothing past the boundary with GNU tar's defaults". That holds for writing through a link (tar unlinks before it overwrites, `exp/hardlink_overwrite.out`) but not for reading: `exp/hardlink_alias.out` shows the alias case above. The allow-list costs one thing: a folder that holds two names for one file (a `cp -al` backup) is refused (`exp/plan_checks.out`, listing `d-h`), as with the PR's version.

The stock message keeps its CVE reference and names the new cases; the docstring's first sentence changes from "contains a symlink member" to match.

## Owner note (C1.2)

- Owner: `build_safe_remote_tar_extract_script()` in `qubes_helper/core.py` decides what of a qube's tar stream reaches dom0; both callers (Fetch in `tabs/file_transfer.py`, Copy in `tabs/salt_formulas.py`) use it. `detect_formulas()` parses the names both formula-detection paths report.
- Existing helpers and fixtures: `_shquote()`; the existing listing check; the `FORMULA_STATE_RE`/`FORMULA_TARGET_RE` constants (the new pattern sits beside them); `TestSafeRemoteTarExtractScript._run_against_local_archive()`; `TestFormulaScanSnippet`'s temp-dir-plus-real-shell pattern.
- Siblings: the dom0 -> qube direction extracts inside the qube, not dom0 (not touched). `RemoteBrowseDialog` only lists names for the user to pick.
- Places this patch will change: the listing check, its message and the `tar xzf` line of `build_safe_remote_tar_extract_script()` with its docstring, the name filter in `detect_formulas()` and one constant; tests in `TestSafeRemoteTarExtractScript` and `TestFormulaScanSnippet`.

## Noticed, not in scope

A qube can also offer a formula whose name passes the pattern but matches a Salt state tree dom0 already uses through `/srv/salt`'s place first in `file_roots`. Copying it shadows that tree. That needs the user to copy it and a later run of the shadowed state. Not shown; left out of this PR, noted here only.
