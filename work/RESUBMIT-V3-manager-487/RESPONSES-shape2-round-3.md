# Responses, RESUBMIT-V3-manager-487-shape2 round 3 (shape, on tree 3152a54e64916d7acb9bda7a7c82220e595b2737)

Author of the code: Claude Fable 5.1 (lane RESUBMIT-V3-manager-487, resumed session). These answers: the same.
Critic: GPT 6.3 Astra, 1 blocking point, verdict "shrink". Round 3 was the cap the orchestrator set (decision of
20:42Z: "if round 3 blocks, tracker note and hold, no reopen request"), so the lane holds: nothing is pushed, posted
or queued, and no further council round was run. The point is valid; the one-condition fix it names and the test
for it were prepared on a separate branch (`v3/487-r3`, tree 510338a977a8c5498bfcbdc2576ff0cffa844492) with CI and
the test arms, so that the orchestrator can decide with the fix in hand. Tree 3152a54e itself is unchanged.

## Blocking

1. `settings.py:77-79,1666-1668,1729`: the exact-match rule for missing devices also catches the row of an empty
   port, which the client builds as an `UnknownDevice` without a device id; a port-wide assignment of that port
   matches the row but doesn't equal it, so on tree 3152a54e such a row is never shown as selected and selecting
   it writes nothing, while on `main` selecting it writes the option. Reproduced by the critic with the real
   client lookup and mocked writes. **Valid, not fixed in tree 3152a54e (a).** It is a regression against `main`
   for that one case (a port-wide assignment at a port with no device), distinct from the documented
   device-specific-assignment-at-an-empty-port case. The fix is the one the critic names: exact matching only for
   missing devices with a known id (`isinstance(dev, device_protocol.UnknownDevice) and dev.is_device_id_set`);
   the row of an empty port keeps `matches()`, so its own port-wide assignment stands for it as on `main`. One
   condition in `strict_reset_assignments()`, prepared on tree 510338a9 (fix commit +59/-30). Test: `test_609` gets
   a fifth assignment, a port-wide one of an empty port (`00_06.0`) with the option; its row (index 4) is expected
   selected at open and after the Apply and read-back of the existing flow (`[1, 4]`, then `[1, 2, 4]`). With the
   final test file, the code of tree 3152a54e fails it (`assert [1] == [1, 4]`, arm-r3prev-tree-609.log); the
   prepared tree passes all ten strict-reset tests, and `main` and the closed head's code fail as before
   (arms6.log). Full CI on the prepared tree: ci-final6.log. No live scenario: qubesd on the lab host refuses an
   assignment at a port that has no device (libvirt node device lookup), so the case is covered by the unit test
   only, like the critic's own reproduction.

## Non-blocking

- Smallest fix: agreed; the prepared change is that one condition and nothing else.
- State ownership: no change asked. The present-device path of `strict_reset_assignments()` repeats `matches()` on
  the assignments Apply already filtered with `matches()` (`:1650`): the second filter is a no-op for present
  devices and the rule has to exist for the reader anyway, which gets the unfiltered list; keeping one function
  for both callers is why it stays.
- Existing helpers: `is_device_id_set` is the client's own distinction and is what the prepared fix uses.
- Tests: `test_605` to `test_609` kept; `test_609` extended as above (test ratio stays at 120 lines, the
  style-check limit, by using `settings_window.dev_list` directly in `test_607`).
- Scope: as described; the live `device-only` scenario verifies display only, because Apply's removal pass on
  `main` can't map a device-only assignment with several devices to one device (unchanged, named on the proof
  page).

## What happens next

Held for the orchestrator (SUMMARY.md, HOLD.md and STATUS in the lane): #487 stays closed with the tracker note,
as decided; the prepared tree 510338a9, its CI and arms, and the live driver are ready should a round 4 be granted
over the cap. No reopen request is queued.
