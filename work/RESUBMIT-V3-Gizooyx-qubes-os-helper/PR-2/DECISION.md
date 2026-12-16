# PR-2 decision: rewrite (two commits: fix, then tests)

PR: https://github.com/Gizooyx/qubes-os-helper/pull/2, open, head `ddc2c72b49029fa0d15bf046dc3d1365103b48a4`, base `main` `53da352311b1644cb6a540229494e5bfd26d3c6c`, one commit, `qubes_helper/core.py` +8/-4. No reviews or comments, so no maintainer asked for anything and no reply is owed. The repository has no issue or PR besides our #1 and #2.

Decided and written by Claude Opus 5.5 (this lane, 16 Dec 00:50-01:00 UTC). It adopts the code of the earlier rework RESUBMIT-CODE-Gizooyx-qubes-os-helper (also Claude Opus 5.5, 15 Dec), which no council reviewed and nothing published, after reading both changed functions and both callers again.

## Why not keep ddc2c72

1. Gemini wrote it: RESUBMIT-ATTRIB item for #2, "patch by Gemini 4 Carbon" (5 of the commit's 8 distinct added lines). Submitted code a Gemini model wrote gets a Fable or Opus rewrite before it goes out again (14 Dec rule).
2. It changes more than the bug needs (C3.1, C3.3), checked with GNU tar 1.35 (earlier lane `exp/tar_behaviour.out`, `exp/plan_checks.out`):
   - `--no-same-owner --no-same-permissions` only matter under `sudo`, for owners and modes in `/srv/salt`. `/srv/salt` is `drwxr-x--- root:root` as packaged, dom0's user can't enter it, the tab reads copied files with `sudo`, and that user has passwordless root anyway (`evidence/dom0-facts.out`), so the bits reach no one but root. Fetch runs without sudo, where GNU tar already behaves as if both flags were given.
   - `--no-wildcards`: GNU tar already matches extraction member names literally (`-- 'pa*'` extracted only `pa*`).
   - The empty, `.`, `..`, `/` and NUL guard checks the user's own input or a name `detect_formulas()` already accepted. Once extraction names the member, `..` extracts nothing ("Not found in archive"); `.` and the empty name only arise when the user asks for a whole directory.
   - `[ -z "$LISTING" ]` repeats what `grep -qv '^[-d]'` does with the one empty line a here-string gives it.
   - `{_shquote(qube)}` in the message: qube names come from qubesd, which allows only letters, digits and `_.-`.
3. It has no test, although the repository keeps real-shell tests for exactly these functions (`TestSafeRemoteTarExtractScript`, `TestFormulaScanSnippet`). C4.2 and C4.3 need tests that fail without the fix.
4. Its proof shows FIFO, crafted hard-link and `..` cases, not the boundary issue #1 is about: a qube writing files outside the requested folder.

## What the revision does, and why each part is needed

| Change | Why | Evidence |
|---|---|---|
| `tar xzf "$TMP" --no-unquote -C <dest> -- <name>` | Stock extracts every member the qube sends: `.bashrc` next to a folder fetched into `~`, `top.sls` and `_modules/` into `/srv/salt` as root. `--` because a name the user picked in the qube's own listing can start with `-`: without it, tar read the name `--to-command=touch PWNED` as an option and ran the command. `--no-unquote` because tar would decode such a name, e.g. `\056` to `.`, which matches every `./` member | live run 2 TEST 2 and 3; `tar_behaviour.out`; `evidence/tar_option_check.out` |
| `OTHER=$(tar tvzf "$TMP" \| cut -c1 \| tr -d 'd[:space:]-')` under `set -e`, then `if [ -n "$OTHER" ]` | Under `set -o pipefail` the stock `tar tvzf \| cut \| grep -q` fails when tar fails on a truncated archive or is killed by SIGPIPE after `grep -q` exits on a long listing; the failing `if` reads as "no symlink". In an assignment a failing tar stops the script, and the string test has no failure path (council round 1, point 2: a grep in the condition would read its own failure as a clean archive too) | live run TEST 4a/4b, TEST 5 (3 of 3); unit test 20 of 20; 200,001 members checked in about 1 s |
| Whatever is left in `OTHER` is refused: only plain files (`-`) and folders (`d`) pass | A hard link inside the requested folder can name a file dom0 already has in the destination (`~/.bash_history`); the fetched folder then holds dom0's file and the dom0 -> qube direction sends its content | live run 2 TEST 6a/6b; denylist variant trace (same cases, symlink-only check: only TEST 6 still leaks) |
| `FORMULA_NAME_RE = ^[A-Za-z0-9][A-Za-z0-9_-]*$`, applied by `detect_formulas(..., untrusted=True)`, which `_run_detect()` passes for the qube's list | The qube prints the names its scan finds, and Copy writes the selected ones into `/srv/salt` as root, including Salt's own `_grains`, `_modules` and `top.sls`. It must be on the dom0 side: the scan snippet runs in the qube. Only the qube's list is filtered (council round 2): filtering the local list too hid a usable local formula named `_foo` | live run TEST 1 and the local-list check; `evidence/local-list-check.out` |

