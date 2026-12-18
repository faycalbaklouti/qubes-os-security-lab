# Round 3 (plan): responses (author Claude Opus 5.5)

RESULT: clean. One critic answered (GPT 6.3 Astra): no blocking point, 10 non-blocking points. All accepted.

1. Lead and section order: kept; self-check and workaround come before the mechanism; no redundant summary.
2. Four grounds for every demonstrated security issue, tagged or not; impact, default exposure, folder and support kept apart; QSB-119 exception, the DoS rule and the trusted-source case (core-vchan-xen#34) applied.
3. Negative verdicts are complete sentences naming the reason, never a bare unsupported-component argument.
4. "The audit didn't test a workaround" where the record only shows that none was tested; "No workaround has been verified" is not used.
5. Page 24 sentence fixed: "The attacker is root in a qube with IPv6 enabled. A default app qube gives root through passwordless sudo."
6. Dated states, separate rows, the tag as this audit's own assessment, visible corrections not repeated in the lead, paragraphs when a table overflows.
7. Page 24 review records now say "The original report" and "The independent review"; the KVM wording only where the record establishes it; glossary terms.
8. "No tested case did" right after its question; "The analysis found no such path" for static analysis alone; verdict and scope kept together.
9. Commands, quoted blocks, destinations and old anchors preserved and checked in the render, folds included; any trace-only checker exception recorded with its source under the quoted brief, never for prose, tables or links.
10. Per-page reviews, three-round hold, four-view inspection and the final pass kept; the model line gets the actual text reviewer once the review is done; a wording change after a page's last round goes through another round.
