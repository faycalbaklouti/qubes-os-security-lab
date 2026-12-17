> **Superseded at about 22:55Z.** The Claude re-verification ENTRY-XEN-20261217-ver2 rated FINDING-02 `bug:low` (tracker note only). Under your 22:02Z decision its verdict counts, so no route decision is needed unless you rate it `sec` after all. See SUMMARY.md. The original request follows for the record.

# ENTRY-XEN-F02-WRITER-20261217: routing decision needed (written 2026-12-17 ~22:30Z)

The routing verdict (PRIORITY-ENTRY-XEN-F02-20261217, route a: mail to security@xenproject.org) rests on one claim: that the cover letter of the introducing series "assumed guests would NOT learn specific domids", a premise it says the watch depth feature breaks. The verdict asks a non-Gemini lane to confirm that claim before submission. It doesn't hold. Both cover letters (xen-devel 2026-04 [msg01163](https://lists.xenproject.org/archives/html/xen-devel/2026-04/msg01163.html), [msg01410](https://lists.xenproject.org/archives/html/xen-devel/2026-04/msg01410.html)) say the series waited for the watch depth feature "as with that feature available it is now possible for a guest to handle the death of a specific domain in a sane way", and that letting guests receive the events "doesn't open a security hole, as the only knowledge which can by gathered from that change is that a domain is gone, not that a domain with a specific domid is existing". They also say the series' problem "was discussed by the Xen security team".

So Xen intended guests to get per-domain death notifications. Whether it would restrict notifications about unrelated domains is still open: the cover letters don't discuss that.

Options:
- B (recommended): one [sec:low] issue on QubesOS/qubes-issues, Bug report template. R4.4 inherits a deliberate Xen 4.22 default that undoes part of the XSA-115 restriction, which Qubes listed as affecting Qubes (QSB-063, which also calls the information "non-sensitive"). The issue asks whether R4.4 should keep @releaseDomain dom0-only as R4.3 does, with upstream's reasoning linked. The stale-permission case Xen added the events for needs a reused domid, which Qubes patch 1011 prevents.
- A: a patchless mail to security@xenproject.org asking whether notifications about unrelated domains are intended, quoting the cover letter. The likely answer is "intended"; it would give the Qubes issue a confirmed upstream position, at the cost of the security team's time.

The plan council (GPT 6.3 Astra, COUNCIL/ENTRY-XEN-F02-WRITER-20261217/round-1) chose "B for drafting, C for submission until the routing decision is revised" (RESPONSES.md and PLAN.md in this lane dir).

Per your 22:02Z decision this lane waits for ENTRY-XEN-20261217-ver2 and builds the text from its run and proof folder; nothing is queued before ver2's STATUS confirms FINDING-02. The B text then goes through its council round. If you choose A, write it in ORCHESTRATOR-DECISIONS.md and the mail gets its own council round.
