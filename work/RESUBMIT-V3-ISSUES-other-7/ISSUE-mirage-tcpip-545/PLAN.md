# PLAN: mirage/mirage-tcpip#545 rework (issue-edit, title kept)

## Problem
`Ndpv6.handle` raises `Invalid_argument` on six malformed IPv6/ICMPv6 packets instead of dropping them, and `Ipv6.input` (src/ipv6/ipv6.ml line 100) calls it without a handler, so the exception reaches the network driver's receive callback. The current body narrates how the harness was built, repeats the six results twice (table and fold), and carries one unsupported claim (that robur-coop/qubes-miragevpn "still pins" mirage-net-xen 2.1.5: its config.ml asks only for >= 2.1.3), so it must be rewritten.

## Facts that stay
- Six packet shapes from the harness log (proof page, ndpv6-harness.log lines 7-15), control T7 still answered.
- Upstream main unchanged since 6147c0c (git log checked 16 Dec); no comments, labels or linked PRs on the issue (snapshot 16 Dec 04:07 UTC).
- mirage-net-xen 2.1.9 catches callback exceptions in rx_poll and logs "Callback FAILED with exception" (permalink lib/netif.ml at 03d7ac1); other drivers not checked; nothing run in a unikernel.
- Bounds-check patch exists on the proof page, offered for discussion; non-security PRs are paused on our side, so no PR is offered beyond "on request".

## Options
A. Terse mirage-style report (maintainer issues #537, #513 are 3-6 sentences, plain paragraphs, no headings): sentence 1 what happens, one sentence on where it surfaces, a short list of the six packet shapes (no exception text), one sentence on the observed driver effect with permalink, one sentence on the harness and the patch with the proof link, one fold with the decisive harness lines (run A only), the AI sentence.
   + reads in 30 s, every claim linked; - the list is still six lines.
B. Three sentences plus proof link, no packet list, no fold.
   + shortest; - the reader must open the proof page to see which inputs fail, and the issue then claims a result without its trace (rule: one fold with the decisive lines).
C. Keep the current structure, only drop the unsupported sentence.
   + least change; - keeps the build narration, the duplicated table/fold and run B (patch result) that belongs to a PR, not an issue.

## Maintainers' preference (evidence)
mirage-tcpip issues by maintainers (hannesm #513, #530; reynir #537; dinosaure #446) are short prose, state the behaviour and the code spot, and paste raw output in a code block when it is the evidence (#446). Option A matches that; the fold keeps the code block out of the way.

## Choice
Option A. Title unchanged ("Ndpv6.handle raises Invalid_argument on some malformed IPv6/ICMPv6 packets [bug:low]"): it names the function a library maintainer searches for, like #513 "unix stack may raise in `listen`".

## Decision after council round 1
Option A, revised. Evidence links: https://github.com/mirage/mirage-tcpip/issues/513, /530, /537, /446 (examples of how this repository's issues read, not a stated rule). Open with the behaviour in plain words, then the caller with its permalink. Present the driver effect as source reading only and say no unikernel was run. Give no patch or PR offer. Use one plain fold with the revision, command, six FAIL lines and the control PASS. End with the AI sentence.
