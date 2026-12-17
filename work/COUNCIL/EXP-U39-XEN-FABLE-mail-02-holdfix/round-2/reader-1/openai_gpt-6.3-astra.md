1. An HVM guest can leave a passed-through PCI device unable to deliver MSI-X interrupts to its next owner. Xen drops the same MSI-X reference twice and loses the table information needed by the next guest.

2. The next HVM guest gets no MSI-X interrupts from the reassigned device. In the reported test, its USB controller stopped detecting newly plugged-in devices. Dom0 could still use the controller.

3. This is a bug report, with no patch attached. The tested change rejects MSI enable requests with `-EBUSY` while MSI-X entries remain mapped. The author also proposes fully tearing down those entries as an alternative.

4. Each reference must be released exactly once. Rejecting the conflicting request preserves the existing mappings and restored interrupt delivery in the reported test.

5. Does rejecting the request break any legitimate guest driver that switches interrupt modes? How does the device model handle `-EBUSY`? Does the reverse transition need the same treatment? I'd also want a regression test against current staging.

6. I would have skimmed these sentences:

   > The disable call came with a66e3fc8aacb in 2010, and the count with b5aadd4248d6 that year, both first in 4.1.

   > The reference of pciback, counted in used_entries, came with 4245d331e0e7 (2013, first in 4.3).

   > The -ENODATA path came with commit beb54596cfda ("x86/MSI-X: restrict reading of table/PBA bases from BARs") in 2020, first in 4.15 and part of XSA-337.

   > Models used: finding by Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, verification and tests by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section in this rendering. I would open the linked proof page to compare the failing and fixed runs. The visible report already gives me enough to understand the failure and the limits of the testing.
