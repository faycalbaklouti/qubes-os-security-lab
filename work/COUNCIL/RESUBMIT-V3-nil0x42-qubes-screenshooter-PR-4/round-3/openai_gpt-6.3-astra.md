BLOCKING: none

NON-BLOCKING:
- The smallest fix is to stop before transfer and notify the user when geometry lookup, cropping or metadata removal fails. The diff does only that. | Keep all four status checks.
- Each `vm_screenshot` owns its transfer decision. `send-screenshot-to-active-vm:29,40-41,44-45` checks geometry, crop and strip respectively, sharing `fail` at lines 8-11. `send-screenshot-to-chosen-vm:19-23` checks its own strip operation. | Keep both strip checks. The scripts run independently.
- I searched both scripts and the repository tree for error handlers, notification helpers, constants and test fixtures. Both scripts already use `notify-send` and `die`, but neither provides a shared failure handler. | Keep the three-call helper and the single inline handler.
- No hunks, branches or tests warrant deletion. The supplied runs measure delivery, image dimensions and metadata rather than merely exercising guards. Missing ImageMagick stops the active script at crop, so its separate strip failure remains untested. | Keep the evidence scoped to the observed outcomes.
- The new `== 0` and `or` checks affect failure paths only. Destination selection, defaults, successful transfers, clipboard handling and existing tests are unchanged. | No further changes.

CHOICE: n/a

VERDICT: ship
