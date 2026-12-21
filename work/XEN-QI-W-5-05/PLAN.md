# PLAN: XEN-QI-5-05-issue (new issue, QubesOS/qubes-issues, Minor bug report template, [bug:low])

Problem. One MSI interrupt bind from a qube's stub domain crashes Xen, and every qube with it, when the bind names an MSI-X table for a PCI device that has MSI but no MSI-X and the same qube also has an MSI-X device. The Qubes OS team needs to track it at its real severity: a host crash that first needs a separate QEMU compromise and a particular device mix, with no security impact demonstrated.

What the reader must learn first (Brief summary, in this order):
1. Who can trigger it and what it controls: a compromised QEMU in the stub domain of an HVM qube, using a call Xen allows a device model.
2. The precondition and how common it is: that QEMU compromise first (not demonstrated), plus an MSI-only and an MSI-X device in the same qube; how often real hardware gives one qube both kinds was not checked.
3. What was shown: the shipped R4.3 hypervisor crashed with `FATAL PAGE FAULT` in `msixtbl_pt_register` at address 0. No security impact demonstrated.
4. What breaks for the user, in one plain sentence: the whole host goes down.

Facts that carry the severity (all from FACTS.md): denial of service only; needs a separate QEMU compromise; needs a particular device mix in one qube; shown live on Qubes OS 4.3.2 under KVM with emulated Intel VT-d, not on real hardware; no fix upstream, no XSA, not reported to the Xen security team because Xen's contributor guide treats such stub-domain bugs as ordinary public bugs; no workaround known.

Options.
- A. Short template issue: the six headings, grounds and effect in Brief summary, Steps = proof link plus the names of the proof's scripts, cause pointer, upstream refs, report status and workaround under Additional information.
- B. A as well as a fold that quotes the crash lines from the logs.
Trade-offs. B gives the decisive log lines inline, but this lane may read only the fact sheet, which carries the crash line's key words and not the log text; quoting more would mean reading logs or inventing lines. A stays near the typical size of human minor reports (templates.md: whole visible text median 144 words, p75 225) and keeps the logs one click away on the proof page, whose log names it gives.
Maintainers' preference: A. Evidence: qubes-description-quality D3.7 ("Additional information points, it doesn't narrate"), the typical sizes in references/templates.md, and marmarek's Minor bug template, added for minor issues found by AI agents. With no PR to carry the explanation, the cause pointer and upstream refs go under Additional information (D3.1, D3.7).

Leave out: the audit summary link (the proof page is enough), the side remark the judge removed as unproven, debug and release build details, how the bug was found, Xen internals beyond one cause sentence, the exploit steps or any code.

Decision: option A.

Task line for prose_writer.py: File a minor bug report with the six template headings so the Qubes OS team can track this Xen host crash at its real severity: Brief summary first says who can trigger it, what it controls, the precondition and how common it is, what was shown and "No security impact demonstrated", then what breaks for the user in one plain sentence; Steps to reproduce give only the proof link and the names of the scripts the proof runs, with no exploit steps or code; Additional information gives the cause pointer, the upstream status with its refs, that it was not reported to the Xen security team and why, and "No workaround known"; the last line is "Written with AI assistance: <what the AI did, from the fact sheet>; Claude Opus 5.5 wrote this text and GPT 6.3 Astra reviewed it."


## Hold fix 1 (21 Dec, pre-judge hold, orchestrator decision 09:41 UTC)

Problem. The Brief summary claims a live crash of the shipped hypervisor, but the body has no fold with the observed trace (D3.7). The orchestrator let this lane read exactly the judge-quoted lines from two proof logs, found with `grep -F -m1`.

Options.
- A. One `<details>` fold at the end of Additional information, before the disclosure, with the shipped build's lines first and then the rebuild-with-the-check lines, each in a code block under a short label. Nothing else in the text changes.
- B. Inline the lines in Actual behavior. This makes the visible text longer and breaks the "change nothing else" decision.
Maintainers' preference: A. D3.7 asks for "the one fold with the observed trace when the issue claims a live result", and the orchestrator's decision fixes the fold's summary text and its place under Additional information.

Lines. Shipped build (05-shipped-build.log): the stub domain map line, the RIP line, "Panic on CPU 0:", "FATAL PAGE FAULT", "Faulting linear address: 0000000000000000". Rebuild with the check (05-test-build-all-seven.log): the bindmsi rc=-22 line and "pt_irq_create_bind failed (-22) for d3". The judge's "host and sys-net still running" is a paraphrase, not a log string: `grep -F -m1` on its words found no such line, so it stays on the proof page. Reading further into the log would go beyond the grant.

Leave out: everything else in both logs, the third log (05-reverted-build.log), any change to the other sections.

Decision: option A.
