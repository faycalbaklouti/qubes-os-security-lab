# RESPONSES, plan round 1 (critic GPT 6.3 Astra), author Claude Opus 5.5

`git diff --shortstat origin/main` before this round (prototype tree 8fd47734): 2 files changed, 136 insertions(+), 22 deletions(-). After (tree 642897d8): 2 files changed, 218 insertions(+), 22 deletions(-). The growth is the replay, the one-call-per-port check and their tests (points B1 to B3 below). None of it answers a size or duplication comment.

## BLOCKING

B1. A failed call can discard a real attachment change. **Accepted, fixed in the owner.** `on_qdb_change` now records when it held back a change of a port with a call in progress: the value differed from the cache, or the port was gone. `_release_port` runs `on_qdb_change` once more after the call when that happened, so the usual comparison in `utils.device_list_change` sends the event. A detach that fails after QubesDB already showed the device detached now ends with the device not listed and one `device-detach` (test_035). The paused case, where nothing changes, still leaves the entry as it was (test_033). The lab run adds case H: the backend's `qubes.USBDetach` runs the real detach and then exits 1.

B2. The set loses track of overlapping operations on one port. **Accepted, fixed in the owner.** `_hold_port` refuses a second attach or detach of a port while one runs, with `QubesUSBException`, so each port has one owner. Other ports are not blocked, because the key is (backend name, port id). I chose refusal over serializing: serializing needs a lock plus a second check of the attachment after waiting, and the second call would fail at the backend anyway. The bookkeeping also needs it, since a second release would find no key. Test: test_037 (a detach started during another detach of the same port is refused and never reaches the service). The lab run adds case I: two `qvm-usb detach` of one device at once.

B3. Unplug during a call. **Accepted, fixed in the owner, same code path as B1.** For a port with a call in progress, the hold keeps the cached entry even when the port is gone from QubesDB, and marks it held. After the call, the comparison runs once more and reports the removal. After a successful detach the entry is already `None`, so only `device-removed` goes out, and the caller's `device-detach` is the only detach. The removed port is not recreated. After a failed detach, removal and detach are both reported once. Test: test_036 (unplugged during a detach that succeeds: cache `{"1-2": None}`, one `device-removed`, no `device-detach` from the extension). Not reproduced on the built package: it needs the device to disappear inside the call. The lab has one gadget, so I left it to the unit test.

B4. The revised tests weaken the exception checks. **Accepted in part.** Each error has its exact class again: `USBProxyNotInstalled` for exit code 127, `QubesUSBException` for a failed detach, and `QubesVMNotRunningError` for both paused cases (test_032, test_033). **Rejected:** a separate "service was awaited" assertion. Only the mocked service raises these classes in these handlers, since the 127 translation and `QubesVMNotRunningError` come from the call itself, so the exact class already proves the service ran. The extra lines would also push the tests past the repository's test-ratio limit (118 of 120 significant lines now).

B5. The text plan names the writer but not what reviewers see. **Accepted.** PLAN.md section "Text" now lists the visible facts (the backend bug, failed and paused calls, duplicated events, and what changed), what goes into the bold Testing and verification fold (where it ran, the case table, untested scope, the proof link), which decisive lines go into the plain folds, and the trailer lines.

## NON-BLOCKING

N1. Keep the cached listing, the backend in `Port`, and no enumeration helper. **Accepted, unchanged.** The listing commit has the same content as the PR's second commit (tree 226df638 on top of main).

N2. Keep the operation state beside `devices_cache` and its lifecycle in one place. **Accepted.** `ports_in_progress` sits next to `devices_cache`. `_hold_port` and `_release_port` own the lifecycle, and `on_qdb_change` owns the hold. The handlers only call them in `try`/`else`/`finally`, so neither handler re-indents its block. `utils.device_list_change` still does all comparisons and events, and there is no backend-wide deferral.

N3. Squash, credit Ben, tests separate. Consider putting the cache-update fix before the cached listing. **Accepted, including the reorder.** The order is now (1) `q-dev: update the cache after attach or detach succeeds`, on main, where a failed call also leaves a wrong entry and the next QubesDB change sends a stray event, (2) `q-dev: list attachments from the cache again`, fbe494a and the backend fix in one commit authored by us that credits Ben, and (3) the tests. No commit in between lists a failed attach, and (2) can be reverted alone, as ben asked. Each commit passes TC_30 on its own (15, 15, 22).

N4. Reduce repeated test setup. **Accepted.** `front.qid` and `front.virt_mode` moved into `added_assign_setup`. Three helpers in TC_30 (`attach`, `detach`, `qdb_changed_by_call`) replace five copies of the event-loop call and the QubesDB mock. test_031 and the watch test stay in TC_30.

N5. Lab matrix. **Accepted in part.** Kept: the installed-package comparison (stock 4.3.6, the PR head 227e4ad, the new head, the new head without the hold), retries after unpause, a qubesd restart, and event counts. The listener prints the frontend and the port for each event, and waits after the last cycle so that late events are counted. Added cases H and I (B1, B2). **Not done:** a second port that changes during the first port's call. The lab has one USB gadget. The hold is keyed per port, so other ports go through `device_list_change` unchanged. The current main (no cached listing) is stock 4.3.6 in the table, and the PR head is the earlier cache code that ben reviewed.

N6 (W4/T7). "Every attach sends `device-attach` twice." **Accepted.** New wording: "an attach sends two events when the QubesDB watch runs before the call returns, which is the usual order on attach". The lab run without the hold will show the real count.

N7 (S3/T7). "The watch sends no event." **Accepted.** New wording: "the watch skips the attach or detach event of that port". `device-list-change:usb` still fires.

N8 (S6/T7). "Any exception skips the update, so there is nothing to undo." **Accepted, and the design changed with it (B1).** An exception skips the update, and a change QubesDB showed during the call is still passed on.

N9 (W9). **Accepted.** The fold will say "two temporary app qubes".

N10. Keep `[bug:mid]` and answer the three inline comments in their threads, with no top-level reply. **Accepted.**

CHOICE: revised A, as recorded at the end of PLAN.md.
