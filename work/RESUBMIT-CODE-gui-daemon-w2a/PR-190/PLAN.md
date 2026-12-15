# Plan: revision of QubesOS/qubes-gui-daemon#190 (author: Claude Opus 5.5)

## Problem

Pasting a clipboard image larger than 10,000,000 bytes of RGBA into a qube ends that qube's `qubes-guid`, and its windows disappear; with the default 32 MiB image limit, a screenshot of a 2560x1440 screen is enough. `write_data()` appends the whole image to the double buffer in one `double_buffer_append()` call, whose `BUFFER_SIZE_MAX` (10,000,000, set in 2012 for text) is below the protocol 1.9 image limit `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` (64 MiB).

## Current PR head (f1487285, 33+/19-)

Raises the limit to `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE + 65536` and also adds in-place compaction, geometric growth and an early return for `size == 0`. The last three are not needed for the symptom (DECISION.md).

## Options

A. Keep the head. Fixes the symptom, but 52 changed lines for a one-line cause; the growth path was never tested; two of the three extras change behaviour that `main` has too.

B. Only the limit, with the head's value: `#define BUFFER_SIZE_MAX (MAX_CLIPBOARD_IMAGE_BUFFER_SIZE + 65536)` plus `#include <qubes-gui-protocol.h>`. The largest image fits; next to it, other queued data must stay under about 57 KB (64 KiB minus the 8 KiB slack `double_buffer_append()` adds). On `main` the room for other data is 10 MB. With the default 32 MiB image limit there is 32 MiB of room anyway.

C. Only the limit, keeping today's budget for everything else: `#define BUFFER_SIZE_MAX (MAX_CLIPBOARD_IMAGE_BUFFER_SIZE + 10000000)` plus the include. Everything that fits on `main` still fits next to the largest image. A qube that stops reading can make its `qubes-guid` hold up to about 74 MB before it exits, instead of about 64 MB with B and 10 MB on `main`. The daemon already holds a second copy of the image while it sends it.

D. Size the limit at run time from the configured `max_clipboard_image_size` (`double_buffer_init(size)`). Needs an interface change in gui-common and its caller; no gain for the symptom.

## Choice and evidence

C. Marek's own commit for this limit (8126dae, "dom0: Increase limit of send buffer. Especially useful for pasting logs from qubes-manager.") changed only this `#define`; the repository guide says to use the `MAX_CLIPBOARD_*` constants rather than numbers; C3.1 and C3.3 ask for the smallest change and nothing beyond the bug. C keeps what `main` allows for other data unchanged, B shrinks it, so C changes less beyond the bug. If the critics prefer B's tighter memory bound, B is the fallback: same size, same test.

## Code and message

One commit on `main` (4d8c2519), author faycalbaklouti, no trailer:

    gui-common: raise BUFFER_SIZE_MAX to fit clipboard images

Subject unchanged, so the PR title stays. The body says what breaks (the image size, the exit, the windows), why (one append of the whole image against a limit below the protocol's), and the change. No issue exists for it, so there is no issue line. Wrapped at 72.

## Tests and proof

The repository has no C unit tests; CI builds with `-Werror`. Build the RPMs from `main` and from the revision in a Fedora 41 container as shipped, install them in a bare-metal Qubes OS 4.3.2 dom0 under the lock, two throwaway qubes with `qubes-gui-agent` built from `main` (image clipboard). Arms: `main` (2560x1600 paste: `qubes-guid` exits), revision (image arrives), `main` again (exits). Regression with the revision: a small image, text, normal windows. Stock packages restored, `rpm -V` clean.

## Left out (tracker notes)

The compaction and growth path, and the `memcpy` from NULL with length 0: both also on `main`, neither shown to matter.
