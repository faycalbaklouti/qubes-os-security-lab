# PR-67 decision: keep the code, split the commit

Lane: RESUBMIT-V3-app-linux-pdf-converter, written by Claude Opus 5.5 (this session; Fable unavailable at lane start, see family.note).
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T05:48Z
guide read: qubes-app-linux-pdf-converter 2026-12-16T05:48Z

## State read

- PR QubesOS/qubes-app-linux-pdf-converter#67, open, head `archive-other-filesystem` at f8dd1e68419c, base `main` 7ea66b6b668d (still upstream main on 16 Dec), mergeable.
- No reviews, no maintainer comments; one codecov bot comment ("All modified and coverable lines are covered by tests"). So no reply is owed and nothing was asked for.
- One commit holds both the one-line fix in `client.py` and the new `TC_Archive` test, which breaks the 15 Dec rule (tests in their own commit).
- No earlier rework of this PR in JUDGE-QUEUE items/claimed/done/held. The companion issue edit (RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11393) is a separate item and already cleared; it points to this PR.

## Owner note (C1.2)

1. Owner: `Job._archive()` in `qubespdfconverter/client.py`, the only place that moves the untrusted original into the archive directory.
2. Existing helper: `shutil.move`, already used by the same class for the trusted output (`client.py:732`, `functools.partial`-style call in `_start`).
3. Sibling entry points: the trusted-output move already uses `shutil.move`; only the archive move used `Path.rename`.
4. Places this patch changes: `Job._archive()` (one line); test file `qubespdfconverter/tests/test_client.py` (one import, one test class).

Duplication counts (C3.7): `shutil.move(`: 1 place on base, 2 on head (the second is the same idiom applied to the second file move, not a copy of logic); `Path.rename`/`.rename(` in client.py: 1 on base, 0 on head.

## Decision

Keep the code. Reasons:
- The fix is one changed line in the owner, using the helper the class already uses. There is no smaller change. `try: rename / except EXDEV: copy` would duplicate what `shutil.move` does.
- Overwrite behaviour is unchanged: `Path.rename` and `shutil.move` both replace an existing file of the same name (proof case R4).
- The test is 16 lines and asserts the user-visible behaviour (the original ends up in the archive, the source is gone). It mocks `os.rename` with EXDEV, which `Path.rename` and `shutil.move` both call, so it fails on base and passes with the fix. No existing test class covers `Job._archive`, and the file keeps one class per behaviour (`TC_OutputHeader`, `TC_OcrLang`), so a small `TC_Archive` matches the file.
- Reused code: written by Claude Opus 5.5 in the OpenCode session "L1c: kits input-proxy/pdf/ssh/u2f" (ses_d96cf7ca3ffeUujhJq5cRp7htZ), evidence in RESUBMIT-ATTRIB/attribution.json (DEEP-ATTRIB, transcript match 12 of 14 added lines). That transcript is in the OpenCode store of 9-12 Dec, not an aws2 out.jsonl; it is a Claude transcript, so the code counts as Claude-written. In this lane I re-read every touched function in full (`_archive`, `_start` around the trusted-output move, the test).

Change made: split into two commits, fix first, then the test (the test fails on base, so it comes after the fix). After shape round 2 (shrink) the test method moved, removal only, from its own `TC_Archive` class into the existing `TC_ClientCancel` class as `test_014_archive_from_other_filesystem`. `client.py` stays byte-identical to the code that was built as RPMs and run live on 12 Dec (the proof's patch on main gives tree e8cf9ca, which differs from the final tree only in the test's class), so no new live run is needed. Commit messages: "default templates" became "Fedora templates"; the test commit message was shortened to clear a style-check S6 warning.

| | before (PR head) | after |
|---|---|---|
| commits | 1 (f8dd1e6: fix + test) | 2 (9c3ff0b fix, edf8339 tests) |
| tree | e8cf9ca0e06398ab840eeddf0ba3ec38f33a1f4c | 4fe8cdf6356a6ac0ceeb9794bc265fa761d67c4b |
| `git diff --shortstat origin/main` | 2 files changed, 18 insertions(+), 1 deletion(-) | 2 files changed, 16 insertions(+), 1 deletion(-) |

Open after shape round 3: GPT 6.3 Astra asks for an EXDEV-only fallback, because `shutil.move()` also copies after other rename errors and moves into a same-name directory. I disagree: no differing case loses the original, and the trusted output already moves this way. This is held for the orchestrator (round-3/RESPONSES.md).

Title unchanged: `client: archive originals stored on another filesystem [bug:low]` (the fix commit subject plus the tag; kind kept by SEC-KIND-SWEEP-20261214).

Anything else noticed (tracker notes, not folded in): the proof README lists `issue.md` and `pr.md` under Files, but the folder has no such files.


## Round 4 (16 Dec, after GRANT-ROUND-4, option B): held

- New code, written in this session by Claude Opus 5.5 from main 7ea66b6 (nothing reused from the earlier lanes): `Job._archive()` keeps `Path.rename()` and only on `OSError` with `errno.EXDEV` moves the file with `shutil.move()`; any other error is raised as on main. Commits: a581ed8 fix, then a44608d tests (`test_014_archive_from_other_filesystem`, and `test_015_archive_keeps_other_rename_errors`, which checks that a permission error keeps both the source and the old same-name file in the archive). Tree 3129662b451d79b8e9bc961f60b7a1553baf9aca. Bundle: PR-67/archive-other-filesystem-v4.bundle.
- `git diff --shortstat 7ea66b6`: 4fe8cdf 16+/1- -> 3129662 38+/1- (client.py 8+/1-, tests 30+). The growth is the branch the orchestrator chose and one test that pins the old behaviour.
- CI command as `nobody` (PR-67/unit-arms-v4.txt): base 95 OK, fix 95 OK, head 97 OK, client.py from main 1 error (EXDEV in test_014), client.py from the round-3 tree 1 failure (test_015, PermissionError not raised). pylint: the same single `no-member` in server.py on base and head.
- Shape round 4 (GPT 6.3 Astra): shrink. Across filesystems this tree still overwrites a same-name file and moves the original into a same-name directory. The critic proposes `shutil.move(self.path, archive)` in the fallback, which refuses both collisions. Reproduced (PR-67/collide4.py, round-4/RESPONSES.md). The orchestrator's grant says to stop on a round-4 block, so the tree is unchanged and nothing is queued.
