# QubesOS/qubes-gui-daemon#190: decision

Decision: rewrite. Written by Claude Opus 5.5 (writer while Fable 5.2 is unavailable, 15 Dec rule), 2026-12-15.

## Thread state

Open, one commit (f1487285, base 9d1dc96), no review, no comment, no label (snapshot 2026-12-15T13:08:50Z). Nobody asked for a change, so there is no reply. The commit carries a `Co-authored-by: sisyphus-dev-ai` trailer, which the 14 Dec rules drop. The attribution record doesn't name the model that wrote the patch.

## What breaks

Pasting an image into a qube with Ctrl+Shift+V makes that qube's `qubes-guid` exit when the image is larger than 10,000,000 bytes of RGBA: all the qube's windows disappear. Clipboard images are raw RGBA, so this is any image above about 2.5 million pixels, for example a screenshot of a 2560x1440 screen (14,745,600 bytes). The default `max_clipboard_image_size` (32 MiB) lets such images through, so default settings are affected. Shown on bare-metal Qubes OS 4.3.2 with a 2560x1600 image (16,384,000 bytes): the target qube's `qubes-guid` exited on the merge base and the image arrived with the PR (old proof, `proofs/QubesOS__qubes-gui-daemon__190`).

Who: users of `main`. The image clipboard came with protocol 1.9 (Frédéric Pierret, qubes-gui-common c9b51ef and qubes-gui-daemon 216993f, 27 Sep 2026); `release4.3` doesn't have it. So nobody on a release has hit it yet, and everyone who pastes a screenshot will once it ships.

## Owner note (C1.2)

1. Owner: `double_buffer_append()` in `gui-common/double-buffer.c`. It keeps the data the daemon could not write into the vchan yet and ends `qubes-guid` when that data would exceed `BUFFER_SIZE_MAX`. `write_data()` appends every message there first, so a whole image goes through one `double_buffer_append()` call, and the per-call check `size > BUFFER_SIZE_MAX` ends the process.
2. Existing constant: `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` (qubes-gui-protocol.h, 4096 * 4096 * 4 = 64 MiB), the largest image `get_qubes_clipboard_image()` sends.
3. Sibling entry points: text paste goes through the same `write_data()`; its limit `MAX_CLIPBOARD_BUFFER_SIZE` (256,000 bytes) is far below the buffer limit. Copying from a qube to dom0 reads with `read_data()` and doesn't use this buffer.
4. Places this patch will change: the `BUFFER_SIZE_MAX` definition, and the include of the protocol header in `double-buffer.c`.

## Why not keep the PR head

The head does four things; only the first is needed for the symptom:

| Hunk | Needed? | Outcome (C3.8) |
|---|---|---|
| Raise `BUFFER_SIZE_MAX` | yes | kept, value per PLAN.md |
| Compact in place, grow geometrically | no: performance with a qube that stops reading; `main` reallocates the same way today; the PR's own proof says this path wasn't tested | (c) tracker note |
| Return early on `size == 0` (`memcpy` from NULL with length 0) | no: same on `main`, no observable effect | (c) tracker note |

Marek's own commit for this limit, 8126dae (2012, "dom0: Increase limit of send buffer. Especially useful for pasting logs from qubes-manager."), changed only this `#define`. That is the form a maintainer writes for this fix.

## Size and duplication

- `git diff --shortstat` against the PR's base: head 1 file, 33 insertions, 19 deletions; revision about 2 insertions, 1 deletion (recorded again after the code is written).
- C3.7: `BUFFER_SIZE_MAX` is defined in 1 place on base and head. `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` is reused from the protocol header, not copied.

## Must keep working (C1.5)

Text paste, a small image paste, normal window use, copy from a qube to dom0 (doesn't use this buffer), and `qubes-guid` still ending when a qube stops reading (the limit stays).

## Verification plan

No C unit-test harness exists in the repository (guide). Build the RPMs as shipped (`-Werror`), install them in a bare-metal dom0, and run the paste with two qubes whose GUI agent comes from `main`: `main` exits, the revision pastes, `main` again exits, plus the must-keep list.

## Under the 14 Dec stop

This is a non-security fix ([bug:mid]). Whether the revision is pushed now is the judge's call; the queue item says so.
