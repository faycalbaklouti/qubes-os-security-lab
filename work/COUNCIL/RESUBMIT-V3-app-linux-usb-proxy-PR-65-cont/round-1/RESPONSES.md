# Responses, round 1 (shape): RESUBMIT-V3-app-linux-usb-proxy-PR-65-cont

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra. Verdict shrink, 1 blocking point. Tree reviewed: c81bf03b4ff174537a69b909617d25a621147800.
`git diff --shortstat origin/main` before: 2 files changed, 73 insertions(+), 15 deletions(-). After: 2 files changed, 75 insertions(+), 16 deletions(-).

## BLOCKING
- Detach rollback looked the backend's port map up again, so it could overwrite a map that `device_list_change` replaced while qubes.USBDetach ran (the service can disconnect the device and then fail, and usb-export clears connected-to). Accepted, fixed in the owner (outcome a): `on_device_detach_usb` now keeps the map it updated (`backend_ports`) and rolls back into it, as `on_device_attach_usb` already does. If QubesDB replaced the map meanwhile, the rollback lands in the old map and the newer state stays. The diff grows by 3 lines (the saved map needs a name); no new branch, and the change is the one the critic asked for. Amended into the fix-2 commit (55f67c5); tests commit unchanged. Unit arms after the change: each commit passes on its own (15, 15, 15, 18 tests), reverting fix 2 fails 032 and 033, reverting fix 1 fails 031 and 033. mypy clean; black reports only changes it also makes on the untouched base files. New dom0 RPM built and re-run end to end on bare metal (head arm).

## NON-BLOCKING
1. Keep the backend selection: kept.
2. One lookup per operation: done by the fix above.
3. No existing read-only helper for the listing; keep the loop and `added_assign_setup`: kept.
4. Keep all three tests; test_033 assumes no change during the RPC: kept. That assumption is exactly the failure case it checks (QubesDB unchanged, service failed); the replaced-map case is not unit-tested, because a test would only reach the guard (qubes-code-quality C4.3).
5. Verification claim: the end-to-end run on bare-metal Qubes OS 4.3.2 was part of the input facts after this round started; it is recorded in the proof README with its scope.
