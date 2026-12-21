# PLAN: XEN-QI-1-edit (issue-edit of QubesOS/qubes-issues#11325)

Problem: our open issue #11325 tracks a Xen bug that is still unpatched. Its title carries a `xen-hypervisor:` prefix, and it links the patch with a floating `blob/main` link. The user asked on 21 Dec for tracking issues that state the verified impact and risk, so the Qubes team can set the severity.

Task line for the writer: Rewrite the complete body of our open issue #11325 in the six template headings, current state only: the security grounds first, then what was shown, the upstream and report status, and that no workaround is known, so the Qubes team can track it at the right severity.

What the reader must learn first (Brief summary, in role names, no identifiers in sentence 1): a compromised device model (QEMU) in the stub domain of an HVM qube can keep a freed host page mapped read-write. It can then read and change memory that Xen later gives to another qube or dom0. Default installs run such stub domains for `sys-net` and `sys-usb`.

Facts that carry the severity:
- the default install runs `sys-net-dm` and `sys-usb-dm`, and no Qubes boot option or XSM rule blocks the calls;
- a read and a write across qubes were shown live on Qubes OS 4.3.2 with the shipped Xen (`sys-usb` read and overwrote a marker in `sys-net`'s memory);
- no fix upstream and no XSA, no Qubes patch, no workaround known.
The limits stay next to them: the QEMU compromise itself was not demonstrated, and dom0 code execution was reached only with a dom0 test helper.

Options:
- A (chosen): rewrite the whole body in the six template headings, current state only, and use the judge's plain title.
- B: keep the body and add a comment with the new status. Rejected: the fact sheet says to edit in place with no comment, and D3.8 forbids stacked notes.
- C: keep the current title. Rejected: it has the `xen-hypervisor:` prefix that D3.3 and the 14 Dec decision drop on qubes-issues, and the judge's corrected line replaces it.

Maintainers' preference (evidence):
- the six template headings and no others (`templates.md`, D3.2);
- a title that names the symptom, without a component prefix, because maintainers set the `C:` label (D3.3);
- Qubes closed qubes-vmm-xen#227 and will apply the official fix, so the text states the upstream path as facts and doesn't argue for carrying our patch (fact sheet, item 3);
- QSB-style grounds: attacker by role, what it controls, the boundary, the precondition and how common it is, what was shown (D4.1, D4.3).

What the text leaves out: the order of the hypercalls and any exploit steps or code (only the names of the commands the traces run), the history of the old body, lab and host names, and model names outside the disclosure line.

Title: `Compromised stub domain can keep a freed page mapped and reach other qubes' memory [sec:high]` (the judge's corrected title; the tag is unchanged).

Decision: option A. The council runs one cut-only round on body.md (brief step 3), with GPT 6.3 Astra as the expected critic for a Claude author.
