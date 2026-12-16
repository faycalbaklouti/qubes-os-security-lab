# FINDINGS-EXP-U38-A2: plan for the tracker pages

Problem: the audit EXP-U38 (third-party code in dom0's Fedora 41 base that sees qube data, and the published fixes it lacks) has to be published in our tracker, with every finding, correction and clean check. It has one security finding (the Template Manager and the backup and restore tools show qube text as Qt rich text, so dom0 decodes qube images with Qt SVG 6.8.3 and Qt PDF 6.8.3; sent as QubesOS/qubes-manager#488, closed unmerged on 15 Dec), one duplicate non-security finding (Pango 1.56.3 crash behind known markup bugs), one context finding (the EOL base, unreachable gaps) and one refuted claim (OpenSSL on the firmware path).

Options considered:

1. An advisory in the QSB folder. Rejected: only a crash and the reachability of decoders with published bugs were shown, not code execution, so it is below the tracker's QSB bar. Folder 02 holds issues inside a Qubes boundary below that bar.
2. Update advisory 36 only. Rejected: 36 is a dense multi-topic page whose rich-text item claims spoofing only. Chosen instead: a new advisory 83-MEDIUM in folder 02 (next free number, checked against the live tracker and all pending docs.patch files) and one pointer line in item 1 of advisory 36 (no rename or restructuring).
3. One proof folder for everything. Rejected in part: the fix's published folder (proofs/QubesOS__qubes-manager__escape-rich-text-qube-strings) is reused unchanged. New: proofs/QubesOS__dom0__fedora41-third-party-fix-gaps (inventory, classification, CVE table, first runs, verification runs) and proofs/QubesOS__dom0__pango-markup-stack-overflow (the Pango crash).

What the reader needs first: the notes page opens with the one security issue and where it went, then the findings table, then why only one is a security issue, the corrections, the clean checks. The advisory opens with the four grounds, then impact, check, workaround, verify, fix state, code, untested scope. Each proof README opens with what was shown, then results, decisive lines, setup with versions and KSM, corrections, untested scope, how to repeat, files.

Evidence rule: where the verifier corrected the finder, the pages follow the verifier and say so; the finder's tables carry the corrected rows (OpenSSL CVE-2026-22796 and -45447 now not applicable, Pango commit labels swapped back). Every number is checked against the logs or tables, not the lane summaries. Logs are published verbatim apart from lab host names, lab qube names, lane names and boot IDs; the finder's tables and script comments get plain wording for their internal lane references; the finder's short list with stale proposals (reachable-and-unfixed.md) is replaced by the README's table.

Maintainer preference (our own tracker): follow advisory 78 and the exp-u66 notes page (headings, tables, model line, disclosure); index pages are left to the documentation lanes; no file is renamed.

Writer: Claude Fable 5.1 declined this turn; Claude Opus 5.5 wrote the pages (allowed where Fable declines).

Council: one prose round on the prose pages (docs-prose.patch, the README, advisory and notes diffs of docs.patch; the rest of docs.patch is copied data), with FACTS.md as context; more rounds only if it blocks, three at most.
