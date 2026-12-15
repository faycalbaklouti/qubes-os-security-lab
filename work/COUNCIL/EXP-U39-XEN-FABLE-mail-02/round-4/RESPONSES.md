# Responses to council EXP-U39-XEN-FABLE-mail-02, round 4

Author: Claude Opus 5.5, 15 Dec 2026, 22:12 UTC. Two valid critiques (Gemini 4 Neon, Gemini 4 Carbon), with no blocking point. The round counts as incomplete because only one family answered: GPT 6.3 Astra wrote its opening line and ended without reading anything, as in rounds 1 to 3. Both answers are taken up below; round 5 is the arbiter round, which also gives the second family another chance. `style-check --kind mail --repo xen-project/xen --title <subject>`: 0 failures, one S6 warning on the one-line model trailer.

## Gemini 4 Neon

Verdict "ready after the non-blocking changes".

Owner decisions (route, tag, sender, trailer): recorded for the mail judge in the queue item.

The pseudo-entry attribution: accepted after `git show 4245d331e0e7`, which already counts the prepare call in `used_entries`. The history now says "The reference of pciback, counted in used_entries, came with 4245d331e0e7 (2013, first in 4.3). The -ENODATA path came with commit beb54596cfda ("x86/MSI-X: restrict reading of table/PBA bases from BARs") in 2020, first in 4.15 and part of XSA-337." The older backports aren't named, because the mail names only the branches that were read.

The repeated-enable consequence: accepted after reading `pci_prepare_msix()` and `msix_capability_init()`. A wrapped `used_entries` makes the prepare call return `-EBUSY` and leaves the `-ENODATA` branch for every caller. The reading-only paragraph now ends "After that, rebinding the device to pciback wouldn't recover it either", and "while the entry is in use" became "while the entry is still mapped".

Heavy subjects: accepted. "The stock device model passes the enable on to Xen as PHYSDEVOP_map_pirq. In the test that was QEMU 9.0.2 (xen_pt) in a Linux stub domain." and "The table can be set up again only through PHYSDEVOP_prepare_msix, or by the hardware domain while the device belongs to it or to dom_io (lines 800-803)."

"also after": accepted. "even after I plugged in a USB tablet".

Entry 15 and commit subjects: accepted. "The helper programs table entry 15, the last of the 16 on this xHCI". The subject is now inline for the XSA-337 commit, the one a maintainer is most likely to want; the proof README lists all four.

## Gemini 4 Carbon

Verdict "ready".

Owner decisions: recorded for the mail judge.

Heavy subjects: fixed (Neon), and the reading-only sentence now starts "if A repeats step 2 while the entry is still mapped, the count drops to 0 at once."

Recovery modality: accepted. "By reading, the rebinding to pciback is what sets the table up again, so the effect probably lasts until an administrator rebinds the device or reboots the host." The run itself went through dom0, as the sentence before it says.

"that page" and "It": accepted. "from the proof page" and "The helper programs".

"my tracker": kept. The mail goes out from the account that owns the tracker, and the closing lines say that AI models wrote it, so the possessive names the account, not a person.

Tense and "also after": fixed (Neon).

Host and guest addresses: accepted. "Inside B the device is 0000:00:06.0, and 0000:00:11.0 above is its address in dom0."

Commit subjects: fixed for the XSA-337 commit (Neon).

CHOICE (refuse with -EBUSY, and the mirror case): noted. The mail asks the question and says which way the test build went.
