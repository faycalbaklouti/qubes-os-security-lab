BLOCKING: none

NON-BLOCKING:
- `README.md:9` (W4, T7). Keep “when Xen uses FRED.” Hardware support alone doesn't establish exposure. The distinction between Xen's behavior and the Qubes OS configuration matters for precisely the reason given in [qubes-secpack#87](https://github.com/QubesOS/qubes-secpack/pull/87). | No change.
- `README.md:81` (W4, T7). Keep “the only source change between the three Xen 4.22.0 builds.” It describes the experimental comparison without claiming binary identity. The limitation to Bochs belongs in the same sentence. See [SECURITY-WRITING.md §4](inputs/prose/SECURITY-WRITING.md#4-impact-scaled-to-severity). | No change.
- `README.md:1–29` (W1, W9, T1). Keep the effect and security grounds first, followed by the release and configuration distinctions, exposure check and workaround. The additional space distinguishes demonstrated results from untested configurations. See [SECURITY-WRITING.md §§2–6](inputs/prose/SECURITY-WRITING.md) and [qubes-posts#146](https://github.com/QubesOS/qubes-posts/pull/146). | No change.
- `README.md:33–51` (W9, T2–T3). Retain the definition of “fault frame.” The appositive establishes terminology used later. The existing source quotation and explanation serve different purposes; neither constitutes a submitted patch. See [DOCS.md §7](inputs/prose/DOCS.md#7-accuracy-and-tone). | No change.
- `README.md:53–312` (W8, T7). Keep the comparison table visible, the excerpts folded and the full records linked. Retain the exclusions, unexplained observation and distinction between the two sets of runs. They qualify the evidence rather than narrate the editing process. D2.6 applies to PR descriptions, not this proof README. See [SECURITY-WRITING.md §4](inputs/prose/SECURITY-WRITING.md#4-impact-scaled-to-severity). | No change.
- `README.md:314–378` (S5, S7, T2). Keep the reproduction, verification and file index sections separate from the user-facing guidance. The distinction between the original runs and the published-step reruns belongs in the proof record. See [DOCS.md §§2–4](inputs/prose/DOCS.md) and [ISSUES.md §4](inputs/prose/ISSUES.md#4-the-template-headings-dataheading-filljson). | No change.
- `README.md:380–382` (S6). The reported warning concerns the required single-line model attribution. Splitting it would contradict the explicit format instruction. Keep the disclosure last, consistent with [desktop-linux-manager#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338). | No change.

CHOICE: Keep both precision edits and the existing fault-frame definition. The revised wording narrows the claims without losing information needed to interpret the evidence.

VERDICT: ready
