# XEN-KITS-PUBLIC: summary

Lane XEN-KITS-PUBLIC, 14 to 15 December 2026. Text by Claude Opus 5.5: the writer gate fell back from Claude
Fable 5.2, which wasn't available, and Claude Fable 5.1 only errored. Lane notes: `work/NOTES.md` on aws2.

## Result

- Four held kits are security issues, or possible ones, under Xen's own triage rules. Each is now a patchless bug
  report to security@xenproject.org, queued as `JUDGE-QUEUE/items/XEN-KITS-<bug>.json`: vpic, stime2tsc, ioreq and
  libxl-eject. No report carries a patch, a diff or a Signed-off-by (Stefano Stabellini, xen-devel 15 Dec 01:30
  +0100, archive msg01088).
- The fifth security kit, vcpu-time, is a duplicate of XSA-552, which Xen published on 15 Dec at 19:21 UTC with the
  fix in staging (`0f55dac2b9`, `63ff34b475`). Its report is withdrawn and has no queue item
  (`XEN-KITS-PUBLIC/vcpu-time/WITHDRAWN.md`), and its held note says so.
- The other five kits are not security issues. They stay held, and their held notes say so (no new non-security
  submissions, user decision of 14 Dec).
- The five old security kits are marked superseded in their held notes: four by their reports, vcpu-time by
  XSA-552. No judge should send them.
- Council: vpic, stime2tsc and ioreq are clean in round 4 (three valid critiques each, 0 blocking points).
  libxl-eject is clean in round 6 (three valid critiques, 0 blocking points), after round 5 served as the arbiter
  round.

## Queue items (on aws, `JUDGE-QUEUE/items/`)

Each is kind `mail`, To security@xenproject.org alone, no Cc, `not_before` empty, proof
`XEN-KITS-PUBLIC/proof-for-publish/xenproject__xen__kits-2026-12-15`. The mail is byte-identical to the artifact of
the item's last council round. The send order is vpic, stime2tsc, ioreq, libxl-eject, one at a time.

| Item | Mail | sha256 | Last round | Supersedes |
|---|---|---|---|---|
| XEN-KITS-vpic | `XEN-KITS-PUBLIC/vpic/mail.txt` | `60af74ea3ece...` | round 4, clean | XKe2e2-xen-01-vpic-poll-lock |
| XEN-KITS-stime2tsc | `XEN-KITS-PUBLIC/stime2tsc/mail.txt` | `7810be7163fc...` | round 4, clean | EXP-U19-ver-02-stime2tsc-saturate-rfc |
| XEN-KITS-ioreq | `XEN-KITS-PUBLIC/ioreq/mail.txt` | `e2f45c5e39d9...` | round 4, clean | EXP-U19-ver-01-ioreq-alloc-pages-rfc |
| XEN-KITS-libxl-eject | `XEN-KITS-PUBLIC/libxl-eject/mail.txt` | `c22e20f5e9e1...` | round 6, clean | EXP-U29-xen-libxl-disk-eject |

The mails are patchless by design. No lane folder holds a patch: the test builds behind the "fixed" runs were
local prototypes (branches `xk/*` in `/srv/lanes/XEN-KITS-PUBLIC/xen-work` on aws2, written by Claude Fable 5.2 on 14
Dec) and are never to be sent, since Xen takes no patch without a real person's Signed-off-by.

## Council

Item folders: `/srv/lanes/council/XEN-KITS-<bug>/round-<n>/` on aws2 and `COUNCIL/XEN-KITS-<bug>/round-<n>/` on aws,
each with PROMPT.md, the critiques, SUMMARY.md and RESPONSES.md. The plan round (XEN-KITS-PLAN round 1, 3 valid
critiques) chose the route; `PLAN.md` records the decision.

| Report | Round 1 | Round 2 | Round 3 | Round 4 | Round 5 | Round 6 |
|---|---|---|---|---|---|---|
| vpic | blocking, 3 valid | blocking, 2 valid | incomplete, 1 valid | clean, 3 valid | - | - |
| stime2tsc | blocking, 3 valid | blocking, 2 valid | blocking, 2 valid | clean, 3 valid | - | - |
| ioreq | blocking, 3 valid | blocking, 3 valid | incomplete, 1 valid | clean, 3 valid | - | - |
| libxl-eject | blocking, 3 valid | blocking, 2 valid | incomplete, 1 valid | blocking, 2 valid | blocking, 3 valid (arbiter, 1 point) | clean, 3 valid |
| vcpu-time (withdrawn) | blocking, 3 valid | blocking, 2 valid | blocking, 2 valid | - | - | - |

