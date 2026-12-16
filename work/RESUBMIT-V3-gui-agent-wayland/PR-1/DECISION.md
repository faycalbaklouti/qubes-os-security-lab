# PR-1 decision: QubesOS/qubes-gui-agent-wayland#1

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T05:05Z
guide read: no repo guide exists for qubes-gui-agent-wayland; family guide families/gui.md read 2026-12-16T05:10Z, and the repo's own log and .clang-format (tabs, plain capitalized imperative subjects, no prefix)

Writer of this lane: Claude Opus 5.5 (anthropic/claude-opus-5-5; Fable 5.2 constrained).

## Current state (read 2026-12-16 from the GitHub snapshot taken 04:07Z)

- Open, head `5f4717219b3929d059019ba1d9a06de28bc4e060`, base `for-review` at `f1d8c10`; no comments, no reviews, no labels.
- One commit touching three files: the clipboard size fix in `cbits/qubes_clipboard.c` (plus a changed growth size and two new includes), a `len > 0` guard on a `memcpy` in `cbits/qubes_data_source.c`, and moving `parent->data` under the NULL check in `cbits/qubes_xwayland.c`.
- Attribution (RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB): the patch was written by Gemini 4 Neon. It must be written again in this lane.

## Decision: rewrite

1. Owner note (C1.2)
   - Owner: `qubes_on_clipboard_data()` in `cbits/qubes_clipboard.c`; it alone grows and fills `handler->clipboard_data`, and its invariant is that `clipboard_data->size` counts bytes read from the pipe (plus the 12-byte header).
   - Existing helper: `wl_array_add()` grows the array but also advances `size`; libwayland has no reserve-only call, so the caller has to put `size` back.
   - Siblings: the success path already sets `size = res + size` from the real `read()` result; only the `EAGAIN` return keeps the inflated value, and the next call starts from it.
   - Places this patch will change: one, right after the `wl_array_add()` call.
2. The fix: after `wl_array_add()`, set `clipboard_data->size` back to `size` (the bytes read so far). One added line and a one-line comment. This keeps the invariant at every return, so the `EAGAIN` path and the size assertion at `retry:` see the real count.
3. Dropped from the PR, not needed for the bug (C1.6, C3.3):
   - the changed growth amount (`QUBES_MIN(0xFF, MAX + 1 - size)` instead of the base's `QUBES_MIN(size + 0xFF, MAX + 1)`): with `size` restored, the base growth never trips the assertion, so changing it is a behaviour change beyond the bug;
   - `#include <errno.h>` and `<string.h>`: the base already builds with `errno` and `memcpy` in this file;
   - the `memcpy` length-0 guard in `qubes_data_source.c` and the NULL `parent` move in `qubes_xwayland.c`: separate problems, written up as a tracker note (TRACKER-NOTE-side-fixes.md), not folded in.
4. Tests: the repository has no unit tests (`meson.build` builds the compositor only; CI is the Qubes builder's RPM and DEB build). So there is no test commit; the branch is one fix commit, and the check is the build with the project's `werror=true` plus the live run.
5. Proof: the tree changes, so the bare-metal end-to-end run of 12 Dec (which tested the old head) is re-run with the same scripts: base, this fix, and the fix reverted, plus the normal-writer regression sizes.
6. Kind: `[bug:low]` unchanged. The unread bytes are the compositor's own memory inside the same qube, sent only when the user copies from that qube, in an experimental component not shipped in 4.3; no boundary is crossed.

Reused material: the proof scripts and harness of lane L2-e2e-gui (Claude Opus 5.5, transcript sessions ses_d96e7dac2ffel3J9zRhKH1GTpb, ses_d96891551ffeA4VIo642M3e2cA per attribution.json). No code is reused from the old head.
