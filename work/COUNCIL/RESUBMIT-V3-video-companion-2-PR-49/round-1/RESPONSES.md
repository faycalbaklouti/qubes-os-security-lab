# Responses, council RESUBMIT-V3-video-companion-2-PR-49 round 1 (plan)

Author: Claude Opus 5.5 (writer gate; Fable 5.2 unavailable at lane start). One critic answered, GPT 6.3 Astra, with 2 blocking points.

`git diff --shortstat origin/main` (non-test file only, `core3ext/qvc/__init__.py`):
- before the round: `1 file changed, 8 insertions(+), 20 deletions(-)` (commit `f2ad487`);
- after it: `1 file changed, 8 insertions(+), 20 deletions(-)` (commit `64ee484`). Only the `parent_re` pattern changed; the size is the same. The test commit `01f07ac` adds 20 lines to `tests/qvctests/integ.py`.

## BLOCKING

1. "`[0-9.]{1,15}` accepts malformed USB paths such as `usb:2-.`, `usb:2-1..2` and `usb:2-1.`." Accepted, fixed in the owner (`parent_re`), no new branch. The pattern now mirrors the USB extension's own port grammar (`usb_device_re = r"^[0-9]+-[0-9]+(_[0-9]+)*$"` in qubes-app-linux-usb-proxy `core3ext.py:109`, QubesDB form with underscores) in the dotted port-id form, with bounds: `rb"\Ausb:[0-9]{1,2}-[0-9]{1,3}(\.[0-9]{1,3}){0,5}\Z"`. Checked in Python: `usb:2-1`, `usb:1-1.4`, `usb:3-1.2.3.4.5` and `usb:63-255.255.255.255.255.255` match; `usb:2-.`, `usb:2-1..2`, `usb:2-1.`, `usb:2-1\n`, `usb:2-1+x`, a 60-digit identifier, `webcam:dev-video0`, `nocolon` and `pci:...` don't. The longest match makes a 45-byte QubesDB path, below `QDB_MAX_PATH` (64).
2. "Run the existing integration suite on `main` and the branch with a template that actually has QVC installed." Accepted. The template clone gets the VM package built from `main` (`qubes-video-companion.spec.in`, Fedora 44), installed with dnf through the updates proxy, instead of only the feature set by hand. The live run uses `test_021_webcam_qvm_device`, `test_022_webcam_qvm_device_resolution` (both go through the dom0 extension this patch changes) and the new `test_023` on the `main`+test package, the branch package, and `main`+test again. `test_010` and `test_020` don't use the extension; they run once on the branch for information if time and memory allow. Skips (for example `vivid` not loadable) are recorded as skips, not passes.

## NON-BLOCKING

3. Keep validation in `_get_parent_device()` and `formats`, raw-bytes match before decode, drop `_sanitize` and `string`. Agreed, unchanged.
4. Silent return for an invalid parent. Agreed, unchanged.
5. `errors="replace"`, one rejection branch. Agreed, unchanged.
6. "A failure on the first malformed parent can mask the other two failures on the baseline." Accepted for the record: the installed-package cases run each value alone and record each exception separately; the test stays one test in the existing fixture.
7. Subjects and `Fixes` line. Kept. The fix body now says why USB only ("This is all the udev handler writes, and a USB device has no parent of its own").
8. Plan sentence crowded with identifiers. Accepted for the public text: the body is written from FACTS.md by prose_writer.py, which will open with the listing failure in words.
9. "a qube can only stop dom0 from listing webcams" overclaims. Accepted. The 12 Dec trace also shows an attach attempt that read formats ("Got empty response from qubesd"). The wording is now: the demonstrated effect is that dom0 can't list the qube's webcams, and attaching one that reads formats fails too; both are denial of service, so the kind stays `bug`, priority `low` as on QubesOS/qubes-issues#11381 (`P: minor`).
10. Body shape. Agreed: the body follows D2.1-D2.6 and is written in its own council item.

Choice recorded in PLAN.md: C with the corrected USB grammar and the existing-suite regression run.
