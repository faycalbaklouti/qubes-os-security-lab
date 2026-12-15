BLOCKING: none

NON-BLOCKING:
- Publication date versus sending date | Keep “On 11 December I sent” in the mail. The [archived RFC](https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00877.html) records dispatch on 11 December and delivery on 12 December. Correct “on xen-devel since 11 Dec” in PLAN.md to “sent to xen-devel on 11 Dec” (W4, T7).
- Opening and embargo scope | Keep the first-person statement. “On it” refers to the named bug alone. [Xen’s security policy](https://xenproject.org/about/security-policy/) distinguishes public reports from those requiring embargo negotiations. The sender need not declare what Xen has decided. ([xenproject.org](https://xenproject.org/about/security-policy/))
- Evidence and recipients | Keep both links in chronological order and the explicit security address in the Cc qualification. The [RFC headers](https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00877.html) support that distinction without implying that individual maintainers were unaware.
- Scope and format | Keep the plain-text reply without a greeting, question, technical recap, test claims, classification, folded material or patch. [Stefano’s reply](https://lists.xen.org/archives/html/xen-devel/2026-12/msg01088.html) recommends a description and reproducer for a new bug report. This is a status update to an existing report.
- Threading and duplicate prevention | Retain the original subject, verified parent Message-ID, available References and dry-run inspection. Apply every hold condition before sending. The 9 December draft suggests the notification may be redundant but does not establish what was sent.
- Disclosure and prose | Keep the final disclosure on one line, subject to confirmation that every named reviewer completed the review. No construction in the proposed body requires a rewrite under W1–W10, S1–S11 or T1–T7.

CHOICE: A only if the mailbox, advisory and follow-up checks establish that the update is still needed. Otherwise C. B repeats an existing public report without adding a question or new evidence, contrary to the brief and the concern [Jan raised about RFCs](https://lists.xen.org/archives/html/xen-devel/2026-12/msg00976.html).

VERDICT: ready
