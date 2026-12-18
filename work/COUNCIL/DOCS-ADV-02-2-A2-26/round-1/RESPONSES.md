# Page 26, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Accepted: REPLACE "Nothing needs to change on Qubes OS 4.3.2, apart from not destroying an HVM qube by hand while it does a soft reset.".
1. Rejected: REPLACE "Upstream, this is a security bug, and this audit reported it to the Xen Project as one.". "We" is not the tracker's voice (W10), and the cut drops "Upstream", which limits the security classification to upstream Xen.
2. Accepted: DELETE "The two fixes went to xen-devel as an RFC on 12 December 2026, with the Xen security team in Cc, and nobody has answered yet.".
3. Rejected: DELETE "On Qubes OS 4.3.2 it is not a vulnerability in normal use.". This is the page's verdict under the Qubes threat model, which the brief asks every page to state plainly.
4. Accepted: REPLACE "An HVM qube such as `sys-net` or `sys-usb` can still corrupt a reference count in `xenstored`.".
5. Accepted: REPLACE "But the use-after-free then needs the qube to be destroyed from outside at the same moment, or a failed stubdomain teardown.".
6. Rejected: DELETE "The fix is still worth having, because the daemon runs as root in dom0 and Qubes ships its code unchanged.". The brief asks each page to say why it is still worth fixing.
7. Accepted: REPLACE "Xen's C XenStore daemon, `xenstored`, runs as root in dom0 on Qubes OS 4.3.2, because Qubes disables the OCaml `oxenstored` daemon. It ha...".
8. Accepted: REPLACE "The next byte that the domain writes to its XenStore ring goes straight into freed heap memory inside the root-owned daemon.".
9. Rejected: REPLACE "The `talloc` library bundled with Xen then removes the secondary reference of the stubdomain instead of the primary one.". The cut puts back two possessives in one sentence (W12), which the text had just removed.
10. Rejected: REPLACE "The connection of the guest stays alive, while the `target` pointer of the stubdomain silently loses its reference.". Same reason as cut 9.
11. Accepted: DELETE "There are two consequences:".
12. Accepted: DELETE "The hostile verifier checked how far each kind of guest gets.".
13. Rejected: REPLACE "The default PVH qubes of Qubes OS 4.3.2 (`personal`, `untrusted`, `vault`, `sys-firewall`) reach neither step:". The four qube names tell a reader which of their qubes are unaffected; they are facts of the old page.
14. Accepted: REPLACE "Here the original claim was **refuted**.".
15. Accepted: REPLACE "Neither had any crash.".
16. Accepted: REPLACE "Both checks are safe to run in dom0:".
17. Accepted: DELETE "On default Qubes OS 4.3.2 the full soft-reset chain is blocked by Qubes libxl patches `0612`, `1003` and `0618`, but the `xenstored` bugs...".
18. Accepted: REPLACE "The Qubes block also doesn't stop XSA-548, according to a source reading that was not tested live.".
19. Accepted: REPLACE "On default Qubes OS 4.3.2 no urgent workaround is needed, beyond avoiding a manual `xl destroy <hvm>` while an HVM qube does a soft reset.".
20. Rejected: REPLACE "## Fix and how it was tested". All pages of this folder use "Fix and how it was tested".
21. Rejected: REPLACE "The fix in this repository is". "In this repository" separates this patch from the two fixes mailed to xen-devel, which the page describes separately.
22. Accepted: REPLACE "The verifier confirmed with `readelf --debug-dump=info` that the harness used those real sources.".
23. Accepted with a change: REPLACE "That run was not on Qubes OS and not without ASan.", applied as "That run used ASan and was not on Qubes OS.". Positive wording instead of the double negative, as proposed, but as a full clause.
24. Accepted with a change: REPLACE "A separate check asked whether these bugs could give a guest control of an instruction pointer. For the Xen hypervisor bugs that the same...", applied as "For the Xen hypervisor bugs that the same proof covers, no tested case gave a guest control of an instruction pointer (`PC_CONTROLLED = 0`).". Keeps the scope: these are the other Xen bugs of the same proof, not the bugs of this page.
25. Accepted: REPLACE "What the check found, the proof files and the command to re-run it".
26. Accepted: REPLACE "On 12 December 2026 the severity note was corrected. It said no booted run had been done.".
27. Accepted: REPLACE "The earlier patch 10 is WITHDRAWN, and the verified patch above replaced it.".
28. Accepted: REPLACE "Finding IDs, the fourth-pass review and the reproducer (links)".

## Reader

The reader restated the lead. Answer 5: (a) whether this repository's patch equals the two mailed fixes is not established by the records; the page describes them separately and claims no equivalence, and the question is recorded as a follow-up in SUMMARY.md. (b) The full chain on Xen 4.19 with Mini-OS stubdomains was shown in the harness only; the sentence in "The two bugs" now says so, restoring the old page's limit ("shown only in a userspace ASan harness"). (c) The status row said "None needed" while the lead and Workaround advise against destroying an HVM qube by hand during a soft reset; the row now says that.

Answer 6: the quoted sentences hold the report, the source location, the harness check, the eligibility verdict and its date, the cross-reference to advisory 45, the control-flow scope and the dated corrections. They stay.

## Other changes after this round

The two fixes under answer 5 (b) and (c). Round 2 reviews the result.
