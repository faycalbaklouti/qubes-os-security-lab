# Responses, round 4 (shape), QubesOS/qubes-core-admin#1030

Author: Claude Fable 5.2. Result of the round: clean. Three valid critiques, all `ship`, no blocking point:
GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5. Each critic's session ran on its own model from start to end,
with no fallback (checked in the session files: 13, 16 and 7 assistant messages). The code was written by Claude
Opus 5.5 and Claude Fable 5.2, so two of the three critics are outside the family that wrote it.

Tree reviewed and to be pushed: `131973b2732bdc59159f1c3815f2a73f4ae2d516` (commit `8e49acd8`, see `TREE.txt`).
Nothing changed after the round. The patch file in `inputs/` is byte for byte the current one.

## openai/gpt-6.3-astra

No point asks for a change: "Delete no test or assertion." The fix, the helper, both tests and the changed
assertion stay. The cleanup order of the helper stays a tracker note, as the critic says.

## ai-gateway/gemini/gemini-4-neon

| Point | Answer |
|---|---|
| N1 optional: `test_613` now ends both branches of its `if`/`else` with the same `assert_not_called()`; one assertion after the block would do | Kept as it is, which the critic also calls reasonable. The commit changes one line of an existing test. Moving the assertion out of both branches would rewrite a second line of that test for no change in what it checks. |

## anthropic/claude-opus-5-5

| Point | Answer |
|---|---|
| N1 `os.chmod(path, 0o600)` in `test_102`: no assertion depends on it; keep it only if the PR text says what it models | Kept, with that sentence in FACTS.md for the prose step. The line makes the file the case the chown was added for in QubesOS/qubes-issues#492: a root-owned file the dom0 user can't read. If the backup ever stops reading dom0 home as root, the test fails on this file; with the default mode it would not. That is the property the commit message relies on ("qubesd reads dom0 home as root"). The `os.chown()` removed after round 3 was different: no design depends on who owns an immutable file. |
| N2 the `lsattr` check in `test_103`: no recorded state can fail it; if it stays because of emanruse's point, say so | Kept, with that sentence in FACTS.md. It is the only check that a backup leaves the immutable flag of the original alone. The reporter asked for exactly that ("Backup is not supposed to modify the data in any way, even temporarily"), and the other design proposed on the issue removes the flag and sets it again: this check fails if such a change forgets to set it again. Two of the three critics ask for no removal here. |
| Note: the archive now stores root-owned files with their real owner | Taken into FACTS.md as a behaviour fact for the text: `qvm-backup-restore` gives the restored directory to the user as before, and someone who unpacks the archive by hand sees the real owners. The run with the restore client's own chown disabled shows it (the restored copy is root-owned). |
| Note: like `test_100`, the helper points `self.backupdir` away from the directory `setUp` created, so that one stays until the next test's `setUp` removes it | Not caused by this change: `test_100` on `main` does the same, and the fixture's `setUp` removes a leftover directory before it creates a new one. Added to the tracker note about the test helper. |

## Size

`git diff --shortstat` against `main` `a9419362`: 3 files, +47 -6, before and after this round. The PR today:
3 files, +60 -6.

## Mechanical checks on this tree

`style-check --kind shape`: no FAIL; one WARN, `old-tests` (`test_613` asserted that the chown is called, which
is the bug). `style-check --kind commit-msg`: no FAIL; one WARN, `prefix` (`backup:` is used by 130 subjects in
this repository's log, among them marmarek's `ec10371a`).

## The third critique of round 3

Round 3 (patch) was still waiting for its GPT 6.3 Astra critique when this round ran. That critic never got a
slot, and I stopped the round's process at 21:56 UTC; the round-3 SUMMARY.md and RESPONSES.md say why. No
critique arrived after this shape round, and the tree did not change after it.
