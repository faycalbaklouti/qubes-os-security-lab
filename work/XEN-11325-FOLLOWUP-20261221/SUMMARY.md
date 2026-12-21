# XEN-11325-FOLLOWUP-20261221

This lane wrote a short follow-up mail to security@xenproject.org about our 2 Dec report on the ioreq freed-page bug, which hasn't been answered. The mail carries no patch. It replies to our 10 Dec follow-up in the same thread and says the bug is still unfixed and public, with no embargo. It asks whether anyone is handling the report and whether an advisory is planned.

Queue item: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/XEN-11325-followup-mail.json`, queued on 21 Dec at 03:01 UTC for the Claude-only mail judge. Nothing was sent; the orchestrator sends after the mail judge.

## Files

R is /srv/qubes-lab/runs/completion-20261212 on the lab host.

| what | where |
|---|---|
| final mail, sha256 793f36597abba9eacb05656416a768624becab68aed546df245618f89a5f40e6 | lab host `R/XEN-11325-FOLLOWUP-20261221/planned/mail.txt`, aws2 `mail.txt` |
| fact sheet (the brief's sheet verbatim, model names filled in), sha256 ab5fb7c0a1ae1f1407e57813338fa03e452402de1985f146d695e624ef46f0e0 | lab host `R/XEN-11325-FOLLOWUP-20261221/FACTS.md`, aws2 `FACTS.md` |
| queue item, lane copy, built by `build_item.py` | lab host `R/XEN-11325-FOLLOWUP-20261221/XEN-11325-followup-mail.json`, aws2 same name |
| writer's unrevised output | lab host `R/XEN-11325-FOLLOWUP-20261221/mail.writer.txt`, aws2 `mail.writer.txt` |
| council round 1 with RESPONSES.md | lab host `R/COUNCIL/XEN-11325-followup-mail/round-1`, aws2 `/srv/lanes/council/XEN-11325-followup-mail/round-1` |
| lane notes (changes to the draft, WARN answer, review lines, resume) | `NOTES.md` on both hosts |

There is nothing to publish under proof-for-publish. The mail links the advisory that is already public at tracker commit ae2035092bfd.

## Queue item

| field | value |
|---|---|
| kind | mail |
| to | security@xenproject.org, no Cc |
| in_reply_to | the 10 Dec Message-ID `<email>` |
| references | the 2 Dec Message-ID first, then the 10 Dec one |
| planned | `R/XEN-11325-FOLLOWUP-20261221/planned/mail.txt`, with mail_sha256 as above |
| council | `R/COUNCIL/XEN-11325-followup-mail/round-1` |
| priority | security |
| proof | the advisory permalink from the fact sheet |

The notes open with the four security grounds, name the fact sheet with its sha256, and quote the review's ITEM 1 line, "REVIEW ITEM 1: agree".

## Review gate (step 4)

The review's first line reads `VERDICT: changes` and its ITEM 1 line reads `REVIEW ITEM 1: agree`; both were read at 02:57 UTC. The orchestrator's resume note says the "changes" verdict concerns items 5, 26, 47, 48, 54 and 60, not item 1. Attempt 1's watch_review.sh waited for a STATUS line at the top of REVIEW.md, which the review lane never writes there. It wasn't restarted.

## Models per step

The counts come from the two session transcripts. Attempt 1 has 18 assistant messages, all anthropic/claude-opus-5-5, from 02:04 to 02:22 UTC. The earlier version of this summary said 63; the transcript shows 18. The resume has 11 entries on anthropic/claude-opus-5-5 (02:53:10 to 02:54:45 UTC) before that route failed, then runs on ai-gateway-anthropic/claude-opus-5-5 from 02:54:48 UTC. Its first tool call ran at 02:55:45 UTC. No refusal fallback to another model answered in either session, and the route switch kept the same model.

| step | model |
|---|---|
| status recheck the mail relies on | Claude Opus 5.5 and Gemini 4 Neon, as the fact sheet states (not read by this lane) |
| cross-family review of that recheck | not read by this lane beyond its two lines |
| duplicate check (file names only) | anthropic/claude-opus-5-5 in attempt 1, rerun on ai-gateway-anthropic/claude-opus-5-5 |
| first draft, prose_writer.py | claude-opus-5-5 (`WRITER-OUT mail.txt model=claude-opus-5-5`) |
| revision to the brief's limits and the fact sheet | anthropic/claude-opus-5-5 |
| council round 1, cut pass and reader pass | openai/gpt-6.3-astra |
| council responses, cut 3 reverted, disclosure filled in | anthropic/claude-opus-5-5 |
| style check | style_check.py (no model), run in both attempts |
| review gate, copy to the lab host, queue item, this summary | ai-gateway-anthropic/claude-opus-5-5 |

The disclosure line reads: "Written with AI assistance (status recheck by Claude Opus 5.5 and Gemini 4 Neon, text by Claude Opus 5.5, reviewed by GPT 6.3 Astra)." Both provider routes serve Claude Opus 5.5, so the line stays correct.

## Checks

- Council round 1 was clean: 8 cuts, 0 open reader points. Seven cuts were kept. Cut 3 was reverted because "can put the legacy ioreq page back in" made QEMU the one that maps the page, while the fact sheet says QEMU triggers it. The final mail differs from the council's cut text only in that cut and in the filled-in critic name.
- `style-check --kind mail`, with and without `--repo xen-project/xen`: 0 FAIL, 1 WARN. WARN S6 long_sentence: the sentence about the 16 Dec report is long because 14 of its 31 words are the quoted report title, and splitting it would push the mail past the brief's limit of 8 sentences.
- The duplicate check was rerun at 02:57 UTC. The only JUDGE-QUEUE file that names the 10 Dec Message-ID is held/XEN-11325-RFC.md, from the held xen-devel RFC item. No item named after this follow-up existed before this one.
- The queued file is a byte copy of the lane copy and parses as JSON. Its mail_sha256 matches the planned file on the lab host.

## Where this lane departs from the brief, and why

- council.py requires `--repo`, so the round ran with `--repo xen-project/xen`, the same as prose_writer.py.
- The writer's draft broke three of the brief's rules: its first line was `To:`, it had 13 sentences, and the no-embargo sentence came fourth. It also had lines beyond the fact sheet. So the lane revised it from FACTS.md before the council round; NOTES.md lists each change.
- The skill files weren't read, because the brief limits reads to the tools' help, the field names and two review lines. The writing rules came in through prose_writer.py, council.py and style-check.
- There was no PLAN.md round, because the brief asks for one council round on the text.
- The four security grounds are in the mail's second paragraph, because the brief puts the no-embargo sentence and the public links first. The item's notes carry the grounds in their first lines.
- The item has no `cc` key (no Cc). It leaves out `proof_author_lane`, `proof_placeholders_replaced` and `proof_published_from`, because the text has no PROOF_URL placeholder and nothing needs publishing; `proof` holds the advisory permalink.
- This lane has no mail credentials, so it didn't check the mailbox. The fact sheet's 21 Dec check is the source for "no reply", and the notes ask the judge to check again before sending.
