# RESUBMIT-PROSE-doc-1787, round 3 (prose): answers

Author: Claude Fable 5.2, lane RESUBMIT-PROSE-doc, 14 Dec 2026 22:05 UTC. Critics: GPT 6.3 Astra (ready), Gemini 4 Neon (ready), Claude Opus 5.5 (ready after the non-blocking changes). Result of the round: clean, no blocking point.

The round was meant as the last one. All three critics still marked the same two sentences of paragraph 2, the paragraph with the security grounds, so I changed them and run round 4, the last regular round, on the changed text. Changes since the round-3 artifact: two sentences of paragraph 2 and two of paragraph 3 are rewritten, and the note of fold 1 has the two qube names in code font. Everything else is byte for byte the round-3 text, which is kept as `round-3/inputs/body.md`.

## The two sentences all three marked

Round-3 text: "This matters only when the target qube runs a second such service, and I found none in a stock Fedora 44 app qube. The one I started on port 8443 answered the client qube when I tested this on Qubes OS 4.3.2."

New text: "Access to another service requires a second listener on 127.0.0.1, and I found no listener on that address in a stock Fedora 44 app qube. I started a second service on port 8443, and it answered the client qube when I tested the examples on Qubes OS 4.3.2."

| Critic | Point | Answer |
|---|---|---|
| Claude Opus 5.5 | "such" points back across a paragraph break; repeat the address here | Accepted. The address is named. |
| GPT 6.3 Astra | "This matters only when ..." could be read as limiting the routing effect of example 3 too | Accepted, with the proposed first clause: "Access to another service requires a second listener on 127.0.0.1". |
| Gemini 4 Neon | "none" next to "a second such service" hides that the stock qube had no listener on 127.0.0.1 at all | Accepted: "I found no listener on that address in a stock Fedora 44 app qube." |
| Claude Opus 5.5, Gemini 4 Neon | "The one I started ..." right after "none", and "when I tested this" with no antecedent | Accepted. The service is introduced with an indefinite noun phrase, and "this" is now "the examples". Opus's proposed subject ("A second service that I started on port 8443") is nine words long and the checker marks it as heavy, so the sentence starts with "I started a second service on port 8443, and it answered ...". |

## Claude Opus 5.5, other points

| Point | Answer |
|---|---|
| "qrexec matches the first rule for port 445": which rule is "the first rule"? | Accepted. Now: "qrexec uses the first rule that matches. If you put the rule from example 3 below the one from example 1, a call for port 445 goes to `mytcp-service` instead of `mytcp-service-bis`." The proposed rewrite had a possessive ("example 1's rule"), which this version avoids. |
| Paragraph 3 never says what `*` does (optional) | Not added. A critic of round 1 blocked on explaining the wildcard to Qubes maintainers, and paragraph 2 says what the rule allows. |
| Drop or shorten the documentation-build fold (optional) | Kept. The traces of every run stay in the body, one fold per run, and GPT 6.3 Astra asked in this round to keep all five. |
| A reason for the omitted line in fold 1 (optional) | Left as it is: "`[...]` stands for line 9 of the log." The raw-log link above it shows the line. |
| Rebuild the review step from this round's summary, and queue the tracker follow-up for the proof page's model line | Done. Round 3: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, the same names as before, so the line doesn't change. The follow-up is in the lane summary. |
| Title | No change. |

## GPT 6.3 Astra, other points

Keep the title, the attacker as subject, the exact address, the service that the test started, the conditional about the rule order, both destination names, the proof link, the five folds and both trailer lines: all kept. The policy history, the unchanged examples, VNC, other runs and port 22 stay out of the visible text.

## Gemini 4 Neon, other points

| Point | Answer |
|---|---|
| The qube names in the note of fold 1 are not in code font | Accepted: "The two port 445 listeners are in `mytcp-service` and `mytcp-service-bis`." |
| Keep the model line in step with the last round's reviewers | Done, see above. It is checked once more after round 4. |

## Checker on the changed text

`style-check --kind pr-body --repo QubesOS/qubes-doc --title "Limit qubes.ConnectTCP examples to one port [sec:low]" --all-linguistics`: 0 failures, 1 warning (the length of the `Models used:` line, which has the prescribed one-line form). 268 visible words by the checker's count.
