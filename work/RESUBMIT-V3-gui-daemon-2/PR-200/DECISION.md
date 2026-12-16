# QubesOS/qubes-gui-daemon#200: decision

Decision: rewrite, as two small commits (abort fix, leak fix); the command coalescing goes. Kind `pr-revision`. Written by Claude Opus 5.5 in this lane, 16 Dec 2026.

## Thread state

Open, head `91b48a02a2d0c0a47007382fb83bb1f895e35afb` (one commit on `main` 4d8c2519), no comment, no review, no label (snapshot 2026-12-16T06:16:18Z). Nobody asked for a change, so no reply.

## What the head does

1. Skips CORK and UNCORK while `u->play_stream` is NULL (libpulse aborts otherwise).
2. Drops the `pa_operation` returned by `pa_stream_cork()` through a helper.
3. Reads all queued commands first and acts once per batch on the final state, which restructures the command switch, moves the QubesDB write and the cork calls out of it and changes the order in which mixed commands take effect.

Item 3 is a behaviour change beyond the bug (C3.3) and most of the 65+ 45- diff; three changes share one commit (C1.6).

## Owner note (C1.2)

1. Owner: `vchan_rec_callback()` in `pulse/pacat-simple-vchan.c` handles the commands; `stream_drain_complete()` frees `u->play_stream` and sets it to NULL.
2. Existing idioms: c6ce403 ("Prevent PulseAudio assertion failure") checks `u->rec_stream &&` at the use site; `start_drain()` and `playback_stream_drain()` drop the reference of their drain operations.
3. Sibling sites: all six `pa_stream_cork()` calls in the file return an operation that nobody releases.
4. Places changed: the CORK and UNCORK cases (NULL check), a file-local `stream_cork()` helper, the six call sites.

C3.7 count: `pa_stream_cork(` 6 calls on base; on the branch 1 (inside the helper), with 6 `stream_cork(` calls at the same sites. `style-check --kind shape` warns `same-stmt` for those calls; they are the existing call sites, and their number didn't grow.

## Why this design

- The NULL check at the use site follows c6ce403. Keeping `u->play_corked` lets the existing READY handler restore the requested state.
- The helper exists because `pa_stream_cork()` returns NULL for a stream that isn't ready and `pa_operation_unref(NULL)` asserts; without it each of the 6 sites needs three lines.
- The two fixes are separate problems, so two commits in one PR (#187).

## Should it exist

Found by code analysis; no user report. It is open and unreviewed, and the user's rule of 16 Dec brings submitted PRs to the current standard ("we want all already submitted brought to the same standard, no pacing on that"). After the rewrite it is a short review of a real abort and leak in a dom0 daemon that handles qube input. Withdrawal stays possible for the orchestrator. No security claim: a qube can make its own audio daemon in dom0 abort or use more and more dom0 memory; no isolation break was shown (DoS only, D4.2). `[bug:mid]`.

## Code provenance

Every changed line was written in this lane (Claude Opus 5.5, transcript /srv/lanes/RESUBMIT-V3-gui-daemon-2/out.jsonl on aws2). The design and the proof run come from lane RESUBMIT-CODE-gui-daemon-w2b (Claude Opus 5.5 by its notes; its transcript isn't on aws2, so its code was not reused). The resulting trees equal the ones that lane tested: commit 1 `95da3577`, commit 2 `ef5f0f0a`.

## Size

`git diff --shortstat` against `main`: PR head 1 file, 65 insertions, 45 deletions; revision 1 file, 15 insertions, 7 deletions.

## Out of scope (tracker notes, not folded in)

The record stream has the same NULL window during a reconnect to the audio server; after a reconnect the READY handler registers a second record-vchan watch; the daemon still logs each command of a flood; `stream_drain_complete()` drops the operation of `pa_context_drain()` without releasing it. See TRACKER-NOTES.md.
