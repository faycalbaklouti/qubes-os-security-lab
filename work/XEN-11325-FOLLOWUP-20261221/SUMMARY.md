# XEN-11325-FOLLOWUP-20261221

This lane wrote a short follow-up mail to security@xenproject.org about our 2 Dec report on the ioreq freed-page bug, which hasn't been answered. The mail carries no patch. It replies to our 10 Dec follow-up in the same thread and says the bug is still unfixed and public, with no embargo. It asks whether anyone is handling the report and whether an advisory is planned.

The mail judge held the first version for two errors in the fact sheet the orchestrator gave this lane: the original report's subject was cut off, and the public-since line was wrong. This revision fixes both in FACTS.md and in the mail, ran council round 2 (clean), and updated the queue item in place under the same id.

Queue item: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/XEN-11325-followup-mail.json`, first queued on 21 Dec at 03:01 UTC and updated in place at 08:04 UTC (sha256 8b440b72cd4ad58151f1d329c5ad136b56d008a417f8914cee453e0ef0e1418b). Nothing was sent; the orchestrator sends after the mail judge.

## What changed in revision 2

- FACTS.md: two lines replaced as the orchestrator's resume note gives them. The first line now carries the full subject, "Xen 4.19.6 / staging Ring -1 & Toolstack Vulnerabilities: ioreq P2M Host-Page UAF (live-verified), HVM Grant Type-Safety Break, vcpu_time UAF & Host Panics (with patches)". The public line now says QubesOS/qubes-issues#11325 has been public since 2 Dec 2026 and the xen-devel post since 11 Dec 2026.
- The mail's first line is `Subject: Re: ` plus that subject, byte for byte. The no-embargo sentence now reads "There's no embargo: the bug has been public on the Qubes tracker since 2 Dec and on xen-devel since 11 Dec, and our public advisory includes the proof:", with the Qubes issue link listed first.
- Council round 2 changed two more sentences (cuts 2 and 3): "A compromised QEMU in an HVM guest's stub domain can cause Xen to remap the freed legacy ioreq page into the guest's p2m." and "On 21 Dec we confirmed the bug remained in xen.git staging, ...".
- The queue item: mail_sha256, council (now round 2), models and notes changed; every other field is the same as in the round-1 item. The notes keep the 1133 characters the mail judge added at 05:03 UTC unchanged at the end; this lane didn't read them.

## Files

R is /srv/qubes-lab/runs/completion-20261212 on the lab host.

| what | where |
|---|---|
| final mail, sha256 2c437691226e8abd4c0cdb3e10a73610a5179f6204f1a04cf6cc0ef2ac8f99b3 | lab host `R/XEN-11325-FOLLOWUP-20261221/planned/mail.txt`, aws2 `mail.txt` |
| fact sheet with the two corrections, sha256 c443067d8512b1f73e4bc6a48e2969ae1a52e22609ae89fd2cae53d903df42f3 | lab host `R/XEN-11325-FOLLOWUP-20261221/FACTS.md`, aws2 `FACTS.md` |
| round-1 mail (793f3659...) and fact sheet (ab5fb7c0...) | lab host `mail.round1.txt` and `FACTS.round1.md` in the lane dir, outside `planned/`; aws2 `tmp/r1/` |
| queue item, lane copy, built by `build_item.py` | lab host `R/XEN-11325-FOLLOWUP-20261221/XEN-11325-followup-mail.json`, aws2 same name |
| round-1 queue item (2a524354...) | lab host `XEN-11325-followup-mail.round1.json` in the lane dir, aws2 `tmp/r1/item.json` |
| writer's unrevised output | lab host `R/XEN-11325-FOLLOWUP-20261221/mail.writer.txt`, aws2 `mail.writer.txt` |
| council rounds 1 and 2, each with RESPONSES.md | lab host `R/COUNCIL/XEN-11325-followup-mail/round-1` and `round-2`, aws2 `/srv/lanes/council/XEN-11325-followup-mail/` |
| lane notes (changes to the draft, the corrections, council responses, WARN answers, review lines) | `NOTES.md` on both hosts |

There is nothing to publish under proof-for-publish. The mail links the advisory that is already public at tracker commit ae2035092bfd.

## Queue item

| field | value |
|---|---|
| kind | mail |
| to | security@xenproject.org, no Cc |
| in_reply_to | the 10 Dec Message-ID `<email>` |
| references | the 2 Dec Message-ID first, then the 10 Dec one |
| planned | `R/XEN-11325-FOLLOWUP-20261221/planned/mail.txt`, with mail_sha256 2c437691... as above |
| council | `R/COUNCIL/XEN-11325-followup-mail/round-2` (round 1 is named in the notes) |
| priority | security |
| proof | the advisory permalink from the fact sheet |

The notes open with the four security grounds, then say what revision 2 fixed and why. They name the fact sheet with its sha256, quote the review's ITEM 1 line ("REVIEW ITEM 1: agree"), and record both council rounds and the WARN answers. The mail judge's own text follows at the end.

## Review gate (step 4)

The review's first line reads `VERDICT: changes` and its ITEM 1 line reads `REVIEW ITEM 1: agree`; both were read at 02:57 UTC in attempt 2. The orchestrator's first resume note says the "changes" verdict concerns items 5, 26, 47, 48, 54 and 60, not item 1. Revision 2 didn't read REVIEW.md again: build_item.py now carries the two lines as read then.

## Models per step

The counts come from the session transcripts. Attempt 1 has 18 assistant messages, all anthropic/claude-opus-5-5 (02:04 to 02:22 UTC). Attempt 2 ran on anthropic/claude-opus-5-5 for its first 11 entries, then on ai-gateway-anthropic/claude-opus-5-5 from 02:54:48 UTC, before its first tool call. Attempt 3, this revision, ran only on anthropic/claude-opus-5-5: 24 assistant messages from 07:48:41 to 08:04:38 UTC when counted, and a recount before STATUS found no other model. No refusal fallback answered in any attempt.

| step | model |
|---|---|
| status recheck the mail relies on | Claude Opus 5.5 and Gemini 4 Neon, as the fact sheet states (not read by this lane) |
| cross-family review of that recheck | not read by this lane beyond its two lines |
| duplicate check (file names only) | anthropic/claude-opus-5-5 in attempt 1, rerun on ai-gateway-anthropic/claude-opus-5-5 |
| first draft, prose_writer.py | claude-opus-5-5 (`WRITER-OUT mail.txt model=claude-opus-5-5`) |
| revision to the brief's limits and the fact sheet | anthropic/claude-opus-5-5 |
| council round 1, cut pass and reader pass | openai/gpt-6.3-astra |
| council round 1 responses, cut 3 reverted, disclosure filled in | anthropic/claude-opus-5-5 |
| review gate, first copy to the lab host, first queue item | ai-gateway-anthropic/claude-opus-5-5 |
| revision 2: the fact sheet's two corrections and the mail changes to match | anthropic/claude-opus-5-5 |
| council round 2, cut pass and reader pass | openai/gpt-6.3-astra |
| council round 2 responses, item rebuild, in-place update, this summary | anthropic/claude-opus-5-5 |
| style checks | style_check.py (no model), run in every attempt |

The disclosure line still reads: "Written with AI assistance (status recheck by Claude Opus 5.5 and Gemini 4 Neon, text by Claude Opus 5.5, reviewed by GPT 6.3 Astra)." Claude Opus 5.5 wrote every version of the text on both provider routes, and GPT 6.3 Astra did both passes in both council rounds, so the line stays correct.

## Checks

- Council round 2 was clean: 3 cuts, 0 open reader points; the reader's answer 6 quotes only the disclosure line. Cuts 2 and 3 were taken as written. Cut 1 was taken in its words but joined back into one sentence, because its split into three sentences gives the mail 10 sentences and the brief allows 5 to 8. `diff -u` shows the final text differs from the round's cut-mail.txt only in that join.
- `style-check --kind mail`, with and without `--repo xen-project/xen`: 0 FAIL, 4 WARN.
  - WARN S11 parenthetical, line 1: both parentheses are part of the original report's subject, which the orchestrator asked to keep unchanged so the reply stays in that thread.
  - WARN S6 long_sentence, line 10: this is the council's cut 2, taken as written, and at 23 words it holds who triggers the bug and what happens to the page; splitting it would push the mail past the brief's limit of 8 sentences.
  - WARN W12 possessive, line 10: the two possessives ("an HVM guest's stub domain", "the guest's p2m") come from the same cut 2, and the reader pass restated the sentence correctly.
  - WARN S6 long_sentence, line 15: the sentence about the 16 Dec report is long because 14 of its 31 words are the quoted report title, and splitting it would push the mail past the brief's limit of 8 sentences.
- The final mail has 8 sentences plus the disclosure line, which comes last. Its first line is `Subject: Re: ` plus the subject from the resume note, byte for byte, and FACTS.md carries the same subject and the public line exactly as the note gives them.
- The update was a guarded swap. The queued file still had the sha256 the rebuild started from (71ed2856...), the upload matched the lane copy (8b440b72...), the JSON parsed, and only then did `mv` replace it. The item's mail_sha256 equals the planned file's sha256 on the lab host, and no temporary file is left in `items/`.
- The item keeps its id and no new item was added, so the duplicate check from attempt 2 still holds.

## Where this lane departs from the brief, and why

- council.py requires `--repo`, so both rounds ran with `--repo xen-project/xen`, the same as prose_writer.py.
- Round 2 passed FACTS.md as `--context`, with a `--question` asking the critic to check every claim against it and keep the Subject line unchanged; round 1 ran without them. The aim was to keep cuts from dropping or bending a fact, after round 1's cut 3 had to be reverted.
- Round 2's cut 1 wasn't taken in its split. The brief's rule is to take the cut text and restore only a required fact, but the split broke the brief's limit of 8 sentences. The joined sentence keeps the cut's shorter words.
- The item's council field now names round 2, the round on the final text. The resume note named mail_sha256 and the notes for the update; leaving round 1 there would point the judge to a round on a different text. The models field got three entries for revision 2.
- The mail judge's hold note and verdict weren't opened. The orchestrator's resume note relayed both points, and the text the judge added to the item's notes was kept without being read.
- The writer's draft broke three of the brief's rules (first line `To:`, 13 sentences, no-embargo sentence fourth) and had lines beyond the fact sheet, so the lane revised it from FACTS.md before council round 1; NOTES.md lists each change.
- The skill files weren't read, because the brief limits reads to the tools' help, the field names and two review lines, and the resume note adds "Don't open any other file." The writing rules came in through prose_writer.py, council.py and style-check.
- There was no PLAN.md round, because the brief asks for one council round on the text, and the resume note for one more.
- The four security grounds are in the mail's second paragraph, because the brief puts the no-embargo sentence and the public links first. The item's notes carry the grounds in their first lines.
- The item has no `cc` key (no Cc). It leaves out `proof_author_lane`, `proof_placeholders_replaced` and `proof_published_from`, because the text has no PROOF_URL placeholder and nothing needs publishing; `proof` holds the advisory permalink.
- This lane has no mail credentials, so it didn't check the mailbox. The fact sheet's 21 Dec check is the source for "no reply", and the notes ask the judge to check again before sending.
