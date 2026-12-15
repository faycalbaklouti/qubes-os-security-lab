# Round 7, part A: answers (00a-HIGH, 01-HIGH, 02-HIGH, 04-HIGH)

Author of the fixes: Claude Opus 5.5, 15 December 2026, 21:10 to 22:30 UTC. Every fix is in the page template and rebuilt with `tools/build.py`, which confirms that all verbatim blocks stay byte-identical.

## Blocking points

| # | Critic | Point | Outcome |
|---|---|---|---|
| 1 | GPT 6.3 Astra | 01-HIGH, evidence table: "The official kernel packages were not tested this way." | Fixed: "The fixed kernel packages of QSB-129 were not tested this way." Trace 17 ran on the stock `6.18.64-1`, Trace 34 on `6.18.65-patched`. |
| 2 | Gemini 4 Neon | 01-HIGH checklist: the first condition named only `6.18.64-1` or an earlier 6.18.x. | Fixed: "the running kernel, which the first line of the check prints, is older than the fixed release of its series: 7.3.7-2, 6.18.66-2 or 6.12.120-2 (the live test ran `6.18.64-1.qubes.fc41.x86_64`)". "it runs Qubes OS 4.3.2" is now its own condition. The cutoffs are those of QSB-129 and of the page's own "Affected" row. |
| 3 | Gemini 4 Neon | 00a mixes the live Trace 23 run with the standalone C model. | Fixed in the table row and in the fold. The live part: in Trace 23 a test helper in dom0 mapped the freed page into an executable victim process, and a write from the qube changed its code (Trace 23, "dom0 populated one page at PFN 0x100000 ... mapped into a test-only executable victim process"). The model part: `test_pc_11325_xen_ioreq.c` reassigns the page to victim code or a victim callback and records `canary_hits = 1, PC_CONTROLLED = 1` (`verification/pc-control-proofs/proofs/lane-02-11325-xen-ioreq.md`, "when the freed MFN is reassigned to a victim domain callback/code page"). |

## Non-blocking points

- GPT, all four pages, structure: kept as is.
- GPT and Neon and Carbon, 00a, the content-filter explanation twice: fixed. Beside the verdict: "A content filter stopped its model run, so the review was finished by reading the source and by the live run." The model line now only cites the fourth-pass ledger for it.
- GPT, 01-HIGH lead, comma before "on a default Qubes OS 4.3.2 installation": removed.
- GPT, 02-HIGH, "Upstream commit `9d1dc9648e7f` has the same code": fixed with Neon's version-scope point below ("the affected functions are identical in 4.3.19 and in upstream commit `9d1dc9648e7f`").
- GPT and Carbon, 04-HIGH, "The block is kept as it was published" and "as the paragraph below the table says": both removed. The row now ends "The test of 14 December did."
- Neon, 01-HIGH, "the same two fixes": fixed, and updated. current-testing now has 6.18.68-1, 7.3.9-1 and 6.12.122-1, built from Linux releases that "contain both commits of the XSA-544 fix" (kernel.org ChangeLog-6.18.68, -7.3.9 and -6.12.122 list both commit subjects; yum index of 21:27 UTC).
- Neon and Carbon, "files the bug under Class X": now "classifies the bug as Class X" on 00a, 01-HIGH and 02-HIGH (and on the other pages that had it).
- Neon and Carbon, 00a, "is allowed to make this call": now "may issue this call".
- Neon, 00a, 36-word sentence on the earlier stubdomain claims: split. "No complete chain ... was demonstrated" is now "The tests showed no complete chain ...".
- Neon and Carbon, heavy subjects: 00a "A test helper in dom0 assisted the live demonstration ..."; 01-HIGH "The test captured no reuse ..."; 01-HIGH "It takes only one compromised PVH or HVM Linux qube ..."; 01-HIGH "Two checks examined one question: ..."; 04-HIGH lead "A named disposable loses the firewall rules it inherited from a firewalled disposable template ..."; 04-HIGH "Backups made before the patch still lack `firewall.xml`, and the patch doesn't repair them."
- Neon, "lab VM": now "the KVM virtual machine with Qubes OS 4.3.2" on 00a and 01-HIGH.
- Neon, "guest": now "qube" in 00a step 5 and in three places on 01-HIGH. "guest" stays only in Xen terms, in the names of the attack chain and in quotes.
- Neon, 02-HIGH, "4.3.18 or 4.3.19" narrower than QSB-128: fixed in both places. "older than 4.3.20, the fixed version of QSB-128"; QSB-128 says "All supported Qubes OS releases are affected" and patches `qubes-gui-daemon` 4.3.20. 4.3.18 stays as the live-tested version and 4.3.19 as the source-checked one.
- Neon and Carbon, 04-HIGH, the pull-request section links only the first proof: it now also links the test of 14 December 2026 (`proofs/QubesOS__qubes-core-admin__1000-r2/README.md`, "Live test of the revised commit, 14 Dec 2026"). "has the runs" is now "records the runs".
- Neon, 04-HIGH, example B: now "adds a temporary rule and deletes it again, which saves the rules the qube has now" (WORKAROUNDS.md section 4, example B).
- Carbon, code spans in table cells: 00a names the two stubdomains in words in that cell; 02-HIGH and 04-HIGH write plain counts without code font. The observed values (`HTTP=000`, `eth0`, `firewall.xml`) stay in code, because readers compare them with the traces.

## Facts updated since round 7 (new sources, 15 December 2026)

- 00a: Xen `4.19.6-8` (QSB-130: XSA-537, XSA-538) and `4.19.6-9` (XSA-552) came out on 15 December. Neither changes the ioreq code: the XSA-537 patch changes `xen/common/memory.c`, XSA-538 `xen/arch/x86/mm/p2m-pt.c`, XSA-552 three `domain.c` files and `public/vcpu.h`, while the 11325 fix is in `hvm/ioreq.c`, `common/ioreq.c` and `xen/ioreq.h` (qubes-vmm-xen `release4.3` commits `6891a9a` and `b645d88`). The xenbits list at 21:20 UTC had no advisory for this bug.
- All pages with a third-pass model line: "It does not record which model did which step" is now "The ledger does not record ...".
