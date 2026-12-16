# Responses, council RESUBMIT-V3-gui-daemon-PR-190, round 2 (patch)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (actual model gpt-6.3-astra), 2 blocking points, CHOICE C. The code is unchanged by this round (tree `c1befca76decfd4527265f5349873d4be543a8ee`); the commit message was reworded per N8 to N10 (commit `a1ecf0e9`, same tree). `git diff --shortstat origin/main` before and after: 1 file changed, 2 insertions(+), 1 deletion(-).

## Blocking

| # | Point | Outcome |
|---|---|---|
| B1 | Regression checks incomplete: verify the installed daemon with the image limit raised to 64 MiB, and the existing queue limit before and after; keep results apart from the arithmetic | Fixed by evidence, no code change. Run `t190v3e.sh` (16 Dec) on Qubes OS 4.3.2 with dom0 RPMs built from `main`, this tree and `main` again. The 64 MiB case: with the source qube's `qubes-guid` started with `--max-clipboard-image-size=67108864`, a 4096x4096 image (67,108,864 bytes, `"successful":1` in dom0's clipboard metadata) arrived in the target qube (`DST clipboard now: IMAGE 4096x4096`) and its `qubes-guid` kept running. The queue limit, with the target qube's GUI agent stopped and 1600x1000 images (6,400,000 bytes each) pasted until `qubes-guid` exits: on `main` it exited on paste 2 (12,800,000 bytes in all; log `double_buffer_append: offset=3920, data_count=6396352, req_size=6400000`), with this tree on paste 13 (83,200,000 bytes in all; `double_buffer_append: offset=0, data_count=76799320, req_size=6400000`). The arithmetic is kept apart on the proof page: 6,396,352 + 6,400,000 + 8,192 = 12,804,544 > 10,000,000 and 76,799,320 + 6,400,000 + 8,192 = 83,207,512 > 77,108,864. Text, a 400x300 image and the copy from the source qube to dom0 worked on this tree too. |
| B2 | No before/after screenshot pair | Fixed by evidence. Full-screen screenshots of dom0 right after the 2560x1600 paste, checked by eye: on `main` only the source qube's window is left and dom0's notification still says the 16,384,000 bytes went to the target qube (`shots/190-main-2560x1600.png`); with this tree the target qube's window shows `IMAGE 2560x1600` and the image (`shots/190-rev190-2560x1600.png`). The pair goes in the PR's Testing and verification fold, the other shots on the proof page. |

A note on the run: two earlier runs of the same day were not usable, and the proof page says why (`Runs that are not used`). Before each case the new run stops every `qubes-guid` of both test qubes, restarts their GUI agents and logs that the running `qubes-guid` is the installed binary.

## Non-blocking

| # | Point | Outcome |
|---|---|---|
| N1 | Keep the change in `gui-common/double-buffer.c`, the queue owns the allocation limit; keep both hunks | Agreed, no change. |
| N2 | Reuse `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE`; no protocol bump, packaging change or new option | Agreed, no change. |
| N3 | Keep the rationale and the cost of the extra 10,000,000 bytes in the commit; call it a send-buffer allocation limit, not a bound on process memory | Agreed; the commit body already says "This raises the send buffer limit for all traffic from 10 MB to about 77 MB, also when the qube stops reading." FACTS.md keeps the same wording for the PR text. |
| N4 | Leave options A and D out | Agreed, no change. |
| N5 | Keep the build, black and microphone checks; keep the three-arm paste result and the small-image, text and copy-to-dom0 checks; no new C test framework | Agreed. The 16 Dec run (`t190v3e.sh`) has the 2560x1600 paste on `main`, the revision and `main` again, text and a 400x300 image on the revision, and every case starts with a copy from a qube to dom0. |
| N6 | Keep the subject; record the reason for the style-check WARN on `gui-common:` | Kept. The directory `gui-common/` is what changes, and the prefix is already in this repository's history: 8ab0f63 "gui-common: fix prototypes for functions with no parameters". Two other commits on this file used `double-buffer:` (4ec11ec, c441de9). The checker's list covers only recent commits. |
| N7 | Commit opening: lead with the visible symptom | Rejected for the commit message, adopted for the PR text. The commit body's first sentence already names the symptom and its trigger together ("Pasting an image larger than about 10 MB into a qube makes its qubes-guid exit, and all windows of that qube disappear."); the checker gives it only a `[low]` INFO. The PR text opens with the visible symptom (FACTS.md item 1). |
| N8 | Fewer identifiers in the cause sentence | Adopted in a1ecf0e9: "write_data() queues the whole image at once, and the send buffer refuses more than 10000000 bytes (BUFFER_SIZE_MAX)." |
| N9 | One example size instead of a second threshold | Adopted in a1ecf0e9: "Clipboard images are raw RGBA, so a 2560x1440 screenshot already takes about 15 MB." |
| N10 | Make the cost sentence explicit | Adopted in a1ecf0e9, in the critic's words. |
| N11 | Verification, proof and disclosure stay out of the commit | Agreed; they are in the PR text only. |

Choice: C, as the critic chose. The code and the tree stay as reviewed; round 3 is the shape round on tree `c1befca76decfd4527265f5349873d4be543a8ee`.
