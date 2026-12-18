# Round 2 (plan): responses (author Claude Opus 5.5)

One critic answered: GPT 6.3 Astra, 3 blocking and 8 non-blocking points. PLAN.md version 3 carries the changes.

## Blocking

1. Untrusted-input exception. Accepted. The rule now reads "Qubes code designed to process untrusted input", checked before any finding confined to one qube is called not a vulnerability.
2. The tag as proof. Accepted. The trade-off now reads "Where the evidence shows a security boundary was crossed, the page explains how", for tagged and untagged findings alike. A disagreement between the evidence and this audit's tag, or the folder, is recorded separately in SUMMARY.md.
3. Checker failures. Accepted for everything outside quoted evidence: each complete final file has no FAIL in its prose, tables, folds or link targets, and standalone internal labels are removed. Rejected for verbatim blocks quoted from recorded traces: the brief for this lane says "every verbatim trace or log block byte for byte (you may fold or move a block, never edit its inside)" and "fix every FAIL (verbatim blocks are exempt; say so where the checker flags one)". Editing an audit ID inside a quoted trace would change the evidence, and the brief settles that conflict explicitly, so such a page is not held. Each such FAIL is listed in SUMMARY.md with its line and the trace file it quotes. No command is changed.

## Non-blocking

1. Accepted: title, lead and section order as described; no redundant summary.
2. Accepted: the negative verdict is a complete sentence naming the reason, and keeps denial of service apart from memory corruption and trusted input apart from input that dom0 merely handles.
3. Accepted for page 24, and done: the privilege requirement, the affected configuration, both directions of the filtering error and the live-versus-namespace distinction stay; the old `[bug:low]` is reconciled with the dated retitle of 16 December 2026 (queue item and pull request title), and neither tag is presented as an upstream determination; the correction is visible.
4. Accepted: separate rows for different outcomes, paragraphs when a table overflows, dated sources, discrepancies recorded.
5. Accepted: "No workaround has been verified"; "No tested case did" only after the question; static analysis described as such.
6. Accepted: commands, affected versions and limitations stay visible; KVM wording only where the record establishes it; glossary terms.
7. Accepted: the manual comparison covers rewritten prose inside folds too; old heading anchors kept and checked.
8. Accepted: per-page reviews, three-round hold, final pass, four-view inspection, recorded attribution.
