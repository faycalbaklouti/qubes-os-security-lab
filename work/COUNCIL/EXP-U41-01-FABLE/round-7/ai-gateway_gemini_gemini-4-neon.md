BLOCKING: none

NON-BLOCKING:
- README.md line 138, "the first lines of each live log say `ksm_run=0`" (T7): adding `live/kvm-host-ksm.log` into `live/` makes "each live log" literally cover a host log whose output is `1` rather than `ksm_run=0` | Narrow the wording so it refers specifically to the dom0 live-run logs rather than every log under the live directory.
- README.md line 138, "It was on at the KVM host, read there after the runs" (W7): splitting the KSM sentence in round 7 left the opening pronoun referring back to KSM across the intervening post-colon clause about the live logs | Name KSM directly as the subject of that sentence instead of starting it with a pronoun.
- README.md line 3, "applied at its head b4f3f4ce" (T7): calling `b4f3f4ce` the pull request's head will become outdated once the author of QubesOS/qubes-core-admin#1013 pushes the announced rework | Refer to that hash as the tested commit of the pull request rather than calling it the head, or tie the head reference to the date it was checked.

CHOICE: n/a

VERDICT: ready after the non-blocking changes
