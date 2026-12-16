# QubesOS/qubes-gui-agent-windows#16: same code, written again in this lane; new commit message, title and body

Decision: the code stays as omeg approved it (tree `28c40f8126bcf6c951ca34147380ec7ff86e199d`). This lane wrote it again, and the result is one commit with a new message, so the item is a `pr-revision` that changes only the commit message, the title and the body. No reply: nobody has asked for anything since omeg's approval (2026-12-10T16:19:48Z). After it, the thread has only our CI comment of 14 Dec (snapshot 2026-12-16T06:16:18Z).

Written by Claude Opus 5.5 (lane RESUBMIT-V3-gui-agent-windows-2). The writer gate found Fable unavailable at 2026-12-16T07:09:47Z.

## Why the code was written again
attribution.json (DEEP-ATTRIB) says Claude Opus 5.5 wrote the first version (bf24f56ad4, check in `SynthesizeKeycode()`, Lane S7, 4 Dec). The commit was created on 10 Dec in a Gemini 4 Carbon orchestrator session. No record names who wrote the revision dc8ae589 that moved the check into `HandleKeypress()`. The earlier rework (RESUBMIT-CODE-gui-agent-windows, 15 Dec) says it re-derived the code with Claude Opus 5.5. But its transcript is not on aws2, so that code counts as unverified. This lane wrote the change again with the edit tool, in a clean worktree of master e32cf3a0, from the bug and omeg's review. The tree is byte-identical to the PR head (`git diff --cached pr16` empty). Every changed line is from this session.

## Why keep this design
- Owner: `HandleKeypress()`, where the message enters the agent through `VchanReceiveBuffer()`. omeg asked for exactly this place ([review](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16#pullrequestreview-6283644424)) and [approved](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16#pullrequestreview-6283802579) it.
- Reuse: `ARRAYSIZE()` on the table itself, as main.c and capture.c use it. Both tables are `[256]`, so one bound covers both. The warn-and-ignore idiom of `HandleConfigure()` and `HandleServerData()`.
- Options rejected in PLAN.md: the check in `SynthesizeKeycode()` (the place omeg asked to move it from), masking the keycode (changes a bad message into another key).
- 6 changed non-test lines. `keycode >= ARRAYSIZE`: 0 places on base, 1 on head.

## Why a new commit message
The old message was created in a Gemini 4 Carbon session, so it counts as Gemini-written submitted text, which gets a Claude rewrite. It also mixes tenses and names five identifiers in one sentence, and its `vchan-handlers:` prefix isn't one the repository's log uses. The new message is written by prose_writer from FACTS.md and checked in the prose round. The judge re-signs the new commit. The tree doesn't change, so the proof run on this tree holds for the new head.

## Tests and commits
The repository has no unit tests (guide, section 3), so there are no tests to put in their own commit. There is one commit with one logical change.

## Proof
The earlier lane's three-arm Wine harness came from a session with no transcript, so this lane ran it again on aws2 (see FACTS.md and proof-for-publish/QubesOS__qubes-gui-agent-windows__16). The scripts and the published Trace 49 driver are reused as harness code. The run, the logs and the README are from this lane.

## Checks
- `style-check --kind shape --git <checkout> --base master --last-review 2026-12-10T16:19:48Z`: 0 failures, 0 warnings, tree 28c40f8126bcf6c951ca34147380ec7ff86e199d, 6 changed non-test lines.
- Duplication (C3.7): `keycode >= ARRAYSIZE`: 0 places on base, 1 on head.
- `git diff --shortstat master`: 1 file changed, 6 insertions(+), before and after this lane.
- Commit message (`--kind commit-msg`): 0 failures, 0 warnings. Body (`--kind pr-body`): 0 failures, 1 WARN (S6 on the disclosure, which must be one sentence).
- Build: EWDK Release of master and of this tree, MSVC `/W4 /WX`, 0 warnings and 0 errors each.
- Live (end to end): bare-metal Qubes OS 4.3.2, a throwaway Windows 11 qube with stock QWT 4.3.0, three arms (stock, this tree, master as the revert), two passes. Stock and master crash on keycode 0x41414141 and restart; this tree ignores it and keeps running. Normal typing and a CapsLock word arrive in all arms. Wine harness of the real functions of each tree for 0x26, 0xff, 0x100 and 0x41414141.

## Council record
- RESUBMIT-V3-gui-agent-windows-2-PR-16 round 1, plan: GPT 6.3 Astra, 3 blocking points, all answered (round-1/RESPONSES.md). The main point (EWDK build and live run) was accepted and done.
- Round 2, shape on tree 28c40f8126bcf6c951ca34147380ec7ff86e199d: GPT 6.3 Astra, ship, 0 blocking (TREE.txt, RESPONSES.md). One wording point taken into the commit message.
- RESUBMIT-V3-gui-agent-windows-2-PR-16-body round 1 (cut and reader: body, title, commit message) and round 2 (cut and reader: body written again with a five-sentence testing fold): GPT 6.3 Astra, clean. The final body is round 2's cut text byte for byte, the title is round 1's, and the commit message is round 1's cut text re-wrapped at 72.

## Reply
None. Nobody has asked for a change since omeg's approval of 2026-12-10T16:19:48Z.
