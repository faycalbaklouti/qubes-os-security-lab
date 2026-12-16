# RESUBMIT-V3-gui-agent-windows: lane notes

Lane host aws2. Model: Claude Opus 5.5 (`anthropic/claude-opus-5-5`); the writer gate found Fable unavailable at 2026-12-16T04:22:44Z (`family.note`). Every assistant message in this lane's transcript so far is `claude-opus-5-5`.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T04:24:06Z
guide read: qubes-gui-agent-windows (references/repos/qubes-gui-agent-windows.md) 2026-12-16T04:24:06Z

## Inputs
- GitHub snapshot taken 2026-12-16T04:07:35Z: QubesOS__qubes-gui-agent-windows__15.json and .diff.
- RESUBMIT-ATTRIB/attribution.json entry for #15 (DEEP-ATTRIB): finding unknown, verification Claude Opus 5.5 (L7b), first patch c852f80597 and the original title and body by Gemini 4 Carbon, review unknown.
- Earlier rework RESUBMIT-CODE-gui-agent-windows (15 Dec, Claude Opus 5.5 by its own notes): decision keep, FACTS.md, council round 1. Its shape round never ran (DECISION.md still holds `SHAPE-ROUND-PLACEHOLDER`), and its transcript is not on aws2 (`/srv/lanes/RESUBMIT-CODE-gui-agent-windows` doesn't exist), so its re-derived code counts as unverified, and this lane writes the code again.
- docs/submissions.md row 156 (#15, bug:mid); JUDGE-QUEUE: no item for #15 in items, claimed, done, held, prejudge or verdicts. No duplicate.

## Upstream and thread state
- master `e32cf3a072f760793d6d1440830a6216ca95faf8` (fetched with git 2026-12-16 04:24 UTC). PR head `582914b63b483b152e00bcb162e5f7d548975f27`, tree `8c30669529b5ca649e7c070cfc5ed9d5d230a2e7`, one commit, `git diff --shortstat`: 6 files changed, 20 insertions(+), 15 deletions(-).
- omeg CHANGES_REQUESTED 10 Dec 16:50 (registry write in SetVideoMode(), capture path owns active dimensions, `NUM_PAGES`, capture-context size in SendWindowCreate()); our revision 16:54 and comment 16:55; omeg APPROVED 18:48 with no text. Nothing since. No reply is owed.

## Rewrite in this session (2026-12-16 04:3x UTC)
- Clean worktree of e32cf3a0 (branch v3-pr15), written with the edit tool from the bug and omeg's review: StartFrameProcessing() sets the globals from the new capture and passes that size to SendScreenGrants(); SendWindowCreate(NULL) uses the globals; SetVideoMode() writes `width`/`height` to the registry and no longer sets the globals; ShareFramebuffer() and the grants call use `NUM_PAGES`; the two macros in capture.h go.
- Result: tree `8c30669529b5ca649e7c070cfc5ed9d5d230a2e7`, identical to the PR head (`git diff pr15 HEAD` empty). Same shortstat 6 files, +20 -15. All touched files stay LF; `git diff --check` clean.
- Duplication counts (C3.7): page count from width x height: 2 places on base, 2 on head. Writers of g_ScreenWidth/g_ScreenHeight: 1 on base (SetVideoMode), 1 on head (StartFrameProcessing). C4200 include wrapper: 1 on base (vchan.h), 2 on head (vchan.h, capture.c), the repository's idiom; capture.c doesn't include vchan.h.

## Style checks on the old commit
- `style-check --kind commit-msg` on 582914b6's message: 0 failures, WARN prefix (10% of subjects), WARN wrap (line 8, 73 characters), INFO subject 54 characters (repository p90 41).
