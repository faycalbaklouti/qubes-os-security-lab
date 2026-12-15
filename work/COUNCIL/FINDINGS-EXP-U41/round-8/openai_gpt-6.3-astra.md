BLOCKING: none

NON-BLOCKING:
- igb proof, T1 and T4 (W4, S3, T7) | Keep “after VF0 asks to delete it” and “filter that VF0 asked to delete.” Both distinguish the request from its outcome. The four archived logs support the revised rows. [Accuracy and tone](https://github.com/QubesOS/qubes-doc/pull/1765).
- Audit page, verification pass and finding 2 (W6, T2, T3) | Both deletions are present. The disclosure still identifies the verification models, and the sentence about #9963 still explains the prerequisite. No further change. [Repetition](https://github.com/QubesOS/qubes-core-admin/pull/905).
- Advisories 67 and 69 | Keep the affected configurations, demonstrated impact, self-checks, workarounds and verification limits visible. Both distinguish default installations from the tested configurations. Keep the `sec:low` classifications separate from QSB eligibility. [Security scope](https://github.com/QubesOS/qubes-issues/issues/11350).
- Four proof READMEs | Keep the separate evidence records and the link to the existing live restore proof. The distinction between live restores, policy checks, container tests and emulated hardware matters more than consolidating the pages. Link the full logs rather than duplicating them. [Documentation reuse](https://github.com/QubesOS/qubes-doc/pull/1676).
- Audit findings and coverage tables | Keep the verdicts, priorities, destinations and evidence types together. The unconfirmed and refuted findings remain distinguishable from demonstrated results. The four-column table warrants horizontal scrolling on phones because its columns answer different review questions.
- Disclosures (S6) | Retain the fixed-form `Models used:` lines. They account for all seven recorded style warnings and preserve the required attribution. The recorded rendering checks report no errors or warnings. All seven reviewed pages match the checkout. [Disclosure guidance](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338).

CHOICE: Keep advisory 67 neutral about the three possible fixes. The extension check has live evidence but excludes authorized management qubes. The policy alternative has parser evidence only. The device-assignment alternative remains untested. [Ben explicitly asked to wait for Marek’s input](https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7734668272).

VERDICT: ready
