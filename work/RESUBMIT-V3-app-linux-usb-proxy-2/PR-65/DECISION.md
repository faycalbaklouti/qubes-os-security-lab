# DECISION: QubesOS/qubes-app-linux-usb-proxy#65 (revision for ben-grande's review of 17 Dec 2026)

Decision: **rewrite**: the code ben reviewed changes, the commits are squashed and reordered, and the tests are reworked. Writer: Claude Opus 5.5 (this lane, transcript /srv/lanes/RESUBMIT-V3-app-linux-usb-proxy-2/out.jsonl, 579 of 579 assistant messages claude-opus-5-5).

## What ben asked (review 6388377284, 17 Dec 09:30 UTC)
1. r4959885534, attach (and r4959889468, detach): "Invalidate the cache in any exception that happens. `QubesVM.run_service` can raise `QubesVMNotRunningError` if domain is paused."
2. r4959935515: "I don't like that the cache changed before the attach/detach is really made. Can you avoid the duplicated events?"
3. Review body: "It is fine to squash the first and second commits together, so if something happens, Marek has to revert a single commit."
Asked for: all three. Not asked for: anything else. The extra handling below (the comparison after the call, the one-call-per-port check) is needed so the new hold is correct. The council raised those cases (C3.8 (a): fixed in the owner).

## Owner note (C1.2)
1. Owner: `USBDeviceExtension`, which holds `devices_cache`. `on_qdb_change` turns QubesDB changes into the cache and into events, through core-admin `utils.device_list_change`. The attach and detach handlers own the qrexec call.
2. Existing helpers: `utils.device_list_change` and `compare_device_cache` (the comparison and the events, reused unchanged), and the TC_30 fixtures `added_assign_setup`, `get_qdb`, `TestQubesDB` and `AsyncMock`.
3. Siblings: `on_domain_shutdown` and `detach_attached_devices_on_shutdown` write the cache directly and are unchanged.
4. Places this patch changes: `__init__` (the in-progress map), `on_qdb_change` (the hold), `_hold_port` and `_release_port` (new, two callers each), and the attach and detach handlers (update in `else`, release in `finally`).

## Why this design
- The cache was set before the call only so the QubesDB watch, which usually runs during the attach call, would not send a second event (a505ce71, marmarek 2019). Setting it after the call with no hold doubles the attach events: live, 10 instead of 5 in 5 cycles.
- The hold keeps that port's cached value while its call runs. On success the handler sets the new value. Whatever QubesDB showed meanwhile then goes through the same comparison once (`_release_port`). So a failed call that still detached, or an unplug, is reported once, and nothing is undone blindly. A second call on the same port is refused, because the bookkeeping has one owner per port.
- Options rejected: keeping the early update with a rollback (ben dislikes it); updating after the call with no hold (duplicate events); deferring all QubesDB processing of the backend (delays its other ports).
- Shape round 3 removed my round-2 addition that held an uncached port as unattached. It made a busy port look free to the auto-attach path. The known limit that remains is one extra `device-attach` when an attach starts in the milliseconds between a plug and the watch, as before.

## Commits (base main 9d4e53d)
1. `q-dev: update the cache after attach or detach succeeds` (tree 86a6ae6f). It stands on its own on main, where a failed call leaves a wrong entry and a stray event later.
2. `q-dev: list attachments from the cache again` (tree f23d6ed8): fbe494a (Ben Grande) with the backend fix written by Claude Opus 5.5 in lane RESUBMIT-V3-app-linux-usb-proxy (attempt-2/out.jsonl, claude-opus-5-5), in one commit authored by us, so it can be reverted alone.
3. `q-dev: add tests for attachments listed from the cache` (tree 642897d8): tests 031 to 037.

## Size (C3.1, C6.4)
- `git diff --shortstat 9d4e53d`: PR head 227e4ad gave 2 files changed, 75 insertions(+), 16 deletions(-). This revision gives 2 files changed, 218 insertions(+), 22 deletions(-), with 69 changed non-test lines and 118 test code lines. The review asked for new behaviour, not a smaller diff. The growth is the hold, the comparison after the call, the refusal and their tests.
- Duplication (C3.7): the cache write per handler is 1 place on base and 1 on head (moved after the call). The hold, the release and the refusal are 1 place each, shared by both handlers. No copied blocks (style-check shape: no prod-copy or test-copy).

## Council
- Code item RESUBMIT-V3-app-linux-usb-proxy-2-PR-65:
  - plan round 1: blocking, 5 points, answered (design revised);
  - patch round 2: blocking, 1 point, answered;
  - shape round 3 on tree 39411d8b: shrink, 2 removals applied, giving tree 642897d8.
  - It needs shape round 4 on 642897d8 (GRANT-ROUND-4 from the orchestrator).
- Body item -body: prose round 1 clean. Replies -reply-attach, -reply-detach and -reply-events: reply round 1 clean.
