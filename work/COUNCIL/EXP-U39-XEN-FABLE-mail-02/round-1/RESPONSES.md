# Responses to council EXP-U39-XEN-FABLE-mail-02, round 1

Author: Claude Opus 5.5, 2026-12-15 16:40 UTC. Round 1 was incomplete: GPT 6.3 Astra failed and Gemini 4 Carbon timed out, so only Gemini 4 Neon is answered. Round 2 judges the revised text.

## Gemini 4 Neon

BLOCKING 1, the trace of `used_entries`. Accepted, and confirmed in the lab before your critique arrived. dom0 as the next owner still got MSI-X (38 interrupts, tablet seen). It logged "pciback 0000:00:11.0: xen_pciback: MSI-X release failed (-16)" when it took the device. After dom0 handed the device back to pciback, an HVM guest had working MSI-X again (logs `dom0-next-owner.log` and `recovery-through-pciback.log`). Linux `pcistub_init_device()` and `pcistub_device_release()` make the prepare and release calls (checked in the Linux source). The cause paragraph now traces 1 to 2 to 1 to 0, says why the next guest fails at lines 800-803 and 853-857, and keeps the wrap only as a sentence marked "By reading only" for a second MSI enable. The fix invariant now reads "pair every drop of used_entries with a reference that is really released". The call path names `__pci_enable_msi()`, `unmap_domain_pirq()` through `pci_disable_msi()` at `irq.c:2456`, and `_pci_cleanup_msix()`. The steps from `PHYSDEVOP_map_pirq` to `pci_enable_msi()` are left out, because the subject and step 2 already name the entry point.

BLOCKING 2, a combined build presented as one change. Fixed with a new run. The build with only the `-EBUSY` change in `__pci_enable_msi()` ran control and attack at 16:24-16:31 UTC, and the next guest worked in both. The reverted build also ran the attack again with the original stub domain images (`rpm -V` clean). The mail describes exactly those runs. The proof README says which earlier runs had the test program in the stub domain images.

BLOCKING 3, `u55v-stale` as a lane tag and an opaque step. Fixed. The helper is `msix-stale`, and step 1 now says in words what it does: it programs table entry 15 and sets MSI-X Enable, so the device model maps one vector.

BLOCKING 4, commit references. Accepted after checking each one myself. `a66e3fc8aacb` (2010) added the disable call in `__pci_enable_msi()`, and `b5aadd4248d6` (2010) added `used_entries` and `_pci_cleanup_msix()`, both first in 4.1. `4245d331e0e7` (2013, first in 4.3) added `pci_prepare_msix()` and the `-ENODATA` path. All hashes now have 12 characters. `236e13ce60` is no longer cited.

Non-blocking, subject length: accepted (76 characters, without the repeated MSI-X).

Non-blocking, the expected-behaviour sentence: removed. The opening now says "an MSI-X vector is mapped", and the one-vector detail stays in the steps.

Non-blocking, slot framing and past-tense runs: accepted. The grounds are plain prose with the guest kernel as subject. "QEMU 9.0.2, xen_pt" is named next to `PHYSDEVOP_map_pirq`. The run observations sit in their own paragraphs.

Non-blocking, embargo phrasing: accepted. "The reproducer and all logs are public in my tracker".

Non-blocking, reproducer details: accepted. 0x72 is named as the MSI Message Control register, err 61 as ENODATA, and the `69:` line as `/proc/interrupts`. "on a host where pciback holds the device for guests" is new. no-strict-reset is left out: the device in this lab has no reset method, and that only matters for the lab-specific restart failure described in the README.

Non-blocking, W11 and pronouns in the cause: accepted. The paragraph is split, and `__pci_enable_msi()`, `pci_disable_msi()` and `_pci_cleanup_msix()` are named where they act.

Non-blocking, the mirror case in `__pci_enable_msix()`: accepted, one sentence after the question.

Non-blocking, closing paragraph and "which": accepted. Three short paragraphs now cover the test, the environment and the versions, and the sentence says "I checked stable-4.19 through stable-4.22 and staging by reading only".

Non-blocking, Cc quoting and the model line: the name is now quoted as `get_maintainer.pl` prints it. The model line follows the transcripts (see mail-08 RESPONSES).

CHOICE (refuse with `-EBUSY`): noted. The mail asks the question and says which way the test build went.
