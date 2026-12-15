# Responses, round 1 (plan), QubesOS/qubes-core-admin#997

Author: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon,
anthropic/claude-opus-5-5. All three chose option B. The revised plan is PR-997/PLAN.md in the lane dir.

Scope note used below: this lane writes the patch and its commit message. The PR description, title and any reply
are written by the prose step from FACTS.md after the shape round (task brief; rule PR6 of the #999 study) and get
their own council round. Points about those texts are passed on in FACTS.md and not treated as blockers of the
patch.

## openai/gpt-6.3-astra

| Point | Answer |
|---|---|
| B1: the second deny is not redundant; an explicit deny differs when a later rule matches dom0 | Accepted. The plan no longer calls it redundant. Trade-offs now say what differs (only a later rule that names dom0) and state B's limit: the rule covers calls between qubes and leaves the policy for dom0 as it is. |
| B2: "It keeps the tested behaviour" is unverified for B | Accepted. Sentence removed. New section "Verification of the B tree": three-arm policy evaluation and a fresh packaged run; nothing from the old run is carried over. |
| B3: the example uses `@default`, the tested rule named the target | Accepted. The packaged run exercises the example's `@default ... allow target=` form with `qvm-connect-udp 1053::53` (#703's man page: an empty QUBE lets the policy choose the target). |
| B4: commit and description inaccurate under B, co-author trailer | Accepted for the commit (new section "Commit": one commit, body explains rule order, bare issue line, no trailer; the judge signs). The description is the prose step's; FACTS.md says it must not claim a dom0 deny. |
| NB1: lead delays the point | Accepted. Problem section reordered: #703 first, reviewers in their own sentence. |
| NB2: "holds the default rule of every qubes.* service that needs one" overclaims | Accepted. Now: "`90-default.policy` already sets the default for `qubes.ConnectTCP`", with the permalink. |
| NB3: "no rule refused", "harmless on its own" | Accepted. Both sentences are gone; the verification list names what qrexec refuses in each case. |
| NB4: the VMExecGUI warning is the stronger precedent | Accepted. The plan cites 9cc6050e (marmarek wrote that form) before the Notifications commit. |
| NB5: `For:` belongs to section 6, `Related to` for the issue | Accepted. Section 6 cited; `Requires:` not used because nothing must merge first. |

## ai-gateway/gemini/gemini-4-neon

| Point | Answer |
|---|---|
| B1: no commit-message, trailer and history plan | Accepted. Section "Commit" added: single replaced commit on 54618967, author identity, no trailer, bare `QubesOS/qubes-issues#11335` line, unsigned in the lane and signed by the judge on the same tree. |
| B2: no re-verification plan for the revised tree | Accepted. Section "Verification of the B tree" added, including a dom0-target check in the policy evaluation and the `@default` example in the packaged run. The policy evaluation checks a late allow that names dom0 in all three arms, so the limit is shown, not assumed. |
| B3: no PR-description rewrite plan | Out of scope for this lane (see the scope note). Passed on: FACTS.md carries the list (no dom0 claim, plain paragraphs, one example, 4.3 clause, companion link, folds from the new run). Not a blocker of the patch. |
| B4: `For:` credited to section 4; 4b5ce64f without URL | Accepted. Section 6 cited; both commits linked. |
| NB: placement, spacing, packaging boundary | Accepted. Option B now shows the exact lines, their place and that `Makefile` and the spec stay untouched. |
| NB: sibling audit and freshness check | Accepted. "Owner of the state" lists the siblings without a dom0 line; the judge checks #703 before pushing (exit condition under option C). |
| NB: `@default` against an explicit target in the example | Accepted. The example keeps the `@default` form of the line above it and is tested end to end. |
| NB: plan prose | Accepted for the sentences that remain; the rewritten plan splits them. |

## anthropic/claude-opus-5-5

| Point | Answer |
|---|---|
| B1: no rerun of the tree that ships | Accepted. See "Verification of the B tree"; the tree hash is recorded for the shape round and the judge. |
| B2: no commit message; the current one is wrong for B | Accepted. The commit is rewritten by this lane (section "Commit"). The suggested body is not copied; the lane writes its own from the same two facts. |
| B3: no text section | Out of scope for this lane (scope note); the order proposed by the critic is passed to the prose step in FACTS.md. |
| NB: dom0 does ship qubes.ConnectTCP | Accepted and checked (`Makefile:173`, spec line 587). The plan now says so, and no text may say that dom0 lacks qubes.ConnectTCP. |
| NB: link 9cc6050e and 4b5ce64f | Accepted. |
| NB: `For:` section | Accepted. |
| NB: write down B's exact lines | Accepted. |
| NB: the one-line variant is missing | Accepted. Added as option D and rejected: the TCP warning names only TCP ports. |
| NB: option C has no exit | Accepted. Exit condition written under C. |
| NB: process facts | Accepted. Header says no maintainer commented; base and rebase stated. |
| NB: no 4.3 clause | Accepted, in "For the prose step". |
| NB: noise in the rerun's folds | Accepted. The new script creates the client with an empty netvm and has no WireGuard step. |
| NB: sentences of the current body, plan prose | Passed to the prose step; plan sentences fixed. |
