BLOCKING: none

NON-BLOCKING:
- The title is 73 characters before the tag, and ISSUES.md rule 2 asks for under 70. The other title rules hold: it opens with the qube the user deals with, then what goes wrong, then when (D3.3, the #10568 form), and "lowered" correctly separates it from the control run where `ro` is set first (ro-first.log). This is optional: a confirmation round shouldn't change bytes for 3 characters, and human titles often run longer than 70. | If the text changes for any other reason, drop "its": `sys-gui keeps global write access after permissions are lowered to ro [sec:low]` (69 characters before the tag).

CHOICE: n/a. The artifact offers no options. The plan already chose to file the issue first and send the PR later with `Fixes` (round 7). That fits ben's steer to let the PR carry the explanation (D3.1, B12), and the ticket stays a short pointer.

VERDICT: ready
