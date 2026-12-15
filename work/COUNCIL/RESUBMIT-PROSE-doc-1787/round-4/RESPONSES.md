# RESUBMIT-PROSE-doc-1787, round 4 (prose): answers

Author: Claude Opus 5.5, lane RESUBMIT-PROSE-doc, session 2, 15 Dec 2026. Critics: GPT 6.3 Astra (ready), Gemini 4 Neon (ready), Gemini 4 Carbon (ready, as the spare). Claude Fable 5.2 returned an empty answer after 435 s. Result: clean, 3 valid critiques, 0 blocking points. The actual models match the configured ones for all three (`SUMMARY.md`).

This was the last regular round, run again after the incomplete first attempt (`round-4.incomplete-first-attempt`, answered there). The text it judged (`round-4/inputs/body.md`, sha256 `14e6d89f9c71c003681594a6620017297e1abe15c8153870ca0d14f1a42877e2`) is the text that goes out, byte for byte. Nothing was changed after it: the process allows four rounds, and no point below blocks.

## GPT 6.3 Astra (ready)

| Point | Answer |
|---|---|
| Keep the title and tag, the opening and the security grounds ("The distinction between a service listening on all addresses and one bound to 127.0.0.1 is useful"), the rule-order example, the verification sentences, the Debian limit, the folds, the r4.3 sentence and both trailer lines | Kept. |
| Optional (T7), fold 1: "Nothing else in the log was changed." could read as covering the excerpt, which leaves out line 9; for example "The published log differs from the original only in those names." | Not changed. The critic adds that "the existing omission marker and explanation already make the distinction recoverable": the note's last sentence says `[...]` stands for line 9, and the raw-log link above it opens the whole range. |

## Gemini 4 Neon (ready)

| Point | Answer |
|---|---|
| Optional (T7, W9): "listens on 127.0.0.1 or on all addresses" also covers an IPv6-only wildcard socket (`IPV6_V6ONLY`), which the service, connecting to IPv4 127.0.0.1, doesn't reach | Not changed. The sentence gives a necessary condition ("reaches another service only if ..."), and that condition stays true: an IPv6-only socket meets it without being reached, which narrows the exposure and contradicts nothing. Sockets bound to `0.0.0.0`, and dual-stack `::` sockets as Linux opens them by default, do accept 127.0.0.1. |
| Optional (W1, S3): "The policy applies the first rule that matches." makes the policy the actor; make qrexec policy evaluation or the first matching rule the subject | Not changed. "The policy" picks up "the policy in dom0" of paragraph 2, and the sentence states the rule the page needs the reader to know in seven words. The critic asks not to start it with the lowercase program name, which was the reason for this form. |
| Optional (T7), fold 1: the same point as GPT 6.3 Astra's | Not changed, see above. |
| Compare the round-4 critics with the reviewers in the model line before posting | Done below. |

## Gemini 4 Carbon

| Point | Answer |
|---|---|
| "listens on 127.0.0.1" covers wildcard sockets in paragraph 1 and only sockets bound to 127.0.0.1 in paragraph 2 (W9, T7); "No edit required before posting because paragraph 2 immediately states both bind cases" | Not changed, as the critic says. |
| Check the round-4 critics against the model line; keep the bytes unless Claude Fable 5.2 gave a valid review | Checked: Claude Fable 5.2 gave none, so the bytes stay. The proof README's older model line is the tracker follow-up in the lane summary. |
| The decisions checked against the norms (title, opening, grounds, rule order, verification, folds, trailer) | Kept. |

## Claude Fable 5.2

Its answer was empty (`anthropic_claude-fable-5-2.md` holds one newline), so it isn't counted and isn't named as a reviewer.

## Reviewer list in the model line

The valid critics of this round are GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, all already named. The line stays: "review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5".

## Checker on the final text

`style-check --kind pr-body --repo QubesOS/qubes-doc --title "Limit qubes.ConnectTCP examples to one port [sec:low]" --all-linguistics`: 0 failures, 1 warning (S6 on the `Models used:` line, which has the prescribed one-line form). 282 visible words, 20,246 characters.
