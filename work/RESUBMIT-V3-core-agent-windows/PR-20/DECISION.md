# QubesOS/qubes-core-agent-windows#20: decision (lane RESUBMIT-V3-core-agent-windows, 16 Dec 2026)

Decision: **rewrite, reusing the rewrite of lane RESUBMIT-CODE-core-agent-windows** (commit `ff064ef2`, tree `8e31a0db`), with the commit message reworded. Code author of that tree: Claude Opus 5.5. This lane (also Claude Opus 5.5, the writer while Fable access is constrained) read the tree in full, agrees it is the change it would write, and takes it as its own.

## State of the PR (snapshot 2026-12-15T23:51Z; PR updated 14 Dec 21:05 UTC)

- Head `5c563688` (one commit on `main` `02d51a15`, unchanged), +72 -10 in `src/qubes-rpc-services/open-url/open-url.c`.
- omeg: CHANGES_REQUESTED 10 Dec 17:53 UTC ("Looks good overall.", one suggestion `DWORD err = win_perror("ShellExecute failed");`), applied by us; APPROVED 10 Dec 18:49 UTC. No comment or review since, so no reply is owed.
- The posted commit was written by Gemini 4 Carbon (RESUBMIT-ATTRIB, patch step, share 1.0) and carries a `Co-authored-by: sisyphus-dev-ai` trailer. Under the 14 Dec rules a Gemini model doesn't write submitted code and no tool trailer goes on a commit, so the commit can't go out again as it is.

## Why the rewrite and not a message-only fix of the approved commit

1. The approved code is Gemini-written; the user's rule asks for a Fable or Opus rewrite before it goes out again, and any push to drop the trailer sends it out again.
2. The rewrite is what I would write: it keeps `QioReadUntilEof()` (the repository's reader on `main`; the repository guide lists re-implementing `Qio*` under "Avoid"), checks the first line inline in `wWinMain()` (the only reader of the request), and drops the two one-caller helpers and the byte-by-byte reader. 39 changed lines instead of 82.
3. It keeps every refusal omeg approved and his `DWORD err = win_perror(...)` line.
4. It is already proven end to end on this exact tree (stock, this commit, stock again), and three critics of another family said `ship` in the earlier shape round on this tree. Redoing the proof would test the same binary.

Cost: omeg has to look again at a 39-line diff he approved in a larger form. The body says why in one sentence.

## Owner note (C1.2)

1. Owner: `wWinMain()` in `open-url.c`, the only reader of the request and the only caller of `ShellExecuteA()`.
2. Reused: `QioReadUntilEof()`, `LogError()`, `win_perror()`.
3. Sibling: `qubes.OpenURL` in qubes-core-agent-linux reads one line and accepts only `http://`, `https://`, `ftp://`.
4. Places changed: `wWinMain()`.

Duplication (C3.7), base -> head: `_strnicmp(` 0 -> 3 (one condition, three schemes); `QioReadUntilEof(` 1 -> 1; `ShellExecuteA(` 1 -> 1.

## Size (C3.1, C6.4)

`git diff --shortstat 02d51a15`: posted head 1 file, 72 insertions, 10 deletions; this revision 1 file, 33 insertions, 6 deletions. Above 30 changed lines because the fix needs the first-line extraction, the empty and oversized refusals, the scheme allow-list and the character check in the one function that reads the request; omeg approved all of them on the posted head.

## Commit message

Reworded from `ff064ef2`'s message to answer the earlier council's round-3 point 1 ("The request had no terminating NUL either" contradicted its own example): the cause sentences are now in the present tense, the NUL sentence says the service doesn't add a terminating NUL, and the scheme and character sentence is split in two. `style-check --kind commit-msg`: 0 failures, 0 warnings. The tree is unchanged (`8e31a0db`).

## Answers to the earlier council's round 3 (it has no RESPONSES.md; recorded here)

- Point 1 (commit message contradicts its example): fixed in the message, see above.
- Point 2 (the `ERROR_GEN_FAILURE` fallback has no live test): rejected for a new test, kept in the code. The line is the error path omeg reviewed with his suggestion and approved; making `ShellExecuteA()` fail for an allowed http(s) or ftp URL in a stock Windows qube needs the browser's URL associations removed, which isn't normal use. The proof says the branch is checked by reading the code only.
- Non-blocking points: kept as decided in round 4 (inline checks in the owner, `QioReadUntilEof()`, the case-insensitive allow-list, the byte check). Moving `LogDebug()` after validation is a change nobody asked for; left as on `main`.

## Records

- Earlier council: `COUNCIL/RESUBMIT-CODE-core-agent-windows-20/` rounds 1-4 (round 4 shape on tree `8e31a0db`: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, all `ship`).
- This lane's shape round: `COUNCIL/RESUBMIT-V3-core-agent-windows-PR-20/round-1/`.
- Proof: `RESUBMIT-CODE-core-agent-windows/proof-for-publish/QubesOS__qubes-core-agent-windows__20-rewrite/` (tested commit `ff064ef2`, same tree).
