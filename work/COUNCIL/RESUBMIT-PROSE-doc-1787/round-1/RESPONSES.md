# RESUBMIT-PROSE-doc-1787, round 1 (plan): answers

Author: Claude Fable 5.2, lane RESUBMIT-PROSE-doc, 14 Dec 2026 21:25 UTC. Critics with a valid critique: GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Carbon. Gemini 4 Neon returned nothing, and the tool ran Gemini 4 Carbon in its place. Result of the round: blocking, 8 blocking points. Every point is answered below. The text written after this round is `PR-1787/body.md` in the lane dir, which goes to round 2.

## The choice

All three chose B. GPT 6.3 Astra and Claude Opus 5.5 would keep the two journal lines. Gemini 4 Carbon blocked on them and on the wildcard point being made three times. The maintainers' own texts decide (security-relevant PRs: median 27 visible words, p90 133, `PRS.md` section 6), and for this change the lines add little: a maintainer knows that `*` matches every argument and that the first rule wins, and the full journal is in the folds. So the plan's own fallback is taken: B without the journal lines, one statement per fact.

## GPT 6.3 Astra

| Point | Answer |
|---|---|
| B1: "open every port" is wrong on a firewall page: the rules grant access through qrexec | Accepted. Sentence 1 now says what the client qube can reach: "Two examples on the firewall page let the client qube reach every TCP service that listens on 127.0.0.1 in the target qube, not just port 444." The subject is "Two examples on the firewall page" because the checker marks the longer "The first two port binding examples on the firewall page" as a heavy subject. Paragraph 3 names them as examples 1 and 2. |
| B2: "This needs a rule ... which the stock Fedora 44 app qube in the test didn't run" | Accepted. The rule is in the attacker sentence ("with a rule from example 1 or 2"). The listener is its own sentence, and the observation another: "I found no such listener in a stock Fedora 44 app qube." |
| B3: the journal pair shows only example 1, and the text never says that dom0 denied the request in both cases | Accepted. The journal lines are dropped (see the choice). Paragraph 4 says: "With the changed rules, dom0 denied the request for port 8443 in both examples". The service's answer stays in the grounds, apart from dom0's decision. |
| B4: proof links built from FACTS are malformed, and the blob id alone doesn't show that the commit applies on r4.3 | Accepted. All links are built from the proof folder, with `README.md` and `logs/` side by side. I opened each one on github.com (HTTP 200 for the README, both logs and the patch at tracker commit `71b4844d`), and the three line ranges equal the folds byte for byte. For r4.3 I ran the check myself on 14 Dec 21:06 UTC, and the body has it as a fifth fold: both branch heads, the same blob for the file on both, `git apply --check` on r4.3, and the blob after applying, which is the one the patch names. The sentence is now "`r4.3` has the same file, and the commit applies there unchanged." without the hash. |
| B5: the attribution record wasn't among the inputs, FACTS leaves the finder open, and identical edits don't prove authorship | Accepted. `ATTRIBUTION-EVIDENCE.md` in the lane dir is context from round 2 on. It has the attribution entries and the session records I checked them against: session st_01a27016 (lane EXP-U28) has 295 assistant messages, all Claude Opus 5.5 on two routes. For the patch step the link is not the identical text but the code lane's own record: "Decision: rewrite (shrink). The two policy lines stay". The first patch, where those two lines come from, was written in EXP-U28. FACTS.md and the proof README belong to the code lane and the published tracker. I can't edit them, so the discrepancy is in the lane summary for the judge and the tracker. |
| N1: the attacker sentence without the interruption | Accepted: "A compromised client qube can choose the port in its own qrexec calls, and with a rule from example 1 or 2 the policy in dom0 allows the call." |
| N2: drop "The user meant ..." | Accepted. dom0 is named in the attacker sentence. |
| N3: "Shown on ..." as a finite first-person sentence, the release once | Accepted: "I verified on Qubes OS 4.3.2 that a second service on port 8443 answered the client qube." The release appears only there. |
| N4: explain the first match once | Accepted. Paragraph 3: the rules use `*`, the rule of example 1 matches port 445 before qrexec reaches the rule that example 3 adds, and the calls go to `mytcp-service` instead of `mytcp-service-bis`. |
| N5: naming convention and number of qubes into the fold, the template visible, the limitation in first person | Accepted. Fold 1 says "The test qubes carry the names from the page." Paragraph 4: "I tested with Fedora 44 app qubes." and "I didn't test Debian templates." |
| N6: "The patch applies unchanged to `r4.3`", the comparison behind a link | Accepted with other words. The checker marks "The patch applies ..." as the text talking about itself (T6), so the subject is `r4.3`. The comparison is in the fifth fold. |
| N7: four separate folds with commands and output, `[...]` for the omitted line, the page's qube names | Accepted. The ranges leave out only blank lines and the end of the log (lines 279 to 290: the package versions again and the cleanup), which hold no test command or result. |
| N8: title, scope, no issue line, edit in place, D6 on the assembled body | Accepted. Checker on the assembled body with the title: 0 failures, one warning (the length of the model line, which has the prescribed form). |

