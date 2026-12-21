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


## Hold fix (21 Dec, after the pre-judge hold of 08:37 UTC)

The judge held the edit because it dropped the live body's verified evidence. The body gains one sentence and two folds in Steps to reproduce, right after the trace links:
- one sentence with the after-run result and its regression check: with the patched Xen 4.19.6 build, `PROBE_MAPPED=0`, and `sys-net` and `sys-usb` kept running, with `sys-net` still passing traffic;
- a Before fold with seven lines copied by script from the live body's trace 23 fold (the `M501_MEM` read of the `sys-net` marker, the overwrite and readback, and dom0's read of the new value in `sys-net`);
- an After fold with ten lines copied by script from the live body's trace 33 fold (Xen version, `PROBE_MAPPED=0` with its verdict from both stub domains, the alive check header, the ping result, the final PASS line).
Every fold line is checked by script to appear verbatim in the live body. Everything else in the judged body stays as it was. The council round runs with the live body as context, so the critic can see what the edit keeps and drops.


## Hold fix 2 (21 Dec, after the pre-judge hold of 11:51 UTC)

The judge held the edit because two events of 21 Dec postdate the body: our follow-up to security@xenproject.org went out at 08:52 UTC, and the XEN-QI item 2 issue was filed as #11435. The orchestrator checked the mailbox at 11:59 UTC and found no reply to the 2 Dec report or the 10 Dec and 21 Dec follow-ups (ORCHESTRATOR-DECISIONS.md). That record stands in for the fact sheet's report-status line, which said the follow-up was only queued.

What the reader must learn: the report history as it stands now (reported on 2 Dec, follow-ups on 10 and 21 Dec, no reply as of 21 Dec), and that #11435 tracks a related second ioreq path that this patch doesn't fix.

Changes, and nothing else in the body:
1. The report-history paragraph in Additional information becomes: "The bug was reported to security@xenproject.org on 2 Dec. The 10 Dec follow-up included a boot-tested patch. A second follow-up went out on 21 Dec. As of 21 Dec, there was no reply to the report or either follow-up. The bug was also posted on xen-devel on 11 Dec (msg00877)." (revised after council round 3: the mailbox check covers the report thread only, so the reply claim is limited to it).
2. One new line at the end of Additional information, after the workaround line and before the disclosure: "Related: #11435, a second ioreq path that the Xen 4.19.6 patch doesn't fix." (wording from council round 3) (fact sheet item 5, and the decision's words "a second ioreq path that this report's fix doesn't cover").

Options:
- A (chosen): change only those two places, as the judge and the orchestrator decided.
- B: also name the content of the 21 Dec follow-up. Rejected: the fact sheet and the decision don't give it, and the decision says to mention no other thread.
- C: put the Related line in the Brief summary. Rejected: the decision places it under Additional information, and the summary is about this bug's grounds.

What the text leaves out: any other mail thread, private reply or detail of #11435 beyond the one clause.

Council: round 3 (kind plan) on this section, then round 4 (kind issue) on the changed body with the live body as context. Round 4 is past the cap of 3 and runs under the orchestrator's written grant of 11:59 UTC ("one council round on the changed sentences is granted past the round cap"), recorded as GRANT-ROUND-4 in the council folder.
