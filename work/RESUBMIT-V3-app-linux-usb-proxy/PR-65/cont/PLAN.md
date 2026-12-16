# PLAN: QubesOS/qubes-app-linux-usb-proxy#65, continuation (code and text)

Author: Claude Opus 5.5 (this lane). Maintainer decision already made: ben-grande on #65 (review 6376499969, 16 Dec 17:20 UTC) "it is fine to reopen this issue and continue on it", and on qubes-core-admin#855 (18:31 UTC) "After .../pull/65 finishes, see the events to invalidate the cache". marmarek on #65 (12:22 UTC): "@ben-grande if you want to restore cache, here is a proposed fix for your previous approach."

## Options
A. #65 brings the cache back: ben's fbe494a unchanged, then the backend-Port fix, then the undo-on-failure fix, then the tests in their own commit. Force-push onto the PR branch, based on main 9d4e53d. (chosen: what ben said, and what marmarek called #65)
B. #65 carries only the two fixes and waits for ben to restore the cache himself, then rebases. (rejected: ben answered that we continue here; B leaves #65 with nothing to apply on main)
C. Re-add the cache with a different design (event-driven invalidation in core-admin). (rejected: ben is drafting that in qubes-core-admin#855 and asked to take the events from this PR; out of scope)

## Code (already written, shape round 2 clean on tree 30078581ca317da59eab9275ae63d926fcf9a918)
- Owner of the state: `devices_cache` in USBDeviceExtension; written by the attach and detach handlers. The rollback lives in those handlers, next to the write it undoes, in the same port map. No new helper, no second lookup.
- `on_device_list_attached` builds the Port from the backend the cache entry belongs to.
- Tests in TC_30_USBProxy_core3 with its fixtures (`added_assign_setup`, AsyncMock), own commit, after the fixes because they need them.
- Size: 2 files, +75 -16 against main; the old PR head was +40 -2 against 4591e95, but it fixed code main no longer has. Most of the +75 is ben's commit and the 60-line test commit.

## Text
- Title: `q-dev: restore the attachment cache with backend and rollback fixes [bug:mid]` (title.txt) (tag kept; the fixes are functional bugs, no security impact).
- Body by prose_writer.py from FACTS.md, the diff and three maintainer bodies of this repo (#55, #62, #64): short what and why (cache back as ben said, the two fixes), then the bold Testing and verification fold (3-5 sentences, perf3bm runs), then plain folds with the decisive lines, then `Related to QubesOS/qubes-issues#11379`, then the disclosure sentence added by me.
- A reply_file is not needed: ben's questions get their own items (inline reply queued as -PR-65-ben-inline; a follow-up comment -PR-65-ben-comment-2 posted after the push). The event answer stays in his review thread, not in the body.

## Risks
- Force-push replaces history on an open PR: GitHub keeps the old commits; the push note says so. The base is unchanged (main).
- The cache-only arm is a rebuilt package (4.3.8 version string from the main spec); stock is the signed 4.3.6.