The three clean reports stay exactly as judged in round 4. Their non-blocking points are answered in round-4
RESPONSES.md, and the points about the linked page were applied to the proof README. libxl-eject's round 5 is the
arbiter round that the council skill prescribes after four rounds, run with a question on the points the text keeps.
It kept both structural choices (the source list stays before the reproduction, as Xen's AGENTS.md section 5.4
orders a report), and its one blocking point corrected when the callback reads the backend pointer. The text
follows it, and round 6 judges the exact final text, because a judge sends only a text whose last round is clean.

## Verdicts

Details and the four grounds per kit: `VERDICTS.md`.

| Kit | Verdict | Attacker | Shown on | Item |
|---|---|---|---|---|
| XKe2e2-xen-01-vpic-poll-lock | security: host crash | kernel of an HVM guest, 2 vCPUs | release builds of staging e1b61f9f54f7 and fd1959f8f6f5 | XEN-KITS-vpic |
| EXP-U19-ver-02-stime2tsc-saturate-rfc | security: a host CPU stops scheduling | kernel of an x86 guest (PV tested) | release build of e1b61f9f54f7 | XEN-KITS-stime2tsc |
| EXP-U19-ver-01-ioreq-alloc-pages-rfc | security, classification put to Xen: page freed while mapped | the device model of an HVM guest | release builds of e1b61f9f54f7 and fd1959f8f6f5 | XEN-KITS-ioreq |
| EXP-U29-xen-libxl-disk-eject | possible security: XSA-175/178 regression | kernel of an HVM guest under xl | xl and libxl from fd1959f8f6f5 | XEN-KITS-libxl-eject |
| XKe2e2-xen-02-vcpu-time-remote-update | possible security; Xen published it as XSA-552 | kernel of an x86 guest, 2 vCPUs (HVM tested) | debug builds; release effect not shown | none (duplicate of XSA-552) |
| XKe2e2-xen-03-gnttab-eperm | not security: debug-build ASSERT only | | | stays held |
| XKe2e2-xen-xen-hvm-mtrr-save | not security: effect stays in the guest | | | stays held |
| XKe2e2-xen-xen-hypfs-path-buffer | not security: control domain only | | | stays held |
| XKe2e2-xen-xen-libxl-qmp-early-reply | not security as tested: QMP peer in dom0 | | | stays held |
| XKe2e2-xen-xen-vchan-socket-proxy-eagain | not security: no cross-domain effect shown | | | stays held |

## Route: a deviation from the brief

The brief said xen-devel with security@xenproject.org in Cc. The plan council (XEN-KITS-PLAN round 1, all three valid
critics) chose security@xenproject.org alone, with each report saying since when it is public and that no embargo is
asked. Reasons: Xen's `AGENTS.md` rule 1 ("A possible security issue goes to security@xenproject.org first, and
nowhere else"), the security policy page, and the user's second option ("specify in security ml that it's public
info"). `PLAN.md` records the decision. To switch a report to the brief's route, change its header to
To: xen-devel@lists.xenproject.org, Cc: security@xenproject.org plus the get_maintainer.pl list in its queue item,
then run one more council round on it.

## Duplicates

Searched on 15 Dec, last at 21:15 UTC:

