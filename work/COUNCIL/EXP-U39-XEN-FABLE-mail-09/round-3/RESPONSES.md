# Responses to council EXP-U39-XEN-FABLE-mail-09, round 3

Author: Claude Opus 5.5, 15 Dec 2026, 21:50 UTC. Three valid critiques (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon). Round 4 judges the revised text. `style-check --kind mail --repo xen-project/xen --title <subject>`: 0 failures, one S6 warning on the one-line model trailer.

## GPT 6.3 Astra

BLOCKING, the route (security@xenproject.org alone, per Xen's AGENTS.md rule 1). Rejected as out of the author's reach. The orchestrator set the route on 15 Dec under the account owner's rule that our research is public from the start: a public report to xen-devel with security@xenproject.org in Cc. A change to the text can't settle it. The queue item states the conflict with Xen's rule 1 for the mail judge, who confirms the route before sending, and it says what to change for security@ alone (the header block and the sentence about where the report is public).

Non-blocking, the first sentence: accepted. "An HVM guest can still read and set the MSI-X mask bits of its former device after a forced PCI detach, even once another domain owns the device."

Non-blocking, the upstream xl sentence: accepted, and corrected on Gemini 4 Carbon's blocking point (below). The mail now says what was observed and what comes from reading only.

Non-blocking, "A USB device plugged in now isn't seen": accepted. "and dom0 doesn't see a USB device plugged in now".

Non-blocking, "read only its own masked entries": accepted. "The old guest then read all three entries as masked." Checked in `test-build-09-only.log` line 79: `entry0=0x1 entry1=0x1 entry2=0x1`.

Non-blocking, split the observation: accepted. "Its write didn't change the mask state of dom0's interrupt, and dom0 saw the tablet." Checked: dom0's active IRQ stays `mask=1/  /0` after the write, and its interrupt count rises from 41 to 79 after the replug.

Non-blocking, the emulated controller: accepted. "and the device was the NEC xHCI that QEMU emulates. I didn't test physical hardware".

Non-blocking, decisions to keep: kept.

Non-blocking, spaCy: the checker runs here with its spaCy environment; the D0 detectors gave findings in this session, so they ran.

CHOICE: noted.

## Gemini 4 Neon

Verdict "ready after the non-blocking changes".

Non-blocking, first sentence and the device's new owner: accepted (GPT).

Non-blocking, reproducer ambiguities: accepted. Step 1 says `<BDF>` is as in /sys/bus/pci/devices in A, and "table entry 15 of the 16". Step 2 says `<SBDF>` is as dom0 sees the device, and adds `xl debug-key i`, which in the run showed the IRQ still bound to A (`d3: 55(-M-)` after the detach, `logs/shipped-build.log`). Step 4 says "After <BDF> come the BAR and the table offset that step 1 printed, the first entry and the number of entries."

Non-blocking, the cause paragraph: accepted. "The cause is at staging commit 217b999d4264." opens it, "So the table read and write handlers still serve the old owner's accesses" keeps one identifier, and the lookup sentence names `msixtbl_addr_to_desc()` next to its list walk.

Non-blocking, ragged wrapping and the `of`-chain: fixed, the paragraphs are rewrapped, and the result sentence uses "dom0's interrupt".

Non-blocking, commit citation: accepted. "commit 34097f0d3080 ("hvm: passthrough MSI-X mask bit acceleration") in 2009, first in 3.4".

CHOICE: noted.

## Gemini 4 Carbon

BLOCKING, step 2 misstates upstream libxl. Accepted after reading the code. At 217b999d4264, `pci_add_dm_done()` writes the PCI backend entry only when the domain has no stub domain (`if (!libxl_get_stubdom_id(CTX, domid))`, line 1440). `libxl_device_pci_list()` counts devices from `num_devs` under the domain's own backend path (`libxl__device_pci_get_path()`, `libxl__device_pci_get_num()`). So for a guest with a stub domain the list is empty, `do_pci_remove()` skips `pci_remove_qmp_device_del()`, and with `-f` `pci_remove_detached()` goes on to the deassignment. Qubes patch 0607 doesn't change that line; it only removes the "stubdomain is always running" lines in the same function. Step 2 now says: "In my runs xl went straight to the deassignment. By reading libxl, it does that for any guest with a stub domain. The PCI backend entry then belongs to the stub domain, not to A itself." The environment paragraph says that a guest with its device model in dom0 wasn't tried, and that libxl then asks the guest to unplug first, so the vector stays bound only if the guest doesn't finish the unplug before the timeout. The precondition paragraph now says only "while the guest still has an MSI-X vector bound".

Non-blocking, structure: kept.

Non-blocking, fronted opener and pronouns: accepted. Main clause first; "I showed the effect with"; "This requires" now follows a sentence about the same situation.

Non-blocking, the colon opener and "And": fixed ("The cause is at staging commit 217b999d4264.", "msixtbl_find_entry() also matches"). `msixtbl_range()` isn't added, to keep the paragraph short; the read and write handlers are what the old owner reaches.

Non-blocking, `<BDF>` and IRQ naming: accepted. Steps 2 and 5 say "IRQ", following what `xl debug-key Q` and `M` print.

Non-blocking, the fix invariant and an out-of-order unmap: noted. The invariant names both the table entry and the MSI bindings, which covers the orphaned table entry you describe. The question asks about the two shapes of the fix and doesn't need the third path.

CHOICE (clean up in `deassign_device()`, keep the question): noted.