## Claude Opus 5.5

| Point | Answer |
|---|---|
| B1: fold and proof links from FACTS would be dead | Accepted. See GPT B4. The anchors are `#L2-L114`, `#L116-L229` and `#L231-L278`. |
| N1: say what the page now says (D2.10, the repository guide) | Accepted in one short sentence at the end of paragraph 3: "Both rules now name port 444, as the rule of example 3 names 445." GPT and Carbon wanted no sentence that restates the diff. The repository guide asks to say what the page now says, and this sentence also gives the reason for the form. |
| N2: heavy subject, and a port doesn't listen | Accepted. See GPT N1. Sentence 1 has "every TCP service that listens on 127.0.0.1". |
| N3: "The user meant ..." | Dropped, as GPT asked. |
| N4: split the precondition sentence | Accepted. |
| N5: the release and the 8443 result twice | Accepted. The release is named once. The service's answer is in the grounds and dom0's decision in paragraph 4, and they are different observations. |
| N6: "Both rules" with a distant antecedent | Accepted: "The rules of examples 1 and 2 use `*` as the argument." |
| N7: the example 3 sentence | Accepted, without the two possessives of the proposed rewrite: "So the rule of example 1 also matches port 445, before qrexec reaches the rule that example 3 adds. Calls for port 445 then go to `mytcp-service`, the target qube of example 1, instead of `mytcp-service-bis`." |
| N8: "port 445 reached", "named here as on the page" | Accepted: "calls for port 445 went to `mytcp-service-bis`". The naming note is in fold 1. |
| N9: no hash in the r4.3 line | Accepted. |
| N10: a bare `[...]` in fold 1 with no note that names the line | Partly. The fold says "`[...]` stands for line 9 of the log." It names no content, so nothing the checker rejects is in the fold. A reader of a trace that is otherwise complete should see where the cut is, and Carbon asked for exactly that note. |
| N11: link the roles to the page's names | Accepted where a page name appears: "`mytcp-service`, the target qube of example 1". `untrusted` no longer appears in the visible text. |
| N12: keep "patch by Claude Opus 5.5 and Claude Fable 5.2", correct the FACTS note in the summary | Accepted. See GPT B5. |

## Gemini 4 Carbon

| Point | Answer |
|---|---|
| B1: malformed log paths, the KSM line in `traces.md`, no raw-log links in the folds | Accepted. The folds are cut from the published log, each starts with its permalink, and line 9 is replaced by `[...]` with a note that names the line by its number. |
| B2: the wildcard point three times, the release twice, the journal excerpt framed for one rule | Accepted. The journal lines, their lead-in and "named here as on the page" are gone. The effect is stated once (sentence 1), the attacker sentence doesn't repeat it, and paragraph 3 no longer explains what `*` matches. The release is named once. Paragraph 4 has the one clause the point asks for. |
| N1: paragraph 2 (short subject, boundary in the first sentence, no "The user meant", own sentence for the listener, a finite clause for what was shown, the checker's four patterns) | Accepted. The checker finds all four grounds in paragraphs 1 and 2 ("compromised", "can choose", "dom0", "verified"). |
| N2: services listen, calls go to a qube | Accepted. |
| N3: the untested item in first person | Accepted: "I didn't test Debian templates." |
| N4: fold summaries with actors, no possessive, fold 3 | Accepted: "untrusted reaches port 8443 ...", "dom0 refuses port 8443 ...", "untrusted reaches port 8443 again, and its call for port 445 goes to mytcp-service again". |
| N5: r4.3 with the blob id, the title, the model line | The title stays as planned. The r4.3 line loses the blob id, because GPT and Opus asked for that and the fold now shows the comparison. The model line names the four reviewers once each, Gemini 4 Carbon included. Its length is the one checker warning, and the lane note has the sentence for it. |

## What changed in the plan

`PR-1787/PLAN.md` has a section "Choice (after round 1)" with these decisions.
