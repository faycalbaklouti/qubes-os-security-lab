# RESUBMIT-V3-Gizooyx-qubes-os-helper lane notes

Lane started 2026-12-16T00:39:55Z on aws2. Writer model: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, session 01a27c4a). The writer gate moved this lane from Fable 5.2 to Opus 5.5 because Fable 5.2 access is constrained (family.note, 15 Dec rule). Every step below ran on Claude Opus 5.5 unless a line says otherwise.

skills loaded: qubes-code-quality debe010d, qubes-description-quality 05feccfa, clear-human-communication ce0062ea, qubes-submission-council cbac893b 2026-12-16T00:50:27Z
guide read: none exists for Gizooyx/qubes-os-helper (no references/repos/qubes-os-helper.md, no STYLE-*/repos/qubes-os-helper.md on the lab host; community repository outside the 14 Dec style study). Conventions taken from the repository itself: one author (Gizooyx, 14 commits on main, no PR history), `.pre-commit-config.yaml` (pre-commit-hooks, ruff v0.6.9, black 24.10.0), `tests/test_core.py` (pytest, real-shell tests). 2026-12-16T00:50:27Z

## State read (00:40-00:50 UTC)

- PR #2: head `ddc2c72` on `fix/harden-tar-copy-and-formula-names` (fork faycalbaklouti/qubes-os-helper), base `main` `53da352`; both unchanged (`git ls-remote` 00:45 UTC, snapshot taken 2026-12-15T23:51:22Z). No reviews, no comments, no labels. Issue #1 (ours) has no comments; its only cross-reference is #2.
- Duplicate check: no JUDGE-QUEUE item, claimed, done or held record names qubes-os-helper; docs/submissions.md lists only #1 and #2 (ours). This lane revises our own PR, which is the requested work.
- Attribution (RESUBMIT-ATTRIB/attribution.json): patch of ddc2c72 by Gemini 4 Carbon (5 of its 8 distinct added lines); body by Gemini 4 Carbon, Claude Opus 5.5, Gemini 4 Neon; finder unknown; first live verification by Claude Opus 5.5 (lane L8). So the code must be rewritten by Fable or Opus before it goes out again.
- Earlier rework: RESUBMIT-CODE-Gizooyx-qubes-os-helper (Claude Opus 5.5, 15 Dec 13:38-15:41 UTC) rewrote the patch as one commit `d2e121b` (tree `afb571a8`), ran three test arms and a live run on perf3bm (stock, `d2e121b`, reverted, plus regressions), and stopped before any council record, body or queue item (no STATUS; its aws2 scratch is gone; no council folder for it here or on the lab host). Its throwaway qube `e2e-rcgz-src` is still on perf3bm, halted.

## Code (00:50-00:55 UTC)

- Re-applied the earlier `final.patch` on main: tree `afb571a8253b3f1a0df54d38ea2e551cdc3a3f4a`, `core.py` blob `7528f4587419a1b389c7e9bf68406fc1a21a385a`, the blob the 15 Dec live run tested as "patched". I read both changed functions and their two callers in full and adopt the code as my own (DECISION.md).
- Split into two commits by the 15 Dec rule (tests never in the fix commit): `de1e7c0` fix (`qubes_helper/core.py` only), then `40f5b10` tests (`tests/test_core.py` only; all four new tests need the fix, so they come after it). Final tree unchanged: `afb571a8`. Author and committer faycalbaklouti noreply, unsigned, no trailer.
- Tests (`PR-2/evidence/arms.out`): main 119 passed; `de1e7c0` 119 passed; `40f5b10` 123 passed; main's `core.py` with the new tests 4 failed, 119 passed; fix reverted 4 failed, 119 passed; the truncated-archive test failed 20 of 20 on main's `core.py` and passed 20 of 20 with the fix.
- Lint (`PR-2/evidence/lint.out`): ruff 0.6.9 reports the same 3 E741 on main and the branch (one on the `detect_formulas()` line, which keeps the owner's variable `l`). black 24.10.0 already fails on main (88 lines in core.py, 160 in the tests), so it isn't run (C2.2: match the file). `git diff --check` clean, LF, final newlines.
- style-check: commit-msg 1 and 2 0 failures, 0 warnings (msg 2 rewritten once for an S6 warning); shape 0 failures, 0 warnings, 28 changed non-test lines, 42 test code lines for 20 non-test lines.
- `git diff --shortstat` against main: PR head `ddc2c72` 1 file changed, 8 insertions(+), 4 deletions(-); revision 2 files changed, 73 insertions(+), 7 deletions(-) (`core.py` +21/-7: 6 code lines, the rest docstring and the message; tests +52). No maintainer commented on size or duplication; the growth is the tests C4.2 and C4.3 require and the docstring lines that say why.

## Owner note (C1.2)

- Owner: `build_safe_remote_tar_extract_script()` in `qubes_helper/core.py` decides what of a qube's tar stream reaches dom0. Both callers use it: Fetch in `tabs/file_transfer.py` (line 417, `use_sudo=False`, the user's destination) and Copy in `tabs/salt_formulas.py` (line 189, `use_sudo=True`, `/srv/salt`). `detect_formulas()` parses the names both formula-detection paths print (the qube's scan over `qvm-run`, and dom0's own `/srv/salt`).
- Existing helpers and fixtures: `_shquote()`; the stock listing check (rewritten in place); `FORMULA_STATE_RE` and `FORMULA_TARGET_RE` (the new pattern sits beside them); `TestSafeRemoteTarExtractScript._run_against_local_archive()`; `TestFormulaScanSnippet`'s temp-dir plus real-shell pattern.
- Siblings: the dom0 -> qube direction (`file_transfer.py` lines 392-394) extracts inside the qube, not in dom0: not touched. `RemoteBrowseDialog` only lists names for the user to pick.
- Places this patch changes: the listing check, its message, the `tar xzf` line and the docstring of `build_safe_remote_tar_extract_script()`; the name filter and docstring of `detect_formulas()`; one constant. Tests in `TestSafeRemoteTarExtractScript` and `TestFormulaScanSnippet`.

## Duplication counts (C3.7; core.py code, docstrings and comments left out)

| Expression | base | head |
|---|---|---|
| `FORMULA_NAME_RE` | 0 | 2 (definition and its one use) |
| `tar tvzf "$TMP"` | 1 | 1 |
| `grep -q '^l'` | 1 | 0 |
| `grep -qv '^[-d]'` | 0 | 1 |
| `_shquote(remote_name)` | 1 | 2 |
| `--no-unquote` | 0 | 1 |
| `TYPES=$(` | 0 | 1 |
| `tar xzf "$TMP"` | 1 | 1 |
| `l.strip()` | 2 | 2 |
| `Refusing to extract` | 1 | 1 |

`_shquote(remote_name)` goes from 1 to 2 because the extraction now names the member that `remote_cmd` asks the qube for. No second place does the same job: the listing check, the extraction and the name filter each stay in their one function, and the tests reuse `_run_against_local_archive()` and the scan-snippet pattern.
