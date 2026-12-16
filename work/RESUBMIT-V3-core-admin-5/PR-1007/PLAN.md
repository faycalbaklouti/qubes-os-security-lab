# PLAN: QubesOS/qubes-core-admin#1007 under the 15 Dec standards

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-5), 16 Dec 2026.

## Problem

"tarwriter: check a whole zero buffer at once [perf:low]", head `5ba01b24`, +95 (9 code lines, 86 test lines),
open since 10 Dec, no comment but codecov. Before a backup writes a volume, the sparse-map scan compares every
512-byte block with a zero block; the PR checks a full all-zero buffer at once. Nobody reported a slow scan;
the measurements show less scan CPU time (median 7.97 s to 4.48 s on a template root volume, bare metal) but one
backup per build took 15.0 s and 15.4 s, which says nothing about backup time either way.

## Options

A. Withdraw: close with one short comment, push nothing (decision of lane RESUBMIT-CODE-core-admin-w2a by
   Claude Fable 5.2, two plan rounds, the second clean with GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
   all choosing it; COUNCIL/RESUBMIT-w2a-PR1007).
B. Keep the code, split tests out, new body. Rejected: `test_022` patches `range` in the module to count loop
   iterations (tests how the loop is written), `test_021` pins an incidental result, and the gain isn't one
   users notice (code skill C0.4, C3.4).
C. Rewrite smaller (one commit, the first block of a zero buffer through the existing loop, one test).
   Rejected: still asks a backup-code review for a gain nobody asked for.

Preferred: A. Evidence: marmarek on our #999 "This looks like excessive micro-optimization"; marmarta on
qubes-desktop-linux-manager#364 (under 1 s at start-up) "not worth it, thanks"; marmarek on qubes-devel
(msg06016) to put user-reported problems first; the guide section 7 lists #999's "no excessive
micro-optimization". Nothing on the PR or in qubes-issues since 14 Dec changes this (snapshot of 16 Dec 05:11
UTC: only the codecov comment, head unchanged).

## The text

One closing comment, written by prose_writer.py (`--kind reply`) from FACTS.md, then one cut-only round
(`council.py --kind reply`). Visible: the decision first ("I'm closing this."), the two reasons in plain words
(no user report names the scan; I measured a faster scan, not a shorter backup), the one measurement link. No
numbers, no offer to reopen, no quoting maintainers back at them. Ends with `Written with AI assistance
(<steps and models>).`

The live PR body has lab qube names in its folds (`e2e-px2-a`, `px2base1007`, ...). This item doesn't edit the
body at all (round 1: an edit outside review is not allowed). SUMMARY.md records the names for the orchestrator
as a separate point.

## After round 1

Reasons reworded: I couldn't find a user report about this scan; the scan used less CPU time, and I couldn't
tell whether backups finished sooner; the measurements don't establish a benefit users would notice. The choice
rests on marmarek's qubes-devel request (msg06016) and #999, with #364 as supporting evidence only.

## Queue

Kind `pr-withdraw` (as the earlier held item used): close the PR with the comment, push nothing. No shape round:
no tree ships.