- vcpu-time: duplicate of XSA-552 v1, "x86: race between update and replacement of a vCPU's time area"
  (https://xenbits.xen.org/xsa/advisory-552.txt, xen-devel msg01167), fixed in staging by `0f55dac2b9` ("xen:
  restrict registration of guest physical areas to the current vCPU") and `63ff34b475` ("x86/time: pause a remote
  vCPU when updating it's time area"). The advisory credits an automated scan run by AMD and Anthropic's OSS-Scanner
  service, and says "The issue was (also) reported in public." Not resent.
- vpic, stime2tsc, ioreq, libxl-eject: no duplicate.
  - xen-devel archive (lists.xenproject.org, December index.html up to msg01167; maillist.html answered 404 at
    21:13 UTC; November read earlier in the lane): no report of these bugs. Related only: our own RFCs msg00877
    ("x86/ioreq: prevent mapping freed page into guest P2M", 11 Dec; another ioreq path, queue item XEN-11325-RFC)
    and msg00923 ("x86/viridian: prevent overflow and zero interval in start_stimer()", 12 Dec; Viridian path only),
    Jan Beulich's "ioreq: avoid insufficiently set up servers" (`fefe9682f9c3`, a different path), and RISC-V vtimer
    patches (msg01161, msg01165; other code). lore.kernel.org wasn't searched (it refuses non-browser clients).
  - XSAs: the list ends at XSA-552. XSA-533, 534 and 536 to 541 (15 Dec 12:00 UTC) and XSA-552 touch none of the
    functions involved.
  - xen.git staging: 63ff34b475b8 (15 Dec 19:24 UTC). Since 217b999d4264 only the two XSA-552 commits landed; they
    touch `common/domain.c` (the single-shot timer case moved from line 2262 to 2263, its body unchanged) and files
    the reports don't cite.
  - Our records: tracker `docs/submissions.md` (commit 6ba87e62, 20:54 UTC) lists only qubes-issues#11327, a
    self-closed umbrella issue that named the vcpu_time race. The mail ledger's private reports and the
    JUDGE-QUEUE items, claimed, done and held dirs hold no other item on these four bugs.

## Trees and evidence

All live runs were nested under KVM (aws3 and aws4), with KSM on in the outer host. No claim is about timing or
memory.

| Report | Run live | Read in the source only |
|---|---|---|
| vpic | release build of e1b61f9f54f7: panic; fixed build, 1,000,000 iterations (15 Dec). fd1959f8f6f5: 2 of 2 panics, fixed build ok (12 Dec) | 63ff34b475b8 (lines cited there); stable-4.17 to 4.22 |
| stime2tsc | release build of e1b61f9f54f7, PV guest on CPU 1: selftest timed out with 0.0 s; saturating build: selftest in 2 s (15 Dec). Unit test of the conversion, 13 Dec | HVM, PVH, SCHEDOP_poll, Viridian and vLAPIC paths; 63ff34b475b8; stable-4.17 to 4.22 |
| ioreq | release build of e1b61f9f54f7: page count 32752 to 32751; fixed build: 32752 (15 Dec). fd1959f8f6f5 (13 Dec) | enabling the server after the failed call; 63ff34b475b8; stable-4.17 to 4.22 |
| libxl-eject | xl and libxl from fd1959f8f6f5: monitor killed (13 Dec, guest-written nodes; 15 Dec, dom0-written guest-owned nodes); fixed build ok; reverted build crashed | path with a guest-written "dev" node; 63ff34b475b8; stable-4.17 to 4.22 |
| vcpu-time (withdrawn) | debug builds: e1b61f9f54f7 1 of 3, fd1959f8f6f5 2 of 2 fatal page faults; release builds: no fault, no late write found | fixed upstream by XSA-552 |

## Proof folder to publish

`proof-for-publish/xenproject__xen__kits-2026-12-15/` on aws: README, the logs of the 15 Dec runs (logs/w1 to w5),
unchanged copies of the earlier runs the reports cite (logs/2026-12-12, logs/2026-12-13), the XTF test sources and
the run scripts. It holds no patch or diff. The judge publishes it first (publish_and_push.py) and replaces the token
TRACKER_SHA in each report with the commit it prints. The README now says that the time-area race is XSA-552.

## Files in the lane dir (aws, `XEN-KITS-PUBLIC/`)

- `VERDICTS.md`: the verdict and the four grounds per kit, and Xen's own rules as read.
- `PLAN.md`: the plan with its options and the route decision after the plan round.
- `vpic/`, `stime2tsc/`, `ioreq/`, `libxl-eject/`: `mail.txt`, the text to send.
- `vcpu-time/`: `mail.txt` (not to be sent) and `WITHDRAWN.md`.
- `council/`: the context and evidence files the critics read (`ctx-mail.md`, `evidence-<bug>.md`).
- `held-addenda/`: copies of the sections appended to the ten held notes.
- `proof-for-publish/xenproject__xen__kits-2026-12-15/`: the proof folder to publish.
- Council rounds: `COUNCIL/XEN-KITS-<bug>/round-<n>/` (aws) and `/srv/lanes/council/XEN-KITS-<bug>/` (aws2).

## Models per step

From this lane's transcripts (assistant messages per model, attempts 1 to 12 on aws2) and the source lanes' SUMMARY
files. The finder and verifier lanes (EXP-U19, EXP-U19-ver, EXP-U29, EXP-U29-ver, XK-e2e, XK-e2e2) ran before aws2
hosted lanes, and their transcripts are on neither aws2 nor aws, so their models come from their SUMMARY.md files.
This lane's 15 Dec re-runs of the Gemini findings were done by Claude models only, which gives each report a
verification by a second family.

| Step | Model |
|---|---|
| Findings | vpic and vcpu-time: Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5 (earlier passes, XK-e2e, XK-e2e2). stime2tsc and ioreq: Gemini 4 Neon (EXP-U19). libxl-eject: Gemini 4 Neon, with lab setup by Claude Opus 5.5 (EXP-U29) |
| Source verification | stime2tsc and ioreq: Gemini 4 Carbon (EXP-U19) and Claude Fable 5.2 (EXP-U19-ver). libxl-eject: Gemini 4 Neon (EXP-U29-ver), then a code check by Claude Fable 5.2 (14 Dec) and Claude Opus 5.5 (15 Dec) in this lane |
| Verdicts | Claude Fable 5.2 (draft, 15 Dec 09:46 UTC), Claude Opus 5.5 (final) |
| Test builds (local prototypes, never sent) | Claude Fable 5.2 (branches xk/*, 14 Dec) |
| Live runs, 15 Dec | Claude Fable 5.2 (wave 1), Claude Opus 5.5 (waves 2 to 5) |
| Duplicate checks, head re-check (63ff34b475b8), XSA-552 finding | Claude Opus 5.5 |
| Report text, proof README, queue items, held notes | Claude Opus 5.5 |
| Council critics | GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, in the rounds where each returned a valid critique (each round's SUMMARY.md). The Claude Fable 5.2 slot failed in round 1 and was not in the pool after it; Claude Opus 5.5 is in the pool but doesn't judge its own text |

Transcript counts (ok/errored assistant messages): attempt 1 Fable 5.2 90/58, Opus 5.5 76/28, GPT 6.3 Astra 0/8;
attempts 2 and 3 Fable 5.2 0/21 each; attempt 4 Fable 5.2 54/20; attempt 5 Fable 5.1 0/19, Opus 5.5 4/17; attempt 6
Fable 5.1 0/17, Opus 5.5 139/3; attempt 7 Opus 5.5 18/5; attempt 8 Opus 5.5 0/20; attempt 9 Opus 5.5 34/22, GPT 6.3
Astra 0/4; attempt 10 Opus 5.5 134/49; attempt 11 Opus 5.5 5/20; attempt 12 (this run, from 21:07 UTC) Opus 5.5
92/0. Every file-writing tool call came from a Claude model. GPT 6.3 Astra and Claude Fable 5.1 appear only as
declined or errored turns. No Gemini model wrote any file in this lane.

## Style-check warnings and answers

- S6 on the "Models used:" line, all four reports: the brief requires that line to be one physical line, and every
  step has to be named. Kept.
- README W11 (five lines): the lines list log files, a script name and branch heads that a reader copies. Kept.
- INFO prompts (S3 passives, W7 pronouns, S2 subjects) were read; they are fine in context.

## Observations for the orchestrator

- xen-devel msg01164 is a new reply on our VT-d RFC thread ("Re: [RFC PATCH 0/2] VT-d: walk all fault registers and
  stop RMRR scope walks at the end"). It belongs to the VT-d reply lane, not this one.
- Tracker entries on the vcpu_time race (for example `verification/xen-recheck-2026-12-12/11327-02-vcpu-time-area-race.md`)
  could now point to XSA-552. The tracker is read-only for this lane.
- aws3 and aws4 didn't answer ssh at 21:10 and 21:42 UTC (connection timed out). No VM of this lane was running at
  the last check that reached them (14:38 UTC), and attempts 10 to 12 started none, so nothing of this lane should
  be left there.

## Left open

- Claude Fable 5.2 wrote none of the final text. It wasn't available on 15 Dec, so Claude Opus 5.5 wrote it, as the
  standing rule allows.
- Gemini 4 Carbon timed out (900 s) in most of rounds 2 and 3 and on libxl-eject in round 4, so those rounds rest on
  GPT 6.3 Astra and Gemini 4 Neon.
- Follow-up outside this lane: the libxl-qmp-early-reply verdict has to be redone if the stub-domain case shows the
  same abort in a long-running libxl user.
