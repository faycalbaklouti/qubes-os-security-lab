# Responses, RESUBMIT-V3-manager-PR-487 round 4 (shape, granted by the orchestrator)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra, shrink, 1 blocking point, "Hold this tree". Tree unchanged: a481f96a
(2 files, +89/-7; final-r4.patch is byte-identical to the round-3 patch apart from the From lines).

## Blocking

1. `settings.py:1705-1706`: a device-specific no-strict-reset choice becomes a port-wide one, and a replacement device
   that fails `old.matches(dev)` is assigned with the option without the user selecting it. Not resolved. The critic
   saw the round-2 argument (per-port assignments from Qube Settings, qubesd applying their options to whatever device is
   at the port, the dialog showing the choice before Apply) in the round-3 RESPONSES.md and still holds the tree. The new
   point: the dialog asks "Which PCI devices should use the "no strict reset" option?" (`ui/devicelist.ui:20`), so it
   presents the choice per device, and naming the limitation in the text doesn't keep that choice. The critic again
   agrees that no deletion fixes it while keeping the reported fix. The grant said a block in this round holds the item
   again, so #487 stays held (option 3 of PR-487/HOLD.md). A fix needs the per-device record of option 2, which is new
   code and a new implementation lane, not a shape-round change.

## Non-blocking

All points keep the parser, both tests, the removal of the option when cleared and the baseline update after Apply. The
remark that no test covers the replacement case stands; it is the blocker itself. No change.

## Decision

Held. Nothing queued or pushed for #487.
