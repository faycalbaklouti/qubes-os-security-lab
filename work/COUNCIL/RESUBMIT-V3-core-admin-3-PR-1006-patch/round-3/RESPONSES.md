# Responses to patch round 3 (RESUBMIT-V3-core-admin-3-PR-1006-patch), critic GPT 6.3 Astra

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3). This was the third and last patch round. It still had one blocking point, so the item is held for the orchestrator (skill step 5; the brief's "a block in round 3 stops this PR"). The answers below describe the tree prepared after this round, `refs/held/1006` (tree 9a8323dc67170ac6dca81f01ca51a23a6e1c699f). No council round has reviewed that tree.

Shortstat against main fb2b66d8: before this round +308 -21 (tree 462a9d0c; 144 changed lines outside tests); after it +279 -21 (tree 9a8323dc; 127 outside tests).

## Blocking

1. A small decrease of maxmem left a qube above its new maximum. Accepted, fixed in the owner. The raised-maximum check became `dom.mem_max != dom.balanced_max` in the significance loop, so a maximum that changed in either direction since the balance that set the target is applied at once. It also covers a domain that was never balanced, because `balanced_max` is still None for it. That made the first-read initialisation in `refresh_mem_actual()` and the separate first-report exception redundant, and both were removed. `test_003` (in the first commit, which passes on main) now checks the 2000 to 2064 MiB raise with no balance before it, a second raise to 2128 MiB, and a decrease back to 2064 MiB, each with its exact target. Mutations on the held tree: dropping the check fails six tests, and testing only `balanced_max is None` fails `test_003`.

## Non-blocking

- The worker test hangs instead of failing when the deadline clear is removed. Open: the next lane can bound the loop in the test, as the critic suggests.
- `except Exception` at the worker boundary. Kept the file's bare-except pattern, the same as round 2.
- Commit message wording: taken where it still applies to the held tree (commits 1 to 3 rewritten, "a change of maxmem in either direction", the XSWatcher sentence; the reservation sentences are gone, see the shape round).
- Pressure behaviour. A changed maximum now forces a balance under memory pressure too. That is the condition the critic described for a raise, and the next round must judge it.
