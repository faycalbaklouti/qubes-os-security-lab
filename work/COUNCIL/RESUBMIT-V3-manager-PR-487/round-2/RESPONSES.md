# Responses, RESUBMIT-V3-manager-PR-487 round 2 (shape)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra, shrink, 1 point, which the critic says no deletion can resolve. Tree
unchanged: a481f96a (2 files, +89/-7).

## Blocking

1. Keeping the raw port id lets a device that replaces another at the same port inherit no-strict-reset. Rejected, with
   evidence, and stated as a limitation in the text.
   - When it happens: an assignment made for one specific device (qvm-device pci assign creates those, with the device
     id) has the option, that device is gone, another device sits at the same port, and the user adds that device in
     Qube Settings. Live: RESUBMIT-CODE-manager-w2 live/2a-pr-head.log (the new assignment got the option, and the
     dialog showed the device selected, so the user sees it before Apply).
   - Why it is acceptable: the assignments Qube Settings creates are per port, not per device (DeviceAssignment.new()
     with only a port id, device id "*"), and for those qubesd itself applies the stored options to whatever device is at
     the port. The window's record is per port too; the case above is the one place where a per-device assignment meets
     the window's per-port view.
   - Why not the per-device fix: lane RESUBMIT-CODE-manager-w2 wrote it on 15 Dec, and its own round 4 reproduced two new
     failures: Qube Settings no longer opens for a device-only assignment that matches several devices (ProtocolError at
     window open), and two missing devices with the same label swap choices. Both are worse than the edge case, and the
     fixes grow the code. The shape round can't remove its way to it either, as the critic notes.
   - Against main: main can't show or clear the option for anyone (QubesOS/qubes-issues#5554). This PR fixes that for
     every user of the option and leaves one edge case, visible in the dialog, which the description names.

## Non-blocking

All notes keep the parser, the tests and the rest; the remark about qubesd before 4.3.54 is the limitation already in
FACTS.md. No change.

## Decision

Tree a481f96a stays. Next: shape round 3 on the same tree with this file as context; a block there stops the item with
this reason recorded.
