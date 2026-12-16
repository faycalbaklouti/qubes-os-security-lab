# Plan: revision of QubesOS/qubes-gui-daemon#190 (author: Claude Opus 5.5)

## Problem

All windows of a qube disappear when the user pastes an image larger than about 10 MB of raw RGBA data into it: its `qubes-guid` exits. The daemon queues the whole image before writing it to the vchan, and that send buffer allows 10,000,000 bytes (`BUFFER_SIZE_MAX`, set in 2012 for text), while protocol 1.9 allows images up to 64 MiB (`MAX_CLIPBOARD_IMAGE_BUFFER_SIZE`, 32 MiB by default). Affected: `main`, the 4.4 development branch, which has the image clipboard; `release4.3` doesn't.

## Current PR head (f1487285, 33 insertions, 19 deletions)

Raises the limit to `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE + 65536`, and also adds in-place compaction, geometric growth and an early return for `size == 0`. The last three are not needed for the symptom (DECISION.md).

## Options

A. Keep the head. Fixes the symptom, but 52 changed lines for a one-line cause; the growth path was never tested; the extras change behaviour `main` has too.

B. Only the limit, with the head's value: `#define BUFFER_SIZE_MAX (MAX_CLIPBOARD_IMAGE_BUFFER_SIZE + 65536)` plus `#include <qubes-gui-protocol.h>`. Next to a 64 MiB image, 57,344 bytes of other queued data fit (65,536 minus the 8,192 that `double_buffer_append()` adds when it grows the buffer).

C. Only the limit, with the old limit on top: `#define BUFFER_SIZE_MAX (MAX_CLIPBOARD_IMAGE_BUFFER_SIZE + 10000000)` plus the include. Next to a 64 MiB image, 9,991,808 bytes of other queued data fit, the same room `main` has without an image.

D. Size the limit at run time from the configured `max_clipboard_image_size` (`double_buffer_init(size)`). Needs an interface change in gui-common and its caller; no gain for the symptom.

## Trade-offs

The limit is shared by all queued data, so B and C both raise it for all traffic, not only for images: before `qubes-guid` gives up on a qube that falls behind, it may now queue up to 67,174,400 bytes (B) or 77,108,864 bytes (C) instead of 10,000,000. These are buffer allocation limits, not peak memory: `double_buffer_append()` allocates the new buffer before it frees the old one, and the paste path holds its own copy of the image while it sends it. C permits about 10 MB more queued data than B when the qube falls behind. In exchange, C keeps today's room for other data next to the largest image, while B leaves 57 KB for everything else queued at that moment. A and D add code the symptom doesn't need (C3.1, C3.2).

## Recommendation: C

- Marek's own commit for this limit, 8126dae (2012, "dom0: Increase limit of send buffer. Especially useful for pasting logs from qubes-manager."), changed only this `#define`. It shows the shape of the fix (the number alone), not a preference between B and C.
- The code skill's C2.4 asks for no hardcoded number where a named constant exists, and `xside.c` already checks images against `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` (lines 1152, 1486, 4863, 5011); C reuses that constant and keeps the old number visible.
- C3.3 of the code skill: nothing beyond the bug. C keeps the room `main` leaves for other data; B shrinks it whenever a large image is queued.

## Code and message

One commit on `main` (4d8c2519), author faycalbaklouti, no trailer, subject `gui-common: raise BUFFER_SIZE_MAX to fit clipboard images` (unchanged, so the title keeps its text). The body says what breaks, why (one append of the whole image against a limit below the protocol's), the change, why the old 10000000 bytes stay on top, and that the shared limit rises for all data. No issue exists, so no issue line.

## Tests and proof

No C unit tests exist; CI builds with `-Werror` and runs black. Build `main` and the revision in a Fedora 41 container with `qubes-gui-common-devel` 4.4.0 (protocol 1.9), plus black and the microphone tests. End to end, the existing runs of 15 Dec cover the same tree (`c1befca7`): Qubes OS 4.3.2 (Xen 4.19.6) with dom0 RPMs built from `main`, from this tree and from `main` again, and two throwaway qubes with `qubes-gui-agent` 4.4.2 from qubes-gui-agent-linux `main`. There a 2560x1600 paste ends `qubes-guid` on `main` and on `main` again and arrives with the revision; with the revision 3840x2160 (33,177,600 bytes), 400x300 and text arrive; the copy from the source qube to dom0 works in every arm.

Not run, worked out from the code only: a 64 MiB image with the feature raised (67,117,056 bytes needed, under both limits), and a qube that stops reading (the same check ends `qubes-guid`, now above 77,108,864 bytes). No screenshots: the guide asks for them for visible window, border or tray changes, and this change draws nothing differently; the proof page links the earlier bare-metal screenshots of the same paste failing.

## Left out

Compaction, geometric growth and the `memcpy` from NULL with length 0: also on `main`, not shown to matter; tracker notes of the 15 Dec lane.

## After council round 1 (GPT 6.3 Astra, CHOICE C)

The critic's three blocking points were about accuracy, and all three changed this text, not the code: the shared limit, allocation limits instead of memory figures, and claims limited to what ran. Choice: C, as planned; tree `c1befca7` unchanged. RESPONSES.md in the round folder answers each point.
