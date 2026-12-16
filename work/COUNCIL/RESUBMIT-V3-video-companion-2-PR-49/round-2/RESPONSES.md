# Responses, council RESUBMIT-V3-video-companion-2-PR-49 round 2 (patch)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra, `RESULT: clean`, 0 blocking points.

`git diff --shortstat origin/main` before the round: `2 files changed, 28 insertions(+), 20 deletions(-)` (`64ee484` + `01f07ac`); after it: the same (`49535aa0` + `a281b9ff`). Only the commit messages changed; tree `7d9f2b5ade4b8a0585ba6b6c333d21d9b583f9be` before and after.

## NON-BLOCKING

1. Keep the validation in `_get_parent_device`, the missing-parent behaviour and the removal of `_sanitize`. Agreed, unchanged.
2. Keep `errors="replace"` and the single warning branch. Agreed, unchanged.
3. "The first exception on the base masks the other two. It would also pass if every USB parent were discarded." Accepted as a point for the live run, not the test: the installed-package run writes each value alone and records each exception separately, and its valid `usb:2-1` control (with the USB device present in the backend's QubesDB) must show the parent's details. Adding that control to the test would need the USB extension's QubesDB layout in this repository's test, which the fix doesn't touch. The test stays one test in the existing fixture.
4. Fix message, S6: split the symptom from the examples. Fixed: "Malformed webcam entries in a qube's QubesDB make qubesd fail to list webcams. A parent can point back to the webcam itself or lack a colon, and a format can contain non-ASCII bytes."
5. Fix message, W7/T7: imprecise antecedent. Fixed: "The udev handler publishes only USB parents, and the USB extension doesn't look up another parent, so the lookup can't recurse."
6. Test message, W1/S3. Fixed: "Check that listing webcams ignores parents that point back to the webcam or lack a colon, and skips non-ASCII formats."
7. Subjects, `tests:` prefix, `Fixes` line. Kept. `style-check --kind commit-msg` on the new messages: 0 failures, 0 warnings each (one `[low]` INFO on the first sentence's subject, re-read and kept: "Malformed webcam entries in a qube's QubesDB" is six words, under the S2 limit of eight).

The body is written later from FACTS.md under its own council item, `RESUBMIT-V3-video-companion-2-PR-49-body`.
