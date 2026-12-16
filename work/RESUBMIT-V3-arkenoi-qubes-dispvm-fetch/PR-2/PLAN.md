# PLAN: rework of arkenoi/qubes-dispvm-fetch#2 (code and text)

Problem. In `--file` mode (which `--sha256` implies), dom0 writes every regular file the disposable puts in its tar stream, but it hashes only the requested one. A compromised disposable can add files to the new output directory while the tool prints "SHA-256 verified in dom0".

Why rework. PR #2 (one commit, 76afb78) fixes this, but a Gemini model wrote that code, so it is written again here by Claude Opus 5.5. It also has no case in the repository's own test suite, its subject carries an old `[low priority]` prefix, and its body predates the 15 Dec rules (testing fold, decisive lines, one-sentence disclosure).

## Owner note (qubes-code-quality C1.2)

1. Owner: `receive()`. It is the only place that decides, entry by entry, what dom0 accepts from the stream (names, types, `.git`, links, limits), and it does so before anything is written.
2. Reused: `check_member_name()` (gives `parts`), `safe()` for the message, `Reject` to refuse the whole transfer; `main()` already knows `mode` and `name`.
3. Siblings: `--git` and auto mode accept a tree by design (the disposable decides there); they keep passing nothing and don't change.
4. Places this patch will change: `receive()` (signature, docstring, one check), its one call in `main()`, one bullet in README "How it works"; tests in `tests/evil.py`, `tests/hostile.sh` and README "Tests".

## Code options

A. (preferred) `receive()` takes the requested name in file mode and rejects any entry that isn't that one regular file, checked before the `.git` and link handling, so nothing is written. One condition at the owner, an allow-list, and the message names the entry.
B. A check in `main()` after `receive()`: `files == 1`, nothing skipped, and `os.listdir(staging) == [name]`. Three conditions in a second place, after the files are already in staging; it repeats what `receive()` decides.
C. `max_files=1` in file mode. Smallest diff, but a single renamed member still passes (and skips the HTML check), and links or `.git` entries are still skipped silently, so it doesn't fix the symptom.

Maintainer's preference: he enforces each rule on untrusted input inside `receive()` ("enforced here, not trusted to the disposable", commit 878da1a), and refuses the whole transfer on anything unexpected (special files, duplicates, file/directory clash). He documents every new rule in the README "How it works" list (878da1a for `.git`, 86300f7 for HTML pages). Option A follows both.

The rejection text stays `unexpected archive entry in --file mode: <entry>`, the text our open issue #1 and its queued rework quote.

## Test options

T1. (preferred) Two cases in the repository's own hostile suite: `file` (the requested file alone, accepted) and `file-extra` (the requested file, then an extra file, rejected), both run with `--sha256` of the file, so the base run shows "SHA-256 verified" next to the extra file. `evil.py` writes the entry `ok/readme.txt` first for every case, which would itself be an extra entry, so it is skipped for these two cases. README "Tests": 25 -> 27 cases and the list, as the maintainer did in 878da1a.
T2. Only the rejection case, using `ok/readme.txt` as the extra entry: smaller harness diff, but no case shows a clean `--file` download still works, so a fix that rejects every file download would pass.
T3. A Python unit test of `receive()`: the repository has no such fixture; the maintainer tests only through `hostile.sh`.

## Commits (15 Dec rule: tests never in the fix commit)

1. The fix: code plus the README "How it works" bullet. The 25 existing cases pass (they all run in auto mode).
2. The tests: the two cases and README "Tests". 27/27 with the fix; `file-extra` fails on the base and with the fix reverted.
Subject options: "Accept only the requested file in --file mode" (behaviour, imperative, like "Enforce .git filtering and entry limits in dom0") or the current "Restrict --file/--sha256 receive() to requested member" (names a function). Preferred: the first. Author faycalbaklouti, no trailers.

## Text options

Visible: the security grounds first (a compromised disposable, which controls the tar stream dom0 parses, can add files to dom0's output directory during a `--file` or `--sha256` download, while the hash check passes; shown on Qubes OS 4.3.2), then the change in behaviour terms (a `--file` download accepts only the requested file; anything else rejects the whole transfer before anything is written; `--git` and auto mode unchanged). Then the bold "Testing and verification" fold (3-5 sentences: bare-metal Qubes OS 4.3.2 dom0 with real disposables; stock, this PR and the fix reverted; a clean `--file --sha256` download and a `--git` clone still work; the suite's 27 cases; proof link), one plain fold with the decisive lines, `Fixes #1`, and the disclosure sentence.
Title: the new commit subject plus `[sec:low]` (kind confirmed by the cross-family check of 14 Dec).
Left out: that the same check also stops a renamed file from skipping the HTML check (true, not the point), auto mode (by design), the version number (the maintainer's).

## Decision (after council round 1, GPT 6.3 Astra; answers in round-1/RESPONSES.md)

Code: option A, simplified to the name: in a `--file` download `receive()` gets the requested name as `only`, and an entry whose clean components aren't `[only]` rejects the whole transfer. The check comes after the archive-root skip and the entry limit, before `.git` and link handling. No type test is needed: a link or `.git` entry under another name is rejected by the name, and a link or directory under the requested name writes nothing else (the transfer then ends as "nothing was received" or a path clash). Entries accepted before the offending one sit only in the hidden staging directory, which is deleted. Nothing reaches the output directory. README "How it works": one bullet. Message: `unexpected archive entry in --file mode: <entry>`.
Tests: three cases in the maintainer's harness, each starting with the archive root as the real stream does: `download` (`--sha256`, accepted), `download-extra` (`--sha256`, extra file, rejected), `download-renamed` (plain `--file`, other name, rejected). Only these skip the shared `ok/readme.txt` entry. README "Tests": 28 cases. The harness's `check()` stays as it is (RESPONSES B3).
Commits: 1. the fix with its README bullet (25/25), 2. the tests with README "Tests" (28/28). Three arms recorded: the test commit on the base, the final branch, the final branch with the fix reverted.
Text: grounds as in RESPONSES B4, with the "shown on Qubes OS 4.3.2" clause (D4.1). Testing in the bold fold, then plain folds per run that a reviewer would open, results from the final tree only.
