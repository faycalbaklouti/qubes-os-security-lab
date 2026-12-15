# PLAN (second version, 15 Dec): what to post on QubesOS/qubes-issues#11352 now that our comment was answered

## Problem
ryrona2 asked whether traffic can leak while sys-firewall starts up or shuts down. Our comment 7695607994 answered
with runs that never started a qube while its firewall qube was booting, and it says "no connected qube can cause
that failure", which was never shown. A corrected answer is ready (77 runs recounted, every code line read again).

## What changed since the first version
The first version (rounds 1 to 3) replaced the comment in place, because nobody had quoted or answered it. On 15 Dec
08:30 UTC ryrona2 answered it (comment 7728618887, FACTS.md T4): they restate it ("the systemd startup sequence ended
with a failure, yet follow-up qubes were launched") and argue that forwarding should be blocked by default. So the
question of this plan is where the corrected answer goes. Its content was settled in rounds 1 to 3 and is kept: the
result first, both orders answered, the failed start and the stop by hand apart, no run counts, one link.

## Options
- E. Edit 7695607994 in place, as planned before.
- N. Leave 7695607994 as it is. Post one new reply to ryrona2: answer the follow-up, take back the unshown
  sentence in plain words, give the corrected answer, link the test record.
- M. Both: a small edit of 7695607994 (strike or remove the unshown sentence) and the new reply.

## Trade-offs
- E rewrites a text after someone answered it. The answer of ryrona2 would then follow a comment they never read,
  they get no notification, and their follow-up stays unanswered. The first version's own posting condition said to
  hold the edit if anyone commented after 7695607994.
- N adds one comment to a thread whose reporter refuses replies written with AI (comment 7691049352), and it
  notifies every subscriber. The old comment keeps its wrong sentence, but our next comment corrects it openly, and
  a reader of the thread sees both in order.
- M fixes the sentence at its source, but it is a second public action and still an edit after a reply. A
  strike-through is a stacked correction, and a silent removal changes what ryrona2 answered.

## Maintainers' preference (evidence)
- An answered text stays as it was: "never rewrite text a human has quoted" (description skill D3.8), "don't change
  the meaning of a thread after a reply" (clear-human-communication s. 6). No maintainer comment on this thread
  speaks to it, so this rests on our rules and on the first version's condition, which all three critics accepted.
- A follow-up question gets its answer in a comment: "After filing, answer what a maintainer asks, exactly and in a
  comment" (issues study, rule 10). ryrona2 isn't a maintainer, but the comment restates our text to check it.
- Verdict first, then the reason, short: first team replies have a median of 32 words (issues study s. 6, for
  example https://github.com/QubesOS/qubes-issues/issues/9227); "this is AI assisted, but perfectly concise"
  (https://github.com/QubesOS/qubes-manager/pull/470); "reading descriptions feels like a burden, due to
  repetitiveness" (https://github.com/QubesOS/qubes-core-admin/pull/905).
- Scope and mechanism exact: "I'd say currently it works as intended" after we asserted more than we showed
  (https://github.com/QubesOS/qubes-issues/issues/11414); "is correct, but the reasoning is wrong"
  (https://github.com/QubesOS/qubes-issues/issues/11320).

## Choice
N: one new reply, no edit of 7695607994. Three short paragraphs of plain prose, addressed to ryrona2 only:
1. The answer to the follow-up. Yes: when `qubes-firewall` fails at start, the rest of the firewall qube's boot goes
   on and `qubes-network` still turns forwarding on; dom0 reports a normal start and connected qubes start as usual.
   I saw it only with a failure I injected. #2248 asks to fail closed there.
2. Two corrections to "my comment above": the sentence on connected qubes was never shown, and its runs never
   started a qube while its firewall qube was still booting. Then both orders: dom0 guarantees neither (a qube
   starts while its firewall qube boots; a forced shutdown and a poweroff inside the firewall qube don't wait for
   connected qubes; a system shutdown is forced too and was not tested).
3. The result and its reason: no blocked IPv4 packet got through while a Fedora 44 or Debian 13 firewall qube
   started or shut down, as long as `qubes-firewall` started on the first try (Qubes OS 4.3.2), because inside the
   firewall qube forwarding comes on after the drop-by-default tables exist and goes off before they are deleted.
   One clause for IPv6 with its limit (state checked, no packet sent). The stop or restart by hand, as in this
   issue, as the other case where blocked packets pass. One link to the test record.

Decisions inside N:
- No position on the design question (block forwarding by default). The reply points to #2248 and stops, as our
  earlier comments left the direction to the maintainers.
- The IPv6 state check gets its clause in the body, so the word IPv6 in the disclosure line has its limit next to
  it (round 2 objected to naming it only in the disclosure).
- The disclosure names each step's model, read from the transcripts and from every council round, round 2's spare
  critic included.
- The proof page is published before the reply exists, so it links the question and the thread, not a comment.
- The counts page that 7695607994 links at a fixed commit gets its two-paragraph update on `main` as planned. The
  old comment keeps showing the old page, which is what a permalink is for.
- For the judge: publish the proof folder and the counts page in one tracker commit, put the README permalink in
  place of the placeholder, read the thread again, post one comment. No PATCH.

## Decision after round 4 (all three critics chose N; responses in round-4/RESPONSES.md)
One new reply, and comment 7695607994 stays untouched. The critics changed the planned content in five places:
1. Paragraph 1 states what was observed instead of "yes": the firewall service failed and both qubes still started.
   The failure was injected before the service created its tables, forwarding came on anyway, and blocked packets
   passed until the tables existed. Then #2248, then the retraction in the first person with a link to the comment.
2. Paragraph 2 opens with "dom0 doesn't guarantee either of your two orders". A qube "can start" while its firewall
   qube "is already booting". The order dom0 does enforce comes before its exceptions: without force it refuses to
   shut the firewall qube down while connected qubes run; force and a poweroff inside skip that check; the system
   shutdown is read from the code and marked as not tested.
3. Paragraph 3 gives the result and its reason in separate sentences, the stop or restart by hand with plain verbs
   and its reason, and the link.
4. The disclosure stays at step level, without IPv6 or hardware words, with the critics grouped under "review".
5. The judge holds, without posting, if any comment follows 7728618887 or the issue is closed or locked.

## Writer from round 5 (15 Dec 10:13 UTC)
The writer gate now runs this lane on Claude Opus 5.5, because Fable 5.2 access is constrained (workspace
rule of 15 Dec). The reply, the proof README and the counts page keep Fable 5.2's wording where it stands; the
edits by Opus 5.5 are listed in round-5/RESPONSES.md, and every disclosure names both writers. Round 5 reviews the
texts as they would be posted and published, and it is also the arbiter round the council skill asks for after four
rounds: its question puts the three points kept against a critic in round 4 to the critics.

Kept against one or two critics, with the reason in RESPONSES.md: one sentence on the IPv6 state check plus "I sent
no IPv6 traffic" (the lane's brief asks the reply to name that check, and it limits the result); the sentence on
stopping or restarting by hand (the brief, and two of three critics); "drop-by-default tables" instead of "firewall
rules" (the daemon reports ready before it loads the qubes' rules, so the tables are what holds).

## Round 5 result and round 6 (15 Dec, from 10:57 UTC; writer Claude Opus 5.5)
Round 5 never finished: the session that started it ended at about 10:48 UTC and its council process ended with it.
GPT 6.3 Astra's critique is complete (4 blocking points, all on the texts, none on the choice: it chose N again and
kept the three disputed points with narrower wording). Claude Fable 5.2 answered with an empty text (its access is
constrained), and Gemini 4 Neon was stopped mid-run. round-5/SUMMARY.md records that by hand, round-5/RESPONSES.md
answers every point of Astra's critique, and round 6 reviews the revised texts with a full council.

Thread re-read at 11:05 UTC (anonymous API): 11 comments, the last one still ryrona2's 7728618887 (edited at 08:31:52
UTC; its text is the one in context-thread.md), issue open and not locked. So choice N stands: one new reply to
ryrona2, and 7695607994 stays as it is. The queue item is a new comment, not a comment edit. It replaces the held
item EXP-11352-ORDER-comment-7695607994-edit and has no writer paths: under the workspace rule of 15 Dec Claude Opus
5.5 writes while Fable 5.2 is constrained, and the disclosures name both writers.

Facts checked again for round 6: in both injected runs dom0 got the start request for the connected qube while the
firewall qube booted, and both `qvm-start` calls returned 0 (events.log). In the failing-once run the service failed
4.9 s after that request; the failing-always run's journal excerpt starts at its fifth failure, so the reply claims
no order between the request and the first failure.

## Rounds 6 to 8
Round 6 blocked on 10 points (all answered in round-6/RESPONSES.md). The main one: the failed starts of
7695607994 kept the connected qube running, so the reply now says that first and then introduces the new runs.
The disclosure now names Gemini 4 Neon under tests. Round 7 was clean (GPT 6.3 Astra and Gemini 4 Neon, 0
blocking; Gemini 4 Carbon timed out). Its non-blocking changes were made, so round 8 reviews the exact bytes that
would be posted and published.

## Rounds 8 and 9
Round 8 was clean (Carbon timed out again); two precision points went in. Round 9 had three valid critiques. GPT 6.3
Astra and Gemini 4 Carbon said ready. Gemini 4 Neon blocked on one README point: the daemon deletes its tables not
only after SIGTERM but also when reading its QubesDB watch returns nothing (pinned firewall.py, lines 363-405 and
696, read again: it holds). Every point is answered in round-9/RESPONSES.md.

## The thread changed at 12:30 UTC (resume of 13:13 UTC, writer Claude Opus 5.5)
andrewdavidwong (Qubes team) answered ryrona2 in 7734980171 (FACTS T7). He quotes "People rely on the firewall
functionality never leaking." and the docs: "Firewalling in Qubes is not intended to be a leak-prevention
mechanism." The comment isn't addressed to us. It is now the last comment, which trips the item's hold condition.

Options:
- K. Post the reply to ryrona2 as planned, without mentioning the new comment, and scope the proof page in the
  docs' terms.
- A. Add one sentence about the docs to the reply.
- H. Hold the reply and publish only the proof page and the counts-page update.

Trade-offs:
- K answers what ryrona2 asked us and corrects our unshown sentence without repeating the team member's point. The
  reply never uses "leak". The proof page drops "leak" from its title and from row 16, and its Not covered list
  names intentional leaks by a compromised qube, with the docs link.
- A repeats a point a Qubes team member just made, and any sentence on the docs' type-3 wording (the firewall "can
  fully protect against" unintentional leaks) could read as arguing with him.
- H leaves "no connected qube can cause that failure" standing after ryrona2 restated that comment, and our
  14 Dec promise to link the start-up result unkept.

Maintainers' preference (evidence): use the docs' terms and don't argue with a design statement (D4.5, #11367;
clear-human-communication s. 6, "Don't reply when no reply is needed"). Correct our own claims exactly and answer
what we were asked (#11414, #11320, D3.9). One reference, no recap (D5.1).

Choice: K, with round 9's wording points taken. The proof page's title becomes "Do firewall rules apply while
sys-firewall starts up or shuts down?". The thread condition of the queue item now names 7734980171 as the last
comment. Round 10 reviews the exact bytes and asks the critics to check K.

## Rounds 10 to 13
Every valid critic chose K. Round 10 was clean, and its precision points on the proof page went in after a check
in the raw files (what sniff.py records, the row-8 journal, the stress counters). Rounds 11 and 12 each blocked on
one README sentence about rows 15 and 16, which claimed more about when blocked packets arrived than anyone timed;
both now state only the phases. Round 13 was clean with both critics at "ready". The reply is byte-identical since
round 10, and the round-13 bytes are the ones to publish and post.

## The thread changed again at 13:27 UTC
emanruse answered andrewdavidwong (7736553689, FACTS T8): the docs sentence he quoted reads as if the firewall may
leak, "the firewall should not leak (given proper rules)", and they ask him whether an issue is open about the
wording. It is about the docs page and isn't addressed to us.

Options: K, post the unchanged reply, with 7736553689 as the last comment in the thread condition; H, hold until
andrewdavidwong has answered; S, add a sentence on how the tests bear on the type-3 reading.

Trade-offs: K answers ryrona2 and corrects our claim without touching the docs discussion; it adds one comment to
a busy exchange. H waits on a person with no end point ("no need for arbitrary delays", the user, 14 Dec) while
our unshown sentence stands. S takes a side in a docs discussion between the reporter, who refuses replies written
with AI (7691049352), and a team member (D4.5; clear-human-communication s. 6).

Choice: K. The texts stay as reviewed in round 13; round 14 reviews them against the new thread state.
Round 14 was clean: three valid critiques (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon), all "ready", all K.

## A2: the thread at 21:28 UTC and the 15 Dec rule for short replies (writer Claude Opus 5.5)

The lane moved to EXP-11352-ORDER-FABLE-A2 at 21:25 UTC after the pre-judge held the item: andrewdavidwong posted
7739812232 at 15:18:14Z, after this lane's last read at 15:12Z.

Thread re-read at 2026-12-15T21:27:55Z (anonymous API: issue, comments, timeline): open, not locked, same labels,
14 comments. 7739812232 answers emanruse's docs question: "Not that I'm aware of. Feel free to open one." Nothing
came after it. 7734980171 now shows updated_at 17:37:14Z, but its body is byte-identical to the pinned one (sha256
9f3a5124...), so the watcher event of about 21:10 UTC was that timestamp, not a new post. The timeline adds only our
own tracker commit that references the issue (16:50:58Z, the proof publication). The bodies of 7695607994,
7728618887, 7734980171 and 7736553689 still have their pinned sha256.

What changed for the reply:
1. The docs exchange has ended on the thread, pointed at a possible docs issue. Nobody has answered ryrona2's
   restatement (7728618887) or their ordering question, and our unshown sentence still stands.
2. marmarek's steer in our status room (15 Dec 16:58-17:13 UTC), agreed by the user at 17:14 UTC: a text is a
   concise what and why for the package maintainer, testing information is kept apart in a collapsed fold and never
   mixed into the description, and replies stay short in the same way. Rounds 1 to 14 ran before it. The round-14
   reply has 334 words of visible prose, with the test scope (which runs, Debian 13, the IPv6 state check) mixed in.

Options:
- K0. Post the round-14 reply unchanged and re-pin the thread condition to 7739812232.
- KS. Post the same answer with the same facts, shorter. Three paragraphs: the correction with the new failed-start
  runs, the two orders dom0 doesn't guarantee, and the order inside the firewall qube with one result sentence and
  the stop or restart by hand. Where the tests ran, Fedora 44 and Debian 13, the IPv6 state check, the untested
  system shutdown and the proof link go into one bold "Testing and verification" fold. Draft: reply-KS-draft.md
  (235 words above the fold, 124 in it).
- H. Post nothing. The published proof page and the counts-page update stay the only record.

Trade-offs:
- K0 has fourteen rounds behind it. But it is the kind of text the new steer asks us to avoid (marmarek's example
  of a wall of text: QubesOS/qubes-core-admin-linux#251), and the test scope sits in the visible prose.
- KS keeps every fact on the published README, so the README and its permalink stay as they are. It needs new
  rounds, and any rewording can bring in an error the earlier rounds didn't see.
- H avoids one more notification on a busy thread whose reporter refuses replies written with AI (7691049352). But
  "no connected qube can cause that failure" stays uncorrected after ryrona2 restated that comment, and our 14 Dec
  promise (7688371138) stays half kept. The docs quote is about what the firewall is for, not about whether its
  rules apply during start-up and shutdown, so it doesn't answer ryrona2's question.

Maintainers' preference (evidence): the 15 Dec steer (description skill, sources M15 and U15: "concise
description", "target audience is maintainer of the package", testing info "should not be mixed with the actual
description"); D5.1 (approved replies have a median of 13 words, first team replies 32); maintainer-review skill
s. 3 ("Diagnosis comment on an existing issue: lead with the answer in a few sentences, then the supporting trace in
<details>"); correcting our own claims exactly (#11414, #11320; D3.9). Choice K holds in every option that posts:
no side in the docs discussion (D4.5; clear-human-communication s. 6).

Choice, pending round A2-1: KS. Round A2-1 reviews this choice with the draft. Round A2-2 reviews the exact bytes
to post, with the proof link filled, as the item's condition 2 requires.

## Decision after round A2-1 (21:58 UTC)

Both valid critics, GPT 6.3 Astra and Gemini 4 Neon, chose KS and kept N and K. Gemini 4 Carbon timed out. Choice:
KS. The text changes are answered point by point in COUNCIL/EXP-11352-ORDER-FABLE-A2/round-1/RESPONSES.md. The
corrections come first, then the failed start as behaviour, with one sentence saying I injected the failure. The
reply says why a qube can start during its firewall qube's boot, credits only the stop by hand to the issue and
names the restart apart. The fold holds the run details, the crash and kill result, the restart result, the second
machine, the IPv6 state check and the untested system shutdown. The reply already carries the published README
permalink (43e92464), so round A2-2 reviews the exact bytes to post. The judge holds if any comment follows
7739812232, if a pinned comment body changed, or if the issue is closed or locked.

## Rounds A2-2 and A2-3 (22:02 to 22:29 UTC)

Round A2-2 blocked on three points, all on scope: "On a successful start" dropped the first-try condition (row 8),
and the fold's crash and kill sentence hid that the crash was induced and that the tables already existed. The
fold now covers only the injected start failure and the restart by hand; crashes and kills stay on the README. The
first paragraph opens with its main clause, gives the answer before the retraction, and no longer implies that dom0
started the connected qube after the failure. Round A2-3 was clean: three valid critiques, all "ready", all KS with
N and K. Its input is the reply.md to post (sha256 0fedc191...).
