# Responses, RESUBMIT-V3-manager-PR-487 round 3 (shape)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra, shrink, 1 blocking point ("Hold this tree"); the critic agrees no
deletion resolves it. Tree unchanged: a481f96a (2 files, +89/-7). Round 3 was the last round councils allow, so the item
was held; the orchestrator chose option 1 of PR-487/HOLD.md (accept the limitation, one more round, GRANT-ROUND-4).

## Blocking

1. `settings.py:1705-1706`: keeping the raw port id lets a device that replaces a device-specific assignment at the same
   port inherit its no-strict-reset option when the user adds it in Qube Settings. Accepted as a limitation, not fixed in
   this tree, and named in one sentence in the PR text.
   - The critic is right that Apply doesn't require opening the strict reset dialog (`settings.py:377-409`): the choice is
     shown there before Apply, but a user who never opens the dialog doesn't see it. The round-2 sentence "the user sees
     it before Apply" is narrowed to "the dialog shows it before Apply".
   - When it happens: an assignment made for one specific device (`qvm-device pci assign` with the device id) has the
     option, that device is gone, another device sits at the same port, and the user adds that device in Qube Settings.
     Live: RESUBMIT-CODE-manager-w2 live/2a-pr-head.log (15 Dec).
   - Why it is acceptable: the assignments Qube Settings creates are per port (`DeviceAssignment.new()` with only a port id,
     device id `*`, `settings.py:1642-1648`), and for those qubesd itself applies the stored options to whatever device is
     at the port. So a per-port choice that follows the port is the normal Qubes behaviour; the window's record is per port
     too. The case above is the one place where a per-device assignment meets the window's per-port view.
   - Why not the per-device fix: lane RESUBMIT-CODE-manager-w2 wrote it on 15 Dec, and its own round 4 reproduced two new
     failures: Qube Settings no longer opens for a device-only assignment that matches several devices (ProtocolError at
     window open), and two missing devices with the same label swap choices. Both are worse than the edge case, and their
     fixes grow the code. The shape round can't reach it by removal, as the critic says.
   - Against main: main can't show or clear the option for anyone (QubesOS/qubes-issues#5554), and the PR fixes that for
     every user of the option. The edge case needs a hand-made per-device assignment whose device is gone.

## Non-blocking

All notes keep the parser, the tests, the removal of the option when cleared and the baseline update after Apply. The
point that the test helper at `test_vm_settings.py:2371-2373` leaves one assignment, so no test covers the replacement
case, is right: the case is a limitation, not a behaviour the PR claims, so no test pins it. The qubesd-before-4.3.54
remark is the limitation already in FACTS.md. No change.

## Decision

Tree a481f96a stays. Next: shape round 4 (granted) on the same tree with this file as context. If it still holds, #487
stays held and nothing is queued.
