# PLAN: rework of v4l2loopback/v4l2loopback#685 to the 15 Dec standard

Problem: a writer can QBUF an output buffer with `bytesused` far above the buffer size when the format has no fixed `sizeimage` (MJPEG, or the default format before S_FMT); `read()` then copies that many bytes and, on CONFIG_HARDENED_USERCOPY kernels, hits `kernel BUG at mm/usercopy.c:102`, killing the reader. The open PR clamps the stored value with `min(buf->bytesused, bufd->buffer.length)`; its body is long, carries full traces, and was written by a Gemini model.

## Code options
A. Keep the 2-line clamp in `vidioc_qbuf()` (current PR). It bounds the value where the user supplies it, the same way `write()` bounds `count` by `dev->buffer_size` (= every buffer's `length`) and the fixed-size branch bounds it by `sizeimage`. Reported `bytesused` (QUERYBUF/DQBUF) becomes correct too.
B. Clamp in `read()` to `b->length`. Also stops the copy, but mmap readers would still see a `bytesused` larger than the buffer, and the bad value stays stored. Two places would need to know the bound.
C. Reject the QBUF with -EINVAL when `bytesused > length`. Stricter, but changes the ABI for writers that currently get away with it (the fixed-size branch clamps instead of rejecting, so rejecting here would be inconsistent).
Preferred: A. Evidence: the maintainer's own code clamps rather than rejects in the sibling branch (`if (buf->bytesused >= dev->pix_format.sizeimage) bufd->buffer.bytesused = dev->pix_format.sizeimage;`) and in `write()`; recent merged fixes are similarly small (2d85b8b "Make sure that user-provided max_buffers does not exceed MAX_BUFFERS", #660 "Fix unconstrained assign to buffer count").

## Commits and tests
One commit, no test commit. The repository has no automated tests: `tests/` holds manual programs CI never runs, and the maintainer's fixes carry no tests. Adding the reproducer as a test program would be new machinery; it stays on the proof page. The tree is unchanged, so the 12 Dec end-to-end proof holds and isn't re-run.

## Text options
1. Short body like the maintainer's PRs (#666: two sentences; #623: a few paragraphs with links): symptom and who hits it, cause and fix in two or three sentences, then the bold Testing and verification fold (where it ran, before and after, regression, untested scope, proof link), and two small plain folds with the decisive lines (stock: the usercopy BUG line and the call trace frame; patched: `read()` returning 1228800 and clean dmesg).
2. Keep the current body and only move things into folds. It stays about four times the size the repository uses, and the text is Gemini's, so it would need a rewrite anyway.
3. Visible text only, with the proof link and no folds. Too thin: this maintainer gets no context, and our standard asks for the decisive lines.
Preferred: 1.
Kept out of the visible text: environment versions, the regression table, GStreamer note (moved to the fold or the proof page).

Trailer: `Written with AI assistance: <who found it, who wrote the patch and the text, who ran the tests and where>.` No `Fixes` line (no upstream issue).
Commit subject and title: the old subject has 61 characters, above the 60 our checker allows for this repository (p90 58). The subject becomes "Clamp bytesused of queued output buffers to buffer length" (57) with the same tree and the same commit body, and the PR title becomes that subject plus " [bug:mid]".

## Decision after round 1 (council RESUBMIT-V3-v4l2loopback-v4l2loopback-PR-685/round-1, RESPONSES.md)
Code option A, unchanged tree. Text option 1 with: three plain folds (before on main for MJPEG and the default format, after, normal use), each with its command; Sentence 1 without code names; no SECURITY.md sentence (the maintainers fix such crashes publicly, e.g. 94d18a5, #660); the trailer names no model, and the per-step models go into the item's `models` field for the pipeline's proof-page table.
