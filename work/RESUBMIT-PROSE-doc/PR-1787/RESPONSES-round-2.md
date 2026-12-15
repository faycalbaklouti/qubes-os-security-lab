# RESUBMIT-PROSE-doc-1787, round 2 (prose): answers

Author: Claude Fable 5.2, lane RESUBMIT-PROSE-doc, 14 Dec 2026 21:45 UTC. Critics: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (the summary records the model that actually answered for each). Result of the round: clean, no blocking point, three times "ready after the non-blocking changes". Every non-blocking point is answered below. The changes are in `PR-1787/body.md`, which goes to round 3 unchanged, so that the text that is posted is a round's artifact byte for byte.

Size of the visible text: 275 words in the round-2 artifact, 258 after these changes (checker count, trailer lines included).

## GPT 6.3 Astra

| Point | Answer |
|---|---|
| The precondition sentence repeats sentence 1; replace it and the next one with one observation | Accepted in part. The two sentences are one now, and the address isn't repeated: "This matters only when the target qube runs a second such service, and I found none in a stock Fedora 44 app qube." The clause with the precondition stays, because the security grounds have to state it. |
| Split the attacker sentence: two actors | Accepted: "A compromised client qube can choose the port in its own qrexec calls. With a rule from example 1 or 2, the policy in dom0 allows every port." The second sentence is the one Claude Opus 5.5 proposed. It has no possessive and says what is wrong. |
| The order of the rules matters: the page doesn't say where to add the rule of example 3 | Accepted, with the proposed sentence: "If you put the rule from example 3 below the one from example 1, qrexec matches the first rule for port 445." |
| "Both rules now name port 444 ..." | Accepted, with the proposed sentence: "Examples 1 and 2 now specify `+444`, just as example 3 specifies `+445`." |
| Three results in one sentence, "both examples" after examples 1 and 3 | Accepted, with the proposed sentences: "With the new rules, dom0 denied access to port 8443 in examples 1 and 2. All four examples worked, including the connection to `mytcp-service-bis` on port 445." |
| Keep the title and tag, imply no default exposure, leave VNC, history, other runs and port 22 out | Kept. |
| Keep the five folds, the line links, the naming note, the marked omission and the short r4.3 statement | Kept. |
| The model line is the checker's only warning; keep it and reconcile the tracker's older attribution separately | Kept. The sentence for the warning is in the lane notes, and the tracker follow-up is in the lane summary. |

## Claude Opus 5.5

| Point | Answer |
|---|---|
| The linked proof page gives an older model line (finder's version unnamed, patch by Claude Fable 5.2 only) | Not fixable in this lane: the tracker is read-only for it, and a permalink can't change. The lane summary asks for the line in both proof READMEs to be corrected in the tracker and gives the exact line. The body's line follows the session records (`ATTRIBUTION-EVIDENCE.md`). The technical claims of the body are all on the linked page and in the linked logs. |
| Sentence 1 compares a service with a port | Accepted: "not just the one on port 444". |
| The attacker sentence | Accepted, see GPT's second point. "can choose" stays (not "chooses"): it states what the attacker controls. |
| The precondition sentence | Accepted, see GPT's first point. |
| The release before the result | Accepted. The result comes first and the release last: "The one I started on port 8443 answered the client qube when I tested this on Qubes OS 4.3.2." The sentence says that the test started this service. After "I found none in a stock Fedora 44 app qube", the proposed "A second service on port 8443 answered" would have left open where that service came from. |
| "names 445" | The sentence is replaced by GPT's, which has `+445`. |
| "Fedora 44 app qube(s)" twice | Accepted. It is named once, in paragraph 2. |
| "Logs:" points to the README | Accepted: "Proof:". |
| Rebuild the review step after this round | Done. Round 1: GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Carbon. Round 2: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5. With the code lane's council (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5) the line names these four, each once. It is checked again after the last round. |
| Fold 1 shows two port 445 listeners without their qubes | Accepted. Fold 1 has: "The two port 445 listeners are in mytcp-service and mytcp-service-bis." Checked against the published test script (`scripts/connecttcp.sh`, lines 50 and 51). |
| The commit message says that a port listens | Out of scope here. The commit is the code lane's and passed its own council and shape round. The remark is in the lane summary for the code lane. The tree wouldn't change. |

## Gemini 4 Neon

| Point | Answer |
|---|---|
| "Both rules now name port 444 ..." (distant antecedent) | Accepted, see GPT's fourth point. |
| Paragraph 4, sentence 2 (three clauses, "both examples", counts) | Accepted, see GPT's fifth point. "denied access" carries no count, and "the connection" on port 445 is singular, as in the log. |
| The precondition repeats the address and makes the client qube the agent | Accepted, see GPT's first point. The target qube is the subject, and the address is not repeated. |
| The `of`-phrase stack in paragraph 3 | Accepted. "the rule from example 3", "the one from example 1", "the first rule". "example" still appears five times, because the paragraph is about three numbered examples. |
| The evidence-verb wrapper in paragraph 2, a pronoun for the qube, "call" twice | Accepted, except for the pronoun. The sentence leads with the outcome and "I verified ... that" is gone. "the client qube" stays in it: the nearest noun before it is the stock app qube, so "it" would point to the wrong qube. "allows the call" is now "allows every port". |
| The link label | Accepted: "Proof:". |

## Checker on the changed text

`style-check --kind pr-body --repo QubesOS/qubes-doc --title "Limit qubes.ConnectTCP examples to one port [sec:low]" --all-linguistics`: 0 failures. Two warnings: the length of the `Models used:` line (it has the prescribed one-line form), and a low-level prompt on "This matters only when ..." ("This" is the previous main clause, which is the use the D0 check W7 asks for).
