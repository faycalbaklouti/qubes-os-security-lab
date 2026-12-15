# Responses to council EXP-U39-XEN-FABLE-mail-09, round 4

Author: Claude Opus 5.5, 15 Dec 2026, 22:12 UTC. Two valid critiques (Gemini 4 Neon, Gemini 4 Carbon). The round counts as incomplete because only one family answered: GPT 6.3 Astra wrote its opening line and ended without reading anything. Both answers are taken up below; round 5 is the arbiter round. `style-check --kind mail --repo xen-project/xen --title <subject>`: 0 failures, one S6 warning on the one-line model trailer.

## Gemini 4 Neon

BLOCKING, the linked README contradicts the mail. Fixed in the proof README: the "09 only" row now says "the old guest reads all three entries as masked (`0x1 0x1 0x1`), dom0's interrupt stays `mask=1/  /0`, and the tablet is seen", and "Not covered" now names a guest with its device model in dom0, says what libxl does then (by reading), and says that for a guest with a stub domain libxl goes straight to the deassignment. I also checked the rest of the README against the mail: the shipped row now says "masks the interrupt that dom0 uses".

Owner decisions (route, sender, tag, trailer): recorded for the mail judge in the queue item.

"The cause is at staging commit": accepted. "I read the code at staging commit 217b999d4264."

The device-model hop: accepted. "By reading, libxl then asks that device model to unplug the device from the guest, and -f goes on after the QMP timeout. So the vector stays bound only if the guest doesn't finish the unplug in time."

Heavy subject in step 5: accepted. "In "xl debug-key M", dom0's IRQ for entry 0 changes from "mask=1/  /0" to "mask=1/ G/1"."

Pronouns: accepted. "After the old guest unmasked the interrupt", "The helper programs", "The helper prints".

Repetition and passives: accepted for paragraph 1 ("even once another domain owns it") and paragraph 2 ("a USB tablet that I plugged in"). The closing disclosure sentence stays as it is in all three reports.

## Gemini 4 Carbon

Verdict "ready after the non-blocking changes".

Owner decisions: recorded for the mail judge.

The README contradiction: fixed (Neon).

"The cause is at staging commit": fixed (Neon).

"only reads and writes": accepted. "After that, the old guest needs only to read and write its old MSI-X table address."

The expected-behaviour sentence: accepted, cut.

"entry 15 of the 16": accepted. "The helper programs table entry 15, the last of the 16 on this xHCI".

"then" in the libxl sentence: accepted. "it does that for any guest with a stub domain, because the PCI backend entry belongs to the stub domain and not to A itself."

Heavy subject, passive and "now" in step 5: accepted. "dom0 then doesn't see a USB device that you plug in."

The device-model hop: fixed (Neon).

CHOICE (clean up in `deassign_device()`, keep the question): noted.
