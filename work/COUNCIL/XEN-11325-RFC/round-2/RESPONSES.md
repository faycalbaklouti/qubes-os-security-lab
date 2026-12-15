# Responses to round 2 (mail): GPT 6.3 Astra, Gemini 4 Neon

Not counted as reviews: anthropic/claude-fable-5-2 returned only its opening line (no sections, state
"failed or refused"), and the spare ai-gateway/gemini/gemini-4-carbon returned an empty answer. So the
disclosure line no longer names Fable 5.2 as a reviewer. Its completed round-1 work stays credited as
fact checking, because in round 1 it re-checked the mail's facts (#11325 created 2026-12-02T13:53:37Z,
msg00877 without security@ in Cc, no reply in the thread index).

## openai/gpt-6.3-astra
- B1 hold gate too narrow: accepted. send-command.txt step 3 and PLAN.md step 3 now hold whenever either
  earlier report already told the team the bug is public. The no-embargo wording is no longer required.
- B2 References could join unrelated threads: accepted. Step 4 builds them only from the 10 Dec mail's own
  References or In-Reply-To, plus its Message-ID, and never adds FIRST from dates or subjects.
- "posted a fix ... as an RFC patch": accepted, now "sent an RFC patch to xen-devel".
- "without this address in Cc": accepted in Gemini's form, "without security@xenproject.org in Cc"; kept in
  the same sentence because it is the reason for the mail.
- "the day of my first report to you": removed (see Gemini B1).
- Keep both links, omit the rest: kept as is.
- Subject, recipients, plain text, one-line disclosure, check the dry run: kept; step 5 checks the .eml.

## ai-gateway/gemini/gemini-4-neon
- B1 unverified tie to the 2 Dec report: accepted with the preferred fix. The appositive is gone; sentence
  1 now says only when the public issue was opened. The fallback subject no longer names report dates.
- B2 "on it" could reach the whole multi-bug report: accepted. Sentence 2 now ends "on this bug", right
  after a sentence whose subject is the ioreq P2M bug.
- B3 hold gate and human replies: accepted. Step 3 holds on public status alone. Step 2 holds on any reply
  written by a person on the team (no mail if it says public or closes the report, a new plan otherwise)
  and continues only with no reply or an automated receipt.
- Name the security address in sentence 3: accepted.
- References synthesis and hsend.py arity: accepted. Step 4 lists the IDs as separate arguments and passes
  only LAST's Message-ID when LAST has neither References nor In-Reply-To.
- One-line disclosure vs 72 columns: kept on one line as advised. Multi-line mail disclosure support in
  style_check.py is out of scope here; listed as a follow-up in SUMMARY.md.
