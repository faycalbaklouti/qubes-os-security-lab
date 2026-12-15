# PLAN: tell security@xenproject.org that the ioreq P2M bug is public

Item XEN-11325-RFC. This revision: anthropic/claude-fable-5-2, 15 Dec (resumed lane). The first plan and
text were written on 14 Dec by anthropic/claude-opus-5-5 after Fable 5.2 declined a turn; rounds 1 and 2
judged those (their RESPONSES.md), and round 3 died with the lane after one answer (round-3-attempt1).

## Problem
On 2 and 10 Dec we reported a Xen ioreq bug privately to security@xenproject.org: code with a device-model
stub domain's privileges can make Xen free a host page while it stays mapped read/write in the target HVM's
P2M and IOMMU tables. The bug has been public since 2 Dec (QubesOS/qubes-issues#11325), and we sent it to
xen-devel on 11 Dec (our RFC, msg00877), but nothing on this side shows that the security list was told so.
The user asked: "send to xen devel or specify in security ml that it's public info", "no embargo for our findings".

## Facts (sources in NOTES.md)
- msg00877: sent 11 Dec 20:45 UTC, delivered to the list 12 Dec 04:56 UTC, Cc eight maintainers, not
  security@; it names the private report and #11325. No follow-up in the list index up to msg01140
  (15 Dec 09:41 UTC).
- Not fixed: staging 3ddf525d3708 (15 Dec) has no commit on the ioreq, P2M or memory files since 8deb1ca947a0.
- Private reports: 2 Dec 14:08 UTC and 10 Dec 03:21 UTC, no reply recorded. Their text is only in the Sent
  folder. The 9 Dec draft behind the second says "Public status (no embargo requested)", and our tracker
  advisory says that mail went out "with no embargo requested".
- Xen security policy: "If the vulnerability is not already public, security@xenproject will negotiate
  with discoverer regarding embargo date and disclosure schedule."
- Stefano Stabellini, xen-devel msg01088, 15 Dec: Xen can't take patches without a person's Signed-off-by;
  "Bug reports without a patch, ideally with a short description and a reproducer" are welcome. The
  owner's rule since then: nothing we send to a Xen Project list carries a patch.
- Eight advisories (XSA-533, 534, 536 to 541) are embargoed until 15 Dec 12:00 UTC; their content is unknown.

## Options
A. Short reply in our private thread with security@xenproject.org: public, no embargo asked, sent to
   xen-devel on 11 Dec.
B. Reply in the msg00877 thread on xen-devel with security@ in Cc: the same bug again as a report without
   a patch (description and reproducer), plus its public status.
C. Send nothing.

## Trade-offs
- A gives the team the one fact its policy turns on, in the report's own thread, with no list traffic.
  It repeats us if a report already said so.
- B is the form Stefano asked for. But it is a second list mail about a bug whose description is already
  there, from a sender Jan Beulich told "You have sent quite a few patches" (msg00976), and the brief for
  this item rules it out: "If the fix or this report is already on xen-devel, don't post it again".
- C is right when a report already said the bug is public: the user's request was then met on 10 and 11 Dec.

## Decision: A, behind checks the judge runs (send-command.txt; this lane has no mailbox)
The three critics of round 1 and the one answer of round-3-attempt1 chose A over B and C under such checks.
0. Not before 15 Dec 13:00 UTC: hold if a published advisory covers this bug (the team has handled it).
1. Find both reports in Sent; hold if either can't be read. Never send with the file's own subject.
2. Hold on any reply written by a person, in our thread with security@xenproject.org or in the
   msg00877 thread, and on a later mail of ours to security@xenproject.org that says this bug is public.
3. Hold if either report already told the team that the bug is public. This is the expected outcome.
4. Hold if msg00877 has a follow-up: that reply decides what we say next.
5. Thread under the 10 Dec mail (its Message-ID and exact subject). To security@xenproject.org only.

## Text decisions
1. Sentence 1 gives the status and our position together: the bug is public, so I'm not asking for an
   embargo on it. "it" can only be the bug, because the mail names no report; the position can't reach
   the other bugs of the 2 Dec report.
2. Sentences 2 and 3 give the two public places with their dates, and the two links follow in that order.
   Sentence 3 names security@xenproject.org, because maintainers on the team were Cc'd by name.
3. The msg00877 link points at the public record on xen-devel; the note itself carries no patch.
4. Left out: mechanism, test results, staging state, Stefano's answer, any classification, request,
   question or greeting. The thread already holds the report, and the reply to Stefano is its own item.
5. Plain text; prose wraps at 72 columns, URLs and the one-line disclosure don't.
6. Last line: Written with AI assistance (...), naming completed work only: fact check and text by the
   two models that did them, review by the critics of the final round. If a critic named there fails in
   that round, the line changes and the round is run again.

## Outcome (15 Dec, after round 3)
Round 3 judged the text above: clean, three valid critiques, no blocking point (GPT 6.3 Astra "ready";
Gemini 4 Neon and Claude Opus 5.5 "ready after the non-blocking changes"). All three chose A behind the
checks, expect the checks to end in C, and rejected B. Chosen: A. mail.txt is unchanged since that round.
The non-blocking points changed send-command.txt (an unclear advisory, an unreadable page, any person's
reply in either thread, the In-Reply-To fallback) and the sending date in this file
(RESPONSES.md of round 3).