The refusal message names the new cases and drops the stock CVE tail, which fits symlinks only; the docstring keeps the CVE paragraph. Behaviour change: a folder that holds two names for one file (a `cp -al` backup) is refused with the message; stock copied it. The listing can't tell such a link from one that names a file dom0 already has. The list of formulas already in `/srv/salt` is unchanged. Copied formula files keep the owner and mode bits from the archive, as before: only root can enter `/srv/salt` (`evidence/dom0-facts.out`).

## Commits (15 Dec rule)

1. `Copy only the requested folder or formula from a qube` (`9b70bae`): `core.py` and the one call in `tabs/salt_formulas.py`. The four new tests fail on main, so no test commit comes before it. The suite passes on its own (119 passed).
2. `Test what a qube's archive can add to dom0` (`704a5c7`): `tests/test_core.py` only, the four tests in the existing classes (123 passed). Tree `d4677e2d`.

The split alone kept the tree of the earlier one-commit rewrite (`afb571a8`), whose `core.py` the 15 Dec live run tested. Council rounds 1 and 2 changed `core.py` (the type check, the message, the docstrings, the qube-only filter), so the live run is repeated for main, this revision and this revision reverted.

## Code written again in this session (16 Dec, 02:58-03:10 UTC)

The pre-judge held tree d4677e2d for authorship only. Its tar extraction line, `FORMULA_NAME_RE` and most of the test lines came from `final.patch` of lane RESUBMIT-CODE-Gizooyx-qubes-os-helper on lanes4. That host can't be reached and no backup holds its transcript, so a reviewer can't check which model wrote those lines. Claude Opus 5.5 (this lane, session 01a27cc4) started a new branch from `main` 53da352 and wrote every changed line with its own edits, in two commits:

1. `bb59f34` Copy only the requested folder or formula from a qube (tree 72e85519): `core.py` and the one call in `tabs/salt_formulas.py`.
2. `9b94005` Test what a qube's archive can add to dom0 (tree cf56cba5): `tests/test_core.py` only.

The behaviour is the same as d4677e2d. The code lines that the fix dictates (the regular expression, `--no-unquote -C <dest> -- <name>`, the `untrusted` filter) are the same, and the refusal message is kept word for word. The other lines differ. The type listing goes into `NOT_PLAIN` with `tr -d 'd\n-'`, the docstrings are worded anew, and all four tests were written anew. They use their own fixtures (`vpn`, `_modules`, `top.sls` and `-rf` for the formula list, `top.sls` beside the folder, a hard link to a `secret` file, and `--sort=name` for the truncated archive), and each checks the effect in the destination. The commit messages are the ones this lane wrote on 16 Dec 01:29 UTC, because they still describe the change exactly.

`git diff --shortstat main`: d4677e2d 3 files, +74/-8; cf56cba5 3 files, +70/-8.

Checks on the new tree: `arms.out` (every commit passes, the 4 new tests fail on main's `core.py` and on the revert, each partial revert fails exactly its test, and the truncated-archive test fails 20 of 20 on main and passes 20 of 20 with the fix); ruff 0.6.9 shows the same 3 E741 as main; style-check shape and both commit messages show 0 failures and 0 warnings. The shape round (`COUNCIL/RESUBMIT-V3-Gizooyx-qubes-os-helper-2-code-v4/round-1`, GPT 6.3 Astra) found 0 blocking points and said ship on cf56cba5. `core.py` changed, so the live run was repeated on perf3bm at 03:06 UTC with a new throwaway qube (`e2e-rv3gz4-src`, removed afterwards). Every result line for stock, patched and reverted matches the 01:31 UTC run once the qube name is normalised. The body's facts hold unchanged, so only its proof link moved to the new proof folder `Gizooyx__qubes-os-helper__2-r3`.

## Not in scope (tracker note only)

A qube can offer a formula whose name passes the pattern but matches a Salt state tree dom0 already uses; copying it into `/srv/salt` shadows that tree. It needs the user to copy it and a later run of the shadowed state. Not shown; left out of this PR.
