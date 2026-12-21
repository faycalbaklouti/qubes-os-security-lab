# DOCS-REFRESH-20261221-0954 lane notes

skills loaded: clear-human-communication qubes-description-quality qubes-code-quality qubes-submission-council 2026-12-21T09:56:09Z
model: anthropic/claude-opus-5-5 (PI_MODEL; writer gate picked Opus 5.5 because Fable was unavailable at start, family.note)
base: lab tracker HEAD 732556ffc7f355aad0d6fb6a3033e76d8fb50285 (2026-12-21T09:54:35Z); previous refresh published as f7030cb68 (05:01 UTC)
host: aws2 qubes-lab-aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636

## Window and sources

Window: after the last refresh (published f7030cb68 at 05:01 UTC; its last checks at 04:58 UTC, GitHub search from 04:10 UTC) to 21 Dec about 10:10 UTC.

| Source | What it gave |
|---|---|
| tracker git log f7030cb68..732556ffc | only work/ and ops/ mirrors, plus two docs lanes: advisory 67 rewritten (f1890b5f5, 09:43, DOCS-ADV67-RECHECK) and a new proof page proofs/xenproject__xen__pt-irq-device-intx-bounds/README.md (732556ffc, 09:54, for the bind_pt_irq issue not yet posted). docs/submissions.md last regenerated 04:06 (cb8fc7901) |
| JUDGE-QUEUE done/ since 03:43 | XEN-QI-15 (#11431, 08:38:51), XEN-11325-followup-mail (sent 08:52:17), XEN-QI-14 (#11432, 09:06:09), XEN-QI-9 (#11433, 09:06:18), XEN-QI-45 (#11434, 09:27:58), XEN-QI-2 (#11435, 09:37:18), XEN-QI-32-edit (#11369 body, 09:49:45), XEN-QI-5-05 (#11436, 10:05:30), XEN-QI-55-edit (#11420 body, 10:05:39) |
| JUDGE-QUEUE held/ since 03:43 | held/XEN-11325-followup-mail.md (05:03; released by the round-2 verdict at 08:42): lists the wrong public-since date and that 00a's history omits the 2 Dec report |
| JUDGE-QUEUE items/ not posted at 10:10 | XEN-QI-1-edit (held), XEN-QI-4-issue, XEN-U39-03-mail (held 09:56), XEN-U39-05-mail (claimed by a mail judge) |
| GitHub search involves:faycalbaklouti updated:>=2026-12-21T04:10Z, 10:08 UTC | 14 items: the six new issues, #11369 and #11420 edits, the openQA bot comment edits of 08:31-08:32 on mgmt-salt#50, gui-agent-linux#280, core-agent-linux#705, core-admin-client#543 and #541 (no page reports openQA results), and boykopovar/AnyPS5#28132 (not part of this audit). No closed or merged item |
| GITHUB-SNAPSHOT 09:48:14 UTC | #11369 comments end with ours of 16 Dec 19:46 UTC (5 comments; ryrona2 is not a maintainer). New issues have no comments |
| Lane STATUS since 03:43 | XF43-* (Xen per-file wave, internal leads), XL-* (lab reproductions, internal), XEN-WAVE-TRIAGE-*, XEN-COVERAGE-*, XEN-FOLLOWUPS-*, XEN-LABKIT-* (tooling and triage), XEN-QI-* writer lanes and POSTJUDGE-* judges (the posts above), DOCS-ADV67-RECHECK and DOCS-PROOF-QI4 (published). No EXP-* or *-ver lane changed a verdict |
| Repository listings 10:06 UTC | dom0 current: qubes-gui-daemon 4.3.20-1 newest, qubes-db 4.3.3-1 newest, xen-hypervisor 4.19.6-9, kernel 6.18.68-1, kernel-latest 7.3.9-1; newest file 15 Dec. Arch current: qubes-vm-gui 4.3.21-1 newest (db 20 Dec 23:02); Arch current-testing has 4.3.22-1. Unchanged since the last refresh |

## Facts used, with source and check time

| Fact | Source, checked |
|---|---|
| #11431 "PV domain can receive other domains' page-fault addresses on R4.4 with FRED [sec:low]", Minor template, opened 08:38:51 UTC; R4.3 not affected; shown in Bochs; report to security@xenproject.org 17 Dec, unacknowledged as of 21 Dec; upstream has no fix and no XSA; workaround fred=0 | done/XEN-QI-15-issue.md; posted body sha256 947204a3 = XEN-QI-W-15/planned/body.md, 10:00 UTC |
| #11432 "PV domain can crash Xen 4.19 with a grant-table cache flush at a page offset [bug:low]", 09:06:08 UTC; reproduced with the shipped R4.3 hypervisor binary in KVM; upstream fixed for 4.21 and later (5642a6055c), not on stable-4.19 or 4.20; R4.4 unaffected; reported to security@xenproject.org 18 Dec | done/XEN-QI-14-issue.md; body sha256 b7312820 |
| #11433 "Qube can stop scheduling on a host CPU with a far single-shot timer [bug:mid]", 09:06:17 UTC; shown on an upstream Xen release build under KVM, not on Qubes OS or real hardware; DoS only; reported 16 Dec, acknowledged the same day | done/XEN-QI-9-issue.md; body sha256 8ec35494 |
| #11434 "Qube that provides a block device can crash the qube using it [bug:low]", 09:27:57 UTC; shown on bare-metal Qubes OS 4.3.2 with two throwaway qubes; RFC of 12 Dec to linux-block and xen-devel, no reply; Linux v7.4 (20 Dec), linux-next 20261218, stable 6.18.70 and 6.12.123 have no fix | done/XEN-QI-45-issue.md; body sha256 baf419f5 |
| #11435 "Compromised stub domain can leave a freed page mapped in its HVM qube [sec:mid]", 09:37:17 UTC; shown on upstream Xen staging nested in KVM, not on Qubes OS; reported 16 Dec, acknowledged that day; a different ioreq path from #11325 | done/XEN-QI-2-issue.md; body sha256 11ad7f79 |
| #11436 "Compromised stub domain can crash Xen when its qube has an MSI-only PCI device [bug:low]", 10:05:29 UTC; Qubes OS 4.3.2 under KVM with emulated VT-d; not reported to the Xen Project | done/XEN-QI-5-05-issue.md; body sha256 89b389b5 |
| #11369 body set 09:49:45 UTC: AMD Zen 5 results; "Turn on eager FPU switching by default in the R4.3 Xen build" | done/XEN-QI-32-edit.md; body sha256 1455b542 |
| #11420 body set 10:05:39 UTC: 4.3.0-1 (current-testing) tested, 4.2.2-1 (current) not tested, R4.4 pin db1af4dede92, xenvbd master df4cd2c55715 on 21 Dec, no public reply by 21 Dec | done/XEN-QI-55-edit.md; body sha256 eec3fa04 |
| Follow-up mail to security@xenproject.org, 08:52:17 UTC, in the thread of the 2 Dec report: "no reply to our 2 Dec report or 10 Dec follow-up"; asks "Is anyone handling this report, and is an advisory planned?" | done/XEN-11325-followup-mail.md; planned mail sha256 2c437691 |
| First report of the ioreq bug: Sent UID 1, 2 Dec 2026 14:08:14 UTC, to security@xenproject.org, Cc security@qubes-os.org, subject "... ioreq P2M Host-Page UAF (live-verified) ..."; its tracker filings list qubes-issues#11325. Follow-up: Sent UID 11, 10 Dec 03:21:11 UTC, "Re:" same subject | held/XEN-11325-RFC.md step 1 and 3 (Sent folder read 15 Dec); XEN-RECHECK-20261221 RECHECK.tsv item 1 |
| 21 Dec recheck: no fix in xen.git staging (4d908c5ec8 of 18 Dec), stable-4.22 or stable-4.19, nor in R4.3 or R4.4; mailbox checked 21 Dec, no reply | XEN-11325-FOLLOWUP-20261221/FACTS.md; XEN-RECHECK-20261221 RECHECK.tsv item 1; mail judge round 2 |
| Advisory 85 report (MSI-X table race) and 87-LOW report (MSI enable) sent to security@xenproject.org on 17 Dec at 14:19:46 and 14:19:36 UTC | done/EXP-U39-XEN-FABLE-mail-08.md and -02.md; both advisories' Upstream rows |
| #11437 "Compromised stub domain can corrupt Xen memory through an unchecked interrupt bind [sec:mid]", Bug report template, opened 10:11:42 UTC; shown on upstream Xen staging 12bd238473c9 (release build) in QEMU q35 with emulated VT-d, not on Qubes OS; reported to security@xenproject.org 10 Dec and xen-devel 11 Dec (msg00879), neither had a reply by 21 Dec; links the new proof page proofs/xenproject__xen__pt-irq-device-intx-bounds | done/XEN-QI-4-issue.md (10:11:43); body sha256 c4ce7eec = XEN-QI-W-4/planned/body.md |
| Advisory 45's item 0013 is the MSI-X race that advisory 85 later crashed the shipped hypervisor with ("Advisory 45 listed this race on 5 December 2026 as item 0013, from source review") | advisories/02-.../85-MEDIUM lead and line 74 (base 732556ffc) |
| Advisory 00a: the HVM qube keeps the freed page mapped ("the HVM qube it serves keeps that page mapped read-write") | 00a lead (base 732556ffc) |
| Second GitHub search, 10:30:48 UTC (involves:faycalbaklouti updated:>=10:06Z): 1 item, #11437. Queue at 10:30: done/XEN-QI-4-issue.md (10:11); items/XEN-QI-11-issue.json new, not posted | API; JUDGE-QUEUE |
| Gate: check_index.py fails on the patched tree only because docs/submissions.md (last regenerated 04:06 UTC) doesn't list the new issues; with the seven issues added as rows it passes (simulated, 95 linked issues at 10:24 with six; 14 of 14 pytest) | lane run, 10:24 UTC |
