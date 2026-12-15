# XEN-11325-RFC held: send-command.txt step 3 (duplicate), no mail needed

Judge: task st_01a27a27 on Claude Opus 5.5 (anthropic/claude-opus-5-5), 2026-12-15 about 14:58 UTC. Nothing was sent.
The steps of send-command.txt (sha256 f2a1d737...) were run in order, read-only:

Step 0, advisories: read https://xenbits.xen.org/xsa/ at about 14:50 UTC. XSA-533, XSA-534 and XSA-536 to XSA-541 were
published at 12:00 UTC; the newest entry is XSA-551 (11 Dec) and none is listed as embargoed. None covers this bug.
The two that touch P2M or IOMMU code exclude it: XSA-537 (IOMMU flushing in XENMEM_add_to_physmap and
XEN_DMOP_relocate_memory) and XSA-538 (AMD NPT GFN truncation), per XEN-11325-RECHECK/ANSWER.md (done 12:43 UTC) and
EXP-U60/SUMMARY.md section 2 (12:45 UTC: no xen.git staging commit up to 217b999d4264 touches ioreq.c).

Step 1, mailbox: FIRST is Sent UID 1, 2026-12-02 14:08:14 UTC, To security@xenproject.org, Cc security@qubes-os.org,
Subject "Xen 4.19.6 / staging Ring -1 & Toolstack Vulnerabilities: ioreq P2M Host-Page UAF (live-verified), HVM Grant
Type-Safety Break, vcpu_time UAF & Host Panics (with patches)". LAST is Sent UID 11, 2026-12-10 03:21:11 UTC, same To
and Cc, Subject "Re: " plus the same subject, Message-ID <179687284632.633324.8056742873184815204@proton.me>.
Discrepancy for the record: send-command.txt says LAST's subject ends "(ioreq)"; the real subject ends "(with patches)".
Date, time, To and Cc match and it is the only mail at that second, so it is LAST.

Step 2: INBOX (69 messages, 2 Dec 13:45 to 15 Dec 11:53 UTC) and Sent (132 messages, newest 14 Dec 19:44 UTC) hold no
reply by any person in our security@xenproject.org thread; by subject, none of our later mails to security@xenproject.org
is about this bug. The xen-devel archive page of msg00877 lists no follow-up (read about 14:50 UTC).

Step 3, HOLD: both earlier reports already tell security@xenproject.org that the bug is public.
- LAST, item 1: "Public status (no embargo or credit requested): All research in
  https://github.com/faycalbaklouti/qubes-os-security-lab is public because external LLM APIs processed the audit traces
  and confidentiality could not be guaranteed. No embargo and no advisory credit are requested."
- FIRST, under "Upstream tracker filings:": "- https://github.com/QubesOS/qubes-issues/issues/11325", and under "Live
  verification on Qubes OS 4.3.2 (xen-hypervisor-4.19.6-6):" the tracker advisory
  advisories/01-in-qubes-threat-model-qsb/00a-CRITICAL-xen-ioreq-p2m-host-page-uaf.md.
- msg00877 itself ("[RFC PATCH] x86/ioreq: prevent mapping freed page into guest P2M", xen-devel, 11 Dec 20:45:57 UTC,
  Cc Jan Beulich, Andrew Cooper, Roger Pau Monne, Teddy Astie, Anthony PERARD, Michal Orzel, Julien Grall, Stefano
  Stabellini) told the maintainers: "Note: this issue was also reported to security@... on 2026-12-10 and published
  downstream in https://github.com/QubesOS/qubes-issues/issues/11325."

What would unblock it: nothing is missing. The Xen Security Team has the public status from both earlier mails, and
the maintainers on xen-devel have it from msg00877. A further note on that thread would need a new plan that says what
the earlier statements leave out, and a new council round.
