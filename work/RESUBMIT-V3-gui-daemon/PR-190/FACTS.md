# Facts for the text of QubesOS/qubes-gui-daemon#190 (revision of 16 Dec 2026)

For the prose writer. Written by Claude Opus 5.5 from the final diff (tree `c1befca76decfd4527265f5349873d4be543a8ee`, one commit on `main` `4d8c2519ec70`), the code it changes, the proof page and its logs. Nothing here comes from the body that is on the PR now.

Place codes: V visible text, T the bold "Testing and verification" fold, F a plain fold below it, P proof page only, X leave out. Every number is on the proof page.

The proof page is one link, written `PROOF_URL` in the text. The two screenshots are written `SHOT_MAIN_URL` and `SHOT_REV_URL`; the publisher replaces all three with permalinks.

## Title

`gui-common: raise BUFFER_SIZE_MAX to fit clipboard images [bug:mid]` (unchanged: the commit subject plus the tag). No security claim: the qube that loses its windows is the one the user pastes into.

## What breaks, cause, change (V)

1. Pasting an image larger than about 10 MB into a qube makes all windows of that qube disappear. Its `qubes-guid` exits, and the GUI agent inside the qube exits with it, so the windows stay gone until the qube is restarted. Clipboard images are raw RGBA, so a screenshot of a 2560x1440 screen (about 15 MB) is enough, and the default image limit (32 MiB) lets it through.
2. Affected: `main`, the 4.4 development branch, which has the image clipboard (protocol 1.9); `release4.3` doesn't have it. One clause at most.
3. Cause: the daemon puts the whole image into its send buffer at once, and that buffer refuses more than 10,000,000 bytes (`BUFFER_SIZE_MAX`, raised to that in 2012 for pasting logs), while the protocol allows images up to 64 MiB (`MAX_CLIPBOARD_IMAGE_BUFFER_SIZE`).
4. The change adds the largest image size to the old limit, so the largest image fits next to as much other queued data as before.
5. Limitation that changes the decision: the limit covers all queued data, so `qubes-guid` now queues up to about 77 MB, instead of 10 MB, before it gives up on a qube that doesn't read its vchan.

## Testing and verification (T: exactly five plain sentences, one per slot below, no semicolons; then the two screenshots with one line under each)

1. Where: on Qubes OS 4.3.2 in a virtual machine, dom0 RPMs built from `main`, from this commit and from `main` again were installed in turn, and two test qubes ran the GUI agent built from qubes-gui-agent-linux `main` (the image clipboard needs protocol 1.9 on both sides).
2. Before and after: pasting a 2560x1600 image (16,384,000 bytes) from one test qube into the other ended the target qube's `qubes-guid` on `main` and on `main` again, and with this commit the image arrived and the window stayed.
3. Normal use checked with this commit: text, a 400x300 image and a 4096x4096 image (the protocol maximum, with the source qube's own image limit raised to 64 MiB) pasted normally, and each copy to dom0 worked.
4. Stop reading: with the target qube's GUI agent stopped, `qubes-guid` still gave up, on the 13th paste of a 6.4 MB image instead of the 2nd.
5. Not tested, and the proof link: a GUI domain other than dom0 and the Debian and Arch packages (only the Fedora 41 dom0 RPMs were built); the full logs are at PROOF_URL.
- Screenshots: the whole dom0 screen right after the 2560x1600 paste, one line under each: `main` (SHOT_MAIN_URL, the target qube's window is gone), this commit (SHOT_REV_URL, the target qube's window shows the image).

## Decisive lines (F, one plain fold, verbatim from the run log on the proof page; the test qubes are called `source` and `target`)

```
######## main (4d8c2519)
-- 2560x1600 image (16,384,000 bytes of RGBA)
   after Ctrl+Shift+V in target: qubes-guid of target (pid 1746623) running: NO
     double_buffer_append: req_size=16384000
-- the target qube stops reading: 1600x1000 images (6,400,000 bytes each)
   round 2: pasted 12800000 bytes of images in all; qubes-guid of target (pid 1747696) running: NO
     double_buffer_append: offset=3920, data_count=6396352, req_size=6400000
######## revision (a1ecf0e9, tree c1befca7)
-- 2560x1600 image (16,384,000 bytes of RGBA)
   after Ctrl+Shift+V in target: qubes-guid of target (pid 1748788) running: yes
     DST clipboard now: IMAGE 2560x1600 targets=image/png
-- the target qube stops reading: 1600x1000 images (6,400,000 bytes each)
   round 12: pasted 76800000 bytes of images in all; qubes-guid of target (pid 1754534) running: yes
   round 13: pasted 83200000 bytes of images in all; qubes-guid of target (pid 1754534) running: NO
     double_buffer_append: offset=0, data_count=76799320, req_size=6400000
######## main again (4d8c2519)
-- 2560x1600 image (16,384,000 bytes of RGBA)
   after Ctrl+Shift+V in target: qubes-guid of target (pid 1757780) running: NO
```

## References (V, last lines)

- No issue exists for this bug, so no `Fixes` line.
- The disclosure sentence is added after the text, not by the writer.

## Leave out (X or P)

- The PR's earlier head (compaction, geometric growth, the `size == 0` return) and its history (X).
- How the test qubes were set up, the per-case restarts of their GUI agents, the SELinux module message that test builds print on 4.3.2 (same on `main`), and the runs that were not used (P).
- The 15 Dec runs of the same tree (3840x2160 image) (P).
