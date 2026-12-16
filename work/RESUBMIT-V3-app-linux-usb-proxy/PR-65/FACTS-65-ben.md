# Facts: ben-grande's questions on QubesOS/qubes-app-linux-usb-proxy#65 (16 Dec 2026)

Collected by Claude Opus 5.5 (this lane) from the code, not from memory. Every result below has its log in the proof folder (proof-for-publish/QubesOS__qubes-app-linux-usb-proxy__65-cache-review/, PROOF_URL in the texts).

## What ben asked
- Inline comment 4950078642 (17:16 UTC) on `on_device_list_attached`: "So we are missing a `domain-delete` handling for dropping the device from the cache? `domain-delete` and maybe other events also."
- Review 6376499969 (17:20 UTC): (1) check whether his other changes in this repository caused other issues, especially cache-related ones; (2) marmarek reverted the commit to get the fix out fast, not to avoid #65, so it is fine to reopen and continue.
- Context: marmarek reverted fbe494a ("Query attachments from cache") on main as 9d4e53d on 15 Dec because `qvm-usb ls` showed nothing attached (his comment on #58, 4923444159; openQA TC_20_USBProxy_core3). On #65 (12:22 UTC) he told ben that #65 is a proposed fix if he wants to restore the cache.

## The cache (code at 4591e95, the last commit with fbe494a)
- `devices_cache` maps a backend qube's name to `{port_id: frontend qube or None}`.
- Written by: `on_domain_init_load` (domain-init: empty; domain-load: from QubesDB `connected-to`), `utils.device_list_change` on every `domain-qdb-change:/qubes-usb-devices` (replaces the backend's entry with what QubesDB says), `on_device_attach_usb` (sets the frontend before calling qubes.USBAttach), `on_device_detach_usb` (sets None before calling qubes.USBDetach), `on_domain_shutdown` (backend: `device_list_change(self, {}, ...)` empties its entry and fires device-detach; frontend: core-admin's `utils.detach_attached_devices_on_shutdown` sets its entries to None), `on_qubes_close` (clears).
- fbe494a made `on_device_list_attached` read attachments from this cache instead of each backend's QubesDB.

## Answer to the inline question (domain-delete and other events)
- domain-delete needs no handling. qubesd removes only a halted qube: `VMCollection.__delitem__` in qubes-core-admin (qubes/app.py) raises `QubesVMNotHaltedError` before it fires `domain-delete`. So `domain-shutdown` has always run first, and it already clears both sides (above).
- Left over after deleting a backend: an empty dict under its name. domain-init resets it if a qube with that name is created again. Harmless.
- Checked with a scratch test on the reverted cache code 4591e95 (and on the fixed branch): shut down, then delete, the backend: cache `{'sys-usb': {}}`, nothing listed for the frontend. Same for the frontend: its entry becomes None. Log: shutdown-then-delete.log.
- Other events: a qubesd restart rebuilds the cache on domain-load, which core-admin fires only after every qube is loaded (qubes/app.py `load()`), so frontends resolve. Device plug, unplug and a new device on a reused port arrive as QubesDB changes and go through `device_list_change`.

## What the reverted cache code does miss (all in fbe494a's use of the cache)
1. Frontend in the Port: `on_device_list_attached` built `Port(vm, ...)` with the frontend, so `qvm-usb detach` failed ("Device sys-usb:1-1 not connected to VM front-vm") and `qvm-usb ls` matched nothing. This is what #65 fixed.
2. Failed attach not undone: `on_device_attach_usb` writes the frontend into the cache before qubes.USBAttach and never resets it when the call fails. With listing from the cache, a failed attach (most commonly a qube without qubes-usb-proxy, exit code 127, "qubes-usb-proxy not installed in the VM") leaves the device listed as attached to that qube.
3. Failed detach not undone: `on_device_detach_usb` sets None before qubes.USBDetach and never restores it when the call fails. The device stays attached but is no longer listed, and a second `qvm-usb detach` is refused as "not connected".
- Before fbe494a the cache only fed event diffs and the next QubesDB change corrected it; listing read QubesDB directly, so 2 and 3 did not show.

## Tests (repository's own TC_30_USBProxy_core3 fixtures)
- test_031_detach_from_backend: detach calls qubes.USBDetach in the backend. On 4591e95: ERROR, QubesUSBException "Device sys-usb:1-1 not connected to VM front-vm".
- test_032_failed_attach_not_listed: attach fails with exit code 127; the device must not be listed as attached. On 4591e95: FAIL, the device is listed.
- test_033_failed_detach_still_listed: detach fails; the device must still be listed, with the backend's port. On 4591e95: FAIL, listed with the frontend's port.
- All three fail on 4591e95 and pass with the fixes (18/18). Reverting the undo fix makes 032 and 033 fail; reverting the backend fix makes 031 and 033 fail. Each commit of the branch passes the 15 existing tests on its own; main 9d4e53d passes its 15. Log: unit-arms.log.
- Run on a build host (Ubuntu, Python 3.12.3) with qubes-core-admin main fb2b66d and qubes-core-qrexec main af10573 on PYTHONPATH, no qube involved. Not yet run end to end on Qubes OS (that run is for the continuation branch).

## Point 1: ben's other changes in this repository
- Merged PRs by ben-grande: #56 "Cache device information from hwdata" (commits a0f4b05 and a9dc337 "Blacken qubesusbproxy") and #58 "Avoid use of startwith in a large loop" (c607f41, plus fbe494a "Query attachments from cache"). #57 was closed without merge.
- Problems found only in fbe494a (the three above).
- a9dc337: the AST of core3ext.py and tests.py is identical before and after, so no behaviour change.
- c607f41: the parsed table is identical before and after on usb.ids version 2024.03.18 (3423 vendors, 20464 devices). Log: usb-ids-parse-compare.log.
- a0f4b05: no problem found. It keeps the parsed usb.ids table for the life of the qubesd process.

## Point 2 and the design question
- ben says it's fine to reopen #65 and continue.
- The cache is no longer on main, so #65 can go two ways. Question for ben: should #65 bring the cache back with these fixes, or would he rather restore it himself and have #65 rebase on it?
- Ready, not pushed: a branch on main with his fbe494a unchanged (his authorship), the backend fix, the undo-on-failure fix, and the three tests in their own commit. Diff against main: 2 files changed, 75 insertions(+), 16 deletions(-). The detach rollback writes into the port map it updated, like attach, so a QubesDB refresh during the call is not overwritten (shape round 1).

## Disclosure
- Review of the cache code and ben's commits, the tests, the branch: Claude Opus 5.5. Reply texts: prose_writer.py (model in its MODEL.txt). Cut-only check: council.py critic (model in the round's SUMMARY.md).
