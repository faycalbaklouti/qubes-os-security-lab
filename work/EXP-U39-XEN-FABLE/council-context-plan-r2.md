Context for plan round 2 (EXP-U39-XEN-FABLE, 15 Dec 2026)

Task of the lane: decide under Xen's own security policy which of the EXP-U39 Xen MSI, MSI-X and IOMMU bugs are security issues for Xen. Reproduce those in three arms (stock, with a test change, change reverted) and prepare one bug report per bug for the mail judge.

Also read before you answer:
- /srv/lanes/council/EXP-U39-XEN-FABLE-plan/round-1/RESPONSES.md: the answer to every round-1 point.
- /srv/lanes/EXP-U39-XEN-FABLE/in/policy/AGENTS-sec5-3ddf525d3708.txt: Xen's AGENTS.md, sections 1 and 5 (unchanged at staging 217b999d4264).
- /srv/lanes/EXP-U39-XEN-FABLE/in/policy/SUPPORT-3ddf525d3708.txt: the SUPPORT.md entries quoted in CLASSIFY.md.

Fixed by the account owner or the orchestrator, not by the author. A critic may object with evidence, but a change to the plan can't resolve these:
1. Route: public mail to xen-devel with Cc security@xenproject.org and the get_maintainer.pl names. The orchestrator set it on 15 Dec under the user's rule that our research is public from the start. The report says where the bug is already public. Xen's AGENTS.md rule 1 (security@ alone) and our lane XEN-KITS-PUBLIC's choice of security@ alone go to the mail judge as a recorded conflict. The body is the same under both routes.
2. No patch or diff in any mail or linked page. Stefano Stabellini, xen-devel msg01088 (15 Dec): Xen can't take patches without a real person's Signed-off-by; bug reports without a patch, "ideally with a short description and a reproducer", are "very welcome".
3. Who sends: the mail judge, an AI model. The user's rule is that all work stays AI-done and disclosed, and the project was told so in msg01030. Each report says it in one sentence.
4. Non-security Xen bugs stay in our tracker (user decision of 14 Dec; our reply to Jan Beulich, msg01030, promised to hold them until the Xen Project decides).
5. Disclosure: the last lines are one "Models used: ..." line from the lane records and then "Written with AI assistance."
6. Writer: Claude Opus 5.5, while Claude Fable 5.2 access is constrained (user, 15 Dec).

What changed since round 1, in short:
- 02 was run live and has a cross-domain effect: after the guest enables MSI while one MSI-X entry is set up, its device's next owner gets -ENODATA for every MSI-X map. Shipped package and reverted build: broken. Control and test build: work. It is now a security report.
- 01, 03, 04 and 05 stay ordinary bugs under AGENTS.md 313-317. RESPONSES.md gives the evidence against round 1's objection. 04 wasn't reproduced in this lab (EBUSY before the faulty path).
- 08 and 09 as before, with EXP-U55-ver's runs folded in and three arms of this lane's own runs.

Please judge: whether the classification of each bug follows the quoted policy texts; whether the content plan for the three reports is what Xen's maintainers and security team would want to receive; the three questions (none for 08, one each for 02 and 09); and the subjects and recipients.
