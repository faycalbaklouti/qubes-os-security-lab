# QubesOS/qubes-gui-agent-windows#15: same code, rewritten in this lane; new commit message, title and body

Decision: the code stays as omeg approved it (tree `8c30669529b5ca649e7c070cfc5ed9d5d230a2e7`). This lane wrote it again, and the result is one commit with a new message, so the item is a `pr-revision` that changes only the commit message, the title and the body. No reply: nobody has asked for anything since omeg's approval (2026-12-10T18:48:52Z, the last word on the thread in the snapshot of 2026-12-16T04:07:35Z).

Written by Claude Opus 5.5 (lane RESUBMIT-V3-gui-agent-windows). The writer gate found Fable unavailable at 2026-12-16T04:22:44Z.

## Why the code was written again
attribution.json (DEEP-ATTRIB) says Gemini 4 Carbon wrote the first patch (c852f80597). No record names who wrote the revision 582914b6. The earlier rework (RESUBMIT-CODE-gui-agent-windows, 15 Dec) says it re-derived the code with Claude Opus 5.5, but its transcript is not on aws2, so that code counts as unverified. This lane wrote the change again with the edit tool, in a clean worktree of master e32cf3a0, from the bug and omeg's review. The resulting tree is byte-identical to the PR head (`git diff pr15 HEAD` is empty). Every changed line is from this session.

## Why keep this design
- Owner: the capture context. GetDuplication() sets width and height, and ShareFramebuffer() sizes grant_refs from them. StartFrameProcessing() is the one path that hands a new capture to the GUI daemon, so it is the one writer of the active size (1 writer on base, 1 on head).
- It is the maintainer's design: `NUM_PAGES` (r4875759309), the capture size for the screen window (r4875851119), "capture path should own active dimensions, resize thread handle mode changing and registry" (review 6284104768). He approved it.
- Smaller option C2 (let SendScreenGrants() read the globals again): rejected in the plan round. It makes the grant header depend on implicit state again and needs a new build, run and approval for about 4 lines.
- 35 changed non-test lines (shape WARN size). About 6 fix the grants call; the rest are the three requested changes, two of which remove lines of their own.

## Why a new commit message
The old message lists the diff as bullets and never says what broke (C5.1, plan round point). One line is 73 characters. Its subject comes from the Gemini-written first version. The new message was written by prose_writer (Claude Fable 5.1) from FACTS.md and checked in the prose round. The judge re-signs the new commit. Because the tree is unchanged, the 12 Dec live proof (built from this tree) still holds and no new end-to-end run is needed. GitLab CI pipeline 3181760946 passed on the old head with the same tree, and CI will run again on the new head.

## Tests and commits
The repository has no unit tests (guide, section 3), so there are no tests to put in their own commit. There is one commit, one logical change.

## Checks
- `style-check --kind shape --git work/rw --base master`: 0 failures, WARN size 35 (reason above), tree 8c30669529b5ca649e7c070cfc5ed9d5d230a2e7.
- Council: plan round 1 (GPT 6.3 Astra, blocking 4, all answered in RESPONSES.md, choice C1+M2); shape round 2 (GPT 6.3 Astra, ship, 0 blocking); prose round (separate item -prose).
- Duplication counts: writers of the globals 1 -> 1; page count from w*h 2 -> 2; C4200 wrapper 1 -> 2 (the repository's idiom; capture.c doesn't include vchan.h).
- `git diff --shortstat master`: 6 files changed, 20 insertions(+), 15 deletions(-), before and after.
