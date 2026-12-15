# Responses to council EXP-U39-XEN-FABLE-mail-02, round 3

Author: Claude Opus 5.5, 15 Dec 2026, 21:50 UTC. Two valid critiques (Gemini 4 Neon, Gemini 4 Carbon). GPT 6.3 Astra wrote only its opening line again and ended without the review sections, as in rounds 1 and 2. Round 4 judges the revised text. `style-check --kind mail --repo xen-project/xen --title <subject>`: 0 failures, one S6 warning on the one-line model trailer.

## Gemini 4 Neon

BLOCKING 1, the commit of the `-ENODATA` path. Fixed, and found independently in the same session before this critique arrived: `git log -S ENODATA -- xen/arch/x86/msi.c` gives `beb54596cfda` ("x86/MSI-X: restrict reading of table/PBA bases from BARs", 22 Sep 2020, first in 4.15.0-rc1), whose message says "This is part of XSA-337" and that a `PHYSDEVOP_prepare_msix` call "counts as a 'pseudo' entry". The mail now says: "The reference of pciback came with 4245d331e0e7 (2013, first in 4.3). The -ENODATA path came with beb54596cfda (2020, first in 4.15), which is part of XSA-337 and counts that reference as a pseudo entry." The backports to older stable branches aren't named, because the mail names only the branches that were read.

BLOCKING 2, the guard at lines 800-803. Fixed. "Only PHYSDEVOP_prepare_msix, or the hardware domain while the device belongs to it or to dom_io, can set the table up again (lines 800-803). The device now belongs to B, so every MSI-X map from the device model of B returns -ENODATA (lines 853-857). By reading, that also holds for a device model in dom0." I checked the condition at 217b999d4264: `!msix->used_entries && (!msi || (is_hardware_domain(current->domain) && (dev->domain == current->domain || dev->domain == dom_io)))`.

Non-blocking, "The next guest then gets no interrupts": accepted. "In the test, the xHCI driver of the next guest stayed on MSI-X and got no interrupts from the device".

Non-blocking, the heavy subject of the test sentence: accepted. "I repeated the test on a build with only one change: __pci_enable_msi() returns -EBUSY while MSI-X entries are mapped. The next guest then had working MSI-X, with and without step 2."

Non-blocking, "does that": accepted. "So the effect lasts until an administrator rebinds the device to pciback or reboots the host."

Non-blocking, identifiers in the cause sentence: accepted. "The cause is in xen/arch/x86/msi.c, at staging commit 217b999d4264. There used_entries counts the reference that pciback takes with PHYSDEVOP_prepare_msix, plus one for each mapped MSI-X entry."

Non-blocking, "These runs used the original stub domain images.": cut. The proof README keeps that detail.

Non-blocking, "the code is the same": fixed. "the logic involved is the same". The function bodies of `__pci_enable_msi()` and `msix_capability_init()` differ only in a dropped NULL check on staging, VF BAR reading and a cached capability offset (checked with diff); the README says so.

Non-blocking, reproducer details: accepted. Step 1 says `<BDF>` is as in /sys/bus/pci/devices in A and "table entry 15 of the 16". The reading-only sentence now says "repeating step 2 while the entry is still mapped", which is the set-then-clear sequence.

Non-blocking, `-16`: accepted. "pciback fails to drop its reference too, with -EBUSY because the count is already 0". Checked: `pci_prepare_msix()` with `off` returns `-EBUSY` when `used_entries != 1`.

Non-blocking, commit subjects: the proof README's new "Code history" section gives each subject; the mail keeps 12-digit hashes to stay short.

CHOICE (refuse with -EBUSY, and the mirror case): noted. The mail asks the question and says which way the test build went.

## Gemini 4 Carbon

Verdict "ready after the non-blocking changes".

Non-blocking, stimulus order: accepted, and checked in the logs. In the attack run B's count is 0 right after start and still 0 after the tablet is plugged in (`shipped-build-stock-stubdom-attack.log` lines 43 and 52); in the control it rises to 33 after the plug (`-control.log` line 45). Step 3 now ends "start B and plug a USB device into the controller", and the mail says "no interrupts for the device, also after a USB tablet was plugged in".

Non-blocking, scope of the effect and recovery: accepted (Neon). The recovery is stated as what was done, and the limit as "until an administrator rebinds the device to pciback or reboots the host". Your reading that pciback's prepare call on rebind sets the table up again matches `pci_prepare_msix()`; the mail doesn't claim more than the run showed.

Non-blocking, the guard: fixed (Neon 2).

Non-blocking, "all logs" and "the code is the same": fixed ("the reproducer and the test logs", "the logic involved is the same").

Non-blocking, identifier density: fixed. "When A is torn down, unmap_domain_pirq() disables the entry again (xen/arch/x86/irq.c:2456)." and "At 0, _pci_cleanup_msix() forgets the table address and drops the table and PBA from mmio_ro_ranges".

Non-blocking, the heavy test sentence, the nominalized release and the `of`-phrases: the first two are fixed (Neon). "the device model of B" stays: W12 allows one possessive, but "B's device model" next to "B" reads worse in a mail about guests A and B.

CHOICE: noted.
