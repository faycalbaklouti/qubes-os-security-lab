# NOTES: XEN-QI-W-32

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review, qubes-code-quality (SKILL.md only; no code written) 2026-12-21T09:13Z

- Session model: anthropic/claude-opus-5-5 (PI_MODEL claude-opus-5-5, provider anthropic). The writer gate moved this lane from Fable 5.2 to Opus 5.5 (family.note, 09:11:39Z).
- FACTS.md: unchanged copy of XEN-QI-PRIO-20261221/FACTS-32.final.md, sha256 837aae2221e3b1b01c40bbca5c942291ac51553e2c08bd6b82eba7b6da14f230 (source and copy match).
- Duplicate check: JUDGE-QUEUE has no open or claimed issue-edit of #11369. The earlier #11369 items (RETITLE-11369-20261217, XEN-11369-REVIEW-comment, EXP-U57-11369-FABLE-A2, EXP-U57-11369-FABLE-A2-reply, EXP-11369-proof-comment, RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11369) are done. The comment edit EXP-U57-comment-7690500383-edit is held and was left alone. docs/submissions.md row 51 lists #11369 as our issue, `feat:low`, last update 2026-12-17 20:13.
- Template: #11369 uses the Feature request template (FACTS.md). style_check.py accepts FEATURE_HEADINGS exactly, so the body keeps those four headings, not the six bug headings named in the generic brief step.
- Current body: read from GITHUB-SNAPSHOT/QubesOS__qubes-issues__11369.json (taken_at 2026-12-21T08:44:38Z, issue updatedAt 2026-12-17T20:13:03Z), sha256 72d1e5448ec847c8418b4c72f341a083096a523d9ca576e12902de4fc7fd35a3. I read it only because FACTS.md item 5 says to leave items 2 to 4 as they are, which a complete-body edit can't do without their text. I opened no other issue, proof, log, advisory, source or lane folder.
- The current body has no `blob/main` tracker link (FACTS.md item 4 says it does). Its re-check link is pinned at f9fef3fa. The new body points every tracker link at 583df300, as item 4 asks.
- Comments on #11369 (snapshot): 7690500383 (ours, 14 Dec, the Intel measurements; its one AMD line says no AMD machine was available), 7728989667 (ryrona2, 15 Dec), 7770789362, 7780262763 and 7783532668 (ours, 16 Dec). No comment quotes the body. The 16 Dec 19:46 comment of FACTS.md item 6 is issuecomment-7783532668.

## Writer and hand edits

- prose_writer.py (task line from PLAN.md, `--facts FACTS.md --diff CURRENT-BODY.md`, no examples) finished with `WRITER-OUT body.md model=claude-opus-5-5`. Its raw output is body.writer.md (sha256 40cef748fc3e997dd50d27a11ef4531b06a6750c0b15124a6f591bbc33147325), rebuilt by reversing the hand edits below.
- The writer kept items 2 to 4, the frame paragraph, the re-check fold, the hybrid Intel bullet, the "I don't propose" paragraph, the value section and the checklist byte for byte (checked against CURRENT-BODY.md).
- Hand edits by this lane (claude-opus-5-5) before round 1:
  1. Lead: the effect is limited to AMD systems with R4.3 defaults, as in FACTS.md "What breaks for the user" (the writer's "On R4.3, ..." read as every host), and the sentence the writer joined with "and" is split (S6).
  2. Item 1: the host line now says KSM off (FACTS.md "Evidence tier"), and the repeated "where Xen switches lazily by default" is gone.
  3. "on the Xen command line" added to the eager result, so it reads as the workaround (FACTS.md "Workaround").
  4. "I booted the host 3 times with the default and twice with the option" replaces "I ran 3 boots ...".
  5. "since commit 70a6abd2cd" replaces "since 70a6abd2cd".
  6. Disclosure: "checked the facts" added (the priority judge checked the fact sheet against the sources). Two longer variants drew the S6 warning, and the 30-word sentence used passes. It keeps "none of it by hand" for what was checked by hand.
- Style check before round 1: 0 failures, 0 warnings (low INFO prompts only). Round 1 input: body.round1-input.md, sha256 c70c805c7293233b225029dc5a9dc6f5a98b2fdd857d920a1fd3a7db1810c618.

## Council

- Round 1: `council.py --item XEN-QI-32-edit --round 1 --kind issue --repo QubesOS/qubes-issues --author anthropic/claude-opus-5-5 --context FACTS.md body.md`. I added `--context FACTS.md` to the brief's command because the cut prompt is written for "a draft and the fact sheet it was written from", and the fact sheet lets the cutter keep every claim. Cut and reader: openai/gpt-6.3-astra, 7 cuts applied, 0 not found. RESULT: clean (0 open reader points); the reader restated what goes wrong and for whom.
- Final text: cut-body.md (sha256 a8ae7ee1aa3968bfc6fcbf42c98d8c37ceba986451d268fbd80671bebc1a5f38) with three reader-quoted sentences deleted. Three other quoted sentences are kept, with reasons in round-1/RESPONSES.md. No cut removed a required fact, so nothing was restored. Final body sha256 1455b5420f5aebacf3261b2b9acb3aae855e4df2a34afacdbee2a7d8bbc89795.
- Round folder: /srv/lanes/council/XEN-QI-32-edit/round-1 on aws2 and COUNCIL/XEN-QI-32-edit/round-1 on the lab host. SUMMARY.md, cut-body.md and RESPONSES.md are identical in both (sha256 checked).

## Style check (step 4)

```
$ style-check --kind issue --repo QubesOS/qubes-issues --title "Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:low]" body.md
INFO title: 73 characters before the tag
INFO words: 706 visible words; human bug reports: median 144, p75 225 (information, never a gate)
INFO W7 unclear_anaphora: [low] line 3: "It" -> repeat the noun: `this check`, `the timer`
INFO S2 heavy_subject: [low] line 8: "With `spec-ctrl=eager-fpu=1` on the Xen command line, none of 11,15..." -> start with a short subject; move the detail after the verb or into its own sentence
INFO S2 heavy_subject: [low] line 9: "With eager switching, none of 7,954,615,477 reads in 18 runs" -> start with a short subject; move the detail after the verb or into its own sentence
INFO W7 unclear_anaphora: [low] line 14: "It" -> repeat the noun: `this check`, `the timer`
INFO S2 heavy_subject: [low] line 37: "Turn on eager FPU switching by default in the R4.3 Xen" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S2 heavy_subject: [low] line 37: "Two got faster: the pinned qube-to-qube qrexec ping-pong by 2.6 to ..." -> start with a short subject; move the detail after the verb or into its own sentence
INFO S2 heavy_subject: [low] line 44: "Users of AMD systems on R4.3 and of 12th-gen and later Intel hybrid..." -> start with a short subject; move the detail after the verb or into its own sentence
result: 0 failures, 0 warnings
```

- 0 FAIL and 0 WARN, so there is no warning to answer. Length is information only: 706 visible words, against 552 in the current body.
- I re-read the INFO prompts. Both W7 "It" (lines 3 and 14) refer to the subject of the sentence just before ("Any unprivileged program", "The re-check record"). The S2 prompts flag sentences that open with a short "With ..." phrase, a list-item imperative, or text left unchanged from the live body (lines 9 and 44), and they stay as they are.
