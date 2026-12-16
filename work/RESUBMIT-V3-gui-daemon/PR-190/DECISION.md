# QubesOS/qubes-gui-daemon#190: decision

Decision: rewrite the PR to the one-line limit change that the 15 Dec rework (lane RESUBMIT-CODE-gui-daemon-w2a) chose and tested. Written by Claude Opus 5.5 on 16 Dec 2026, as this lane's writer and the code's author. I recreated the commit from that decision; it has the same tree, `c1befca76dec`, as the build the 15 Dec lab runs used, so those runs hold for it.

## State read on 16 Dec 2026, 00:50 UTC

- Open, one commit `f14872854767` on the merge base `9d1dc9648e7f`, no review, no comment, no label, no linked issue. Nobody asked for a change, so no reply is owed.
- The head carries a `Co-authored-by: sisyphus-dev-ai` trailer, which the 14 Dec rules drop; the attribution record doesn't name the model that wrote it.
- `main` is `4d8c2519ec70` and still has `#define BUFFER_SIZE_MAX 10000000`. GitHub search finds no other PR or issue about this limit.

## What breaks

Pasting an image into a qube with Ctrl+Shift+V ends that qube's `qubes-guid` when the image takes more than about 10 MB, and all of the qube's windows disappear. Clipboard images are raw RGBA, so any image above about 2.5 million pixels is too large, for example a screenshot of a 2560x1440 screen. The default `max_clipboard_image_size` (32 MiB) lets such images through, so default settings hit it.

Who: users of `main`, the 4.4 development branch. The image clipboard came with protocol 1.9 (216993f, 27 Sep 2026) and is not on `release4.3`, so no release has the bug yet; it will ship with the feature unless fixed.

## Owner note (C1.2)

1. Owner: `double_buffer_append()` in `gui-common/double-buffer.c`. It holds what `qubes-guid` could not write into the vchan yet and ends the process when that would exceed `BUFFER_SIZE_MAX`. `write_data()` appends every message there first, so a pasted image goes through one `double_buffer_append()` call.
2. Existing constant: `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` in `qubes-gui-protocol.h` (4096 x 4096 x 4 bytes, 64 MiB), the largest image `get_qubes_clipboard_image()` sends. `xside.c` already checks images against it.
3. Sibling entry points: text paste goes through the same `write_data()`; its largest message (`MAX_CLIPBOARD_BUFFER_SIZE`, 256,000 bytes) is far below the limit. Copying from a qube to dom0 uses `read_data()` and not this buffer.
4. Places this patch changes: the `BUFFER_SIZE_MAX` definition and the include of the protocol header in `double-buffer.c`.

## Why not keep the PR head (C3.8 outcomes)

| Hunk on the head | Needed for the symptom? | Outcome |
|---|---|---|
| Raise `BUFFER_SIZE_MAX` | yes | kept, value per PLAN.md |
| Compact in place, grow geometrically | no: copying cost with a qube that stops reading, same on `main`; the head's own proof says this path wasn't tested | (c) tracker note of the 15 Dec lane |
| Return early on `size == 0` (`memcpy` from NULL with length 0) | no: same on `main`, no observable effect | (c) tracker note of the 15 Dec lane |

Marek's own commit for this limit, 8126dae (2012, "dom0: Increase limit of send buffer. Especially useful for pasting logs from qubes-manager."), changed only the `#define`. That is the shape of this fix.

## Duplication counts (C3.7)

`#define BUFFER_SIZE_MAX`: 1 place on `main`, 1 on the revision. `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` is reused from the protocol header, not copied.

## 15 Dec standards

- Tests in their own commits: no test is added; the repository has no C test harness, so it stays one commit.
- The commit builds and passes on its own: `make all BACKEND_VMM=xen` exit 0, 12 compiler calls with `-Werror`, 0 warnings; black 4 files unchanged; microphone tests 9 of 9, on `main` and on `fb77e144` (`work/logs/ci-checks.txt`, `work/logs/lint-tests.txt`).
- End-to-end proof: run `t190v3e.sh` of 16 Dec on Qubes OS 4.3.2 with dom0 RPMs built from `main`, from tree `c1befca7` and from `main` again, asked for by council round 2 (B1, B2). The 2560x1600 paste ends the target qube's `qubes-guid` on `main` and on `main` again and arrives with the revision; with the revision text, 400x300 and 4096x4096 (67,108,864 bytes, source limit raised) arrive; a target qube that stops reading ends `qubes-guid` on paste 2 on `main` and on paste 13 with the revision. Full-screen screenshots of each case. The 15 Dec runs of the same tree (lane RESUBMIT-CODE-gui-daemon-w2a) are kept on the proof page.

## Must keep working (C1.5)

Text paste, a small image paste, normal window use, copying from a qube to dom0, and `qubes-guid` still ending when a qube stops reading (the limit stays, only higher). All five were checked on the revision in the 16 Dec run (`t190v3e.sh`): text and a 400x300 image arrive, both qubes' windows stay on screen (screenshots), every copy to dom0 worked, and `qubes-guid` ended on the 13th 6,400,000-byte paste into a qube that stopped reading.

## Size

`git diff --shortstat`: PR head against its merge base 1 file, 33 insertions, 19 deletions; revision against `main` 1 file, 2 insertions, 1 deletion.
