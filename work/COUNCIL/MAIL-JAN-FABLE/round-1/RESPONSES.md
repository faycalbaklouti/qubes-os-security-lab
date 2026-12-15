# Responses, council MAIL-JAN-FABLE round 1 (plan), author anthropic/claude-fable-5-2

Round result: blocking (3 valid critiques, 7 blocking points). Every point is answered below. The decision
is recorded at the end of PLAN.md. Outcomes: accepted (with the change), out of scope (recorded as its own
item), rejected (with the reason and its evidence).

## GPT 6.3 Astra, BLOCKING

1. The plan assigns sending to an AI judge; Xen's AGENTS.md rule 2 says the human is the author and the
   sender. Out of scope for the text, recorded as its own item for the account owner. I can't decide who
   sends: the brief for this text says "for the mail judge to send", and the owner's standing instruction is
   "There is no human to hand tasks to, so all work, replies included, stays AI-done and disclosed, even when
   a maintainer asks for a human" (workspace AGENTS.md). No wording resolves the conflict with Xen's rule,
   so it is carried to the owner: SUMMARY.md, "Decisions for the orchestrator", and the queue item note
   "SEND DECISION", which tells the judge not to send before the orchestrator has confirmed it. What the
   text does about it: it tells Jan the fact in plain words ("AI models ... write and send the mails, this
   one included. No person reviews a patch or a mail before it goes out."), so Xen decides knowing it.
2. "No further patches until he has decided" conflicts with the offer to send 2/2. Accepted. 2/2 is no
   longer offered as a question. The text says it goes out only if a maintainer asks for it, and the hold
   covers everything else.

## GPT 6.3 Astra, NON-BLOCKING

1. Drop the 35-of-36 count. Accepted: the count was evidence for the concession and is not in the mail. The
   mail says "You're right, there are none."
2. "No Signed-off-by is possible" hides whose constraint it is; don't repeat the take-over request.
   Accepted: "The patches are RFC only because I can't add a real-name Signed-off-by." No take-over request.
3. Keep the technical question on 1/2 and name both forms. Rejected, because Gemini 4 Neon's blocking point
   2 has the better evidence (see there): the question is dropped.
4. 2/2: no SMTP detail, offer only on request. Accepted.
5. "An independent automated audit"; the Qubes OS project doesn't run it. Accepted: "The audit is my own
   project, not the Qubes OS project's."
6. Split the statements on what the models do and what no person does; describe this reply's own
   arrangements accurately. Accepted: two sentences, and "this one included" for the reply. The review of
   this text by other models is in the last line. Note for the judge in the queue item: if the owner reads
   or changes this reply before it is sent, that sentence has to say so.
7. "Until he has decided": the project decides, not Jan alone. Accepted: "which would the project prefer"
   and "until the project has decided".
8. Use one term for non-security bugs and leave the disclosure route out. Accepted: "bugs that are not
   security issues by Xen's definition", then "such bugs". No word on a route.
9. Put jan@xenproject.org in To only. Rejected. The three critics give three different answers (new address
   only; old in To and new in Cc; new in To and old in Cc). Evidence: he changed MAINTAINERS to
   jan@xenproject.org himself (msg00667, MAINTAINERS:216 and :632 at 8deb1ca947a0), and he wrote this very
   mail from jbeulich@suse.com on 14 Dec. So both addresses get it; To carries the address he asks mail to
   go to, Cc the one he wrote from. That is also the header set the brief names (reply/headers.json).
10. "Two to five lines each" is no template. Accepted: no fixed size per answer; three verbatim quote
    blocks, plain text, own lines at most 72 columns.
11. The final disclosure is our requirement, not an upstream trailer. Accepted: the sentence stays, wraps
    over three lines, and no tag is added.

## Gemini 4 Neon, BLOCKING

1. The 35-of-36 tally in visible prose. Accepted, as GPT 1: not in the mail. PLAN.md now marks it as
   evidence only, and CONTEXT says it counts mails, not series.
2. The technical question on 1/2 is manufactured. Accepted: dropped. Evidence: Jan frames his point as "a
   more general question" (msg00976), so a question about one hunk answers something he didn't ask. The RFC
   tag never stood for a design question, and the mail says so; a question added now would contradict that
   sentence. The fix is one line in his own loop from 80589800ae62, where scaling the count is the minimal
   change (Xen AGENTS.md 3.1, one logical change per patch); an index rewrite is not a real alternative. I
   also withdraw the blind judges' verdicts as evidence of maintainers' preference: they are our own
   reviewers.
3. Automated sending left out; grammatical person not fixed. Accepted. Active voice with the models as
   agent: "AI models find the bugs, write and test the patches, and write and send the mails, this one
   included." Person: see Opus 1.
4. The decision is the project's, the hold was narrowed to patches, and point 2 clashed with point 3.
   Accepted: question and hold address the project; the hold covers "all submissions for such bugs"; 2/2
   "goes out ... only if a maintainer asks for it".

## Gemini 4 Neon, NON-BLOCKING

1. Swap To and Cc for his two addresses. Rejected, see GPT 9.
2. Style of the planned bullets (existential "no Signed-off-by is possible", doc paths, repeated negative
   clause, semicolon chain). Accepted: no doc path or rule number in the mail; "bugs that are not security
   issues by Xen's definition" once, then "such bugs"; the audit facts are four short sentences.
3. Pin the model ledger. Accepted: PLAN.md records it (verification by Claude Opus 5.5, lane
   XEN-VTD-REPLY-20261214, 43 of 43 assistant messages; text by Claude Fable 5.2; review by the critics
   that returned a valid critique: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5).
4. Quoting hygiene and the full Subject. Accepted in part: no nested self-quotes, one attribution line,
   the exact Subject. The "[1]" stays in the quoted line: his two lines are quoted verbatim, and cutting
   his footnote list while trimming is normal list practice. Quoting only the parenthetical would lose the
   sentence that says which patch is meant.

## Claude Opus 5.5, BLOCKING

1. The plan never decides who "I" is. Accepted. "I" is the account owner and stands only in sentences that
   are true of the owner: "I can't add a real-name Signed-off-by", "My mail provider rejected it because I
   had reached its sending limit", "All the RFC patches I sent", "The audit is my own project", "I have
   stopped all submissions for such bugs" (the owner's decision of 14 Dec to stop non-security submissions).
   Where the models act, the sentence names them. The 2/2 sentence has the patch as subject ("The patch goes
   out ... only if a maintainer asks for it"), not an "I" that sends.

## Claude Opus 5.5, NON-BLOCKING

1. Drop the count. Accepted (GPT 1).
2. The question on 1/2 must name both forms. Rejected: the question is dropped (Gemini 2).
3. Link 2/2 at its tracker commit instead of asking. Rejected: the tracker has no patch file for 2/2 at a
   public commit (only test logs under proofs/xen__staging-rfc-e2e-2026-12-12/), Xen reviews patches on the
   list, and the two other critics want it held unless asked. Accepted: no "554", no "at SMTP time".
4. "Until he has decided" names the wrong party. Accepted (GPT 7).
5. Tie the security carve-out to Xen's own definition, and record that no security kit goes to xen-devel
   before Jan answers or the route is decided. Accepted: "by Xen's definition" is in the mail without a
   section number (Gemini's point about quoting their rules at them). The queue item gets two notes: sort
   the pending kits by Xen's section 5.1 and hold what Xen calls an ordinary bug (for example the ioreq
   stub-domain kit), and the recommendation that no kit goes to xen-devel before the project answers or the
   owner has decided the route.
6. The closing line understates a mail that models wrote and sent. Accepted as proposed: the line stays
   (fixed by the owner) and the body sentence carries the full fact.
7. Split the ask and the hold. Accepted: two sentences.
8. Header: new address in To, old in Cc; check Andrew's and Roger's addresses. Accepted: MAINTAINERS:633-635
   at 8deb1ca947a0 has andrew.cooper3@citrix.com, roger.pau@amd.com and teddy.astie@vates.tech, as on Jan's
   mail.
9. Quote only Jan's lines. Accepted.

## Choice

GPT and Opus chose A, Gemini chose A without the question on 1/2. Decision: A without the question on 1/2,
for the evidence given under Gemini 2. Open questions: (1) no technical question; (2) keep "not the Qubes OS
project's"; (3) scope "bugs that are not security issues by Xen's definition", no word on a route; (4) new
address in To, old in Cc.
