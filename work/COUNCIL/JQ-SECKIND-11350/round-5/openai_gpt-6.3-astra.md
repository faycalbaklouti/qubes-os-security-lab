BLOCKING: none

NON-BLOCKING:
- Classification (D4.1a) | Keep `[sec:high]` on all three. [#11350](https://github.com/QubesOS/qubes-issues/issues/11350) carries `security` and `P: major`. [Marek’s exclusion of community templates from security support](https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7585578905) rules out a QSB, not the demonstrated integrity failure.
- Placement (T1, D2.1, D3.2) | Keep the paragraph after each summary. The supplied bodies differ only by the suffix and insertion. Preserve the existing headings, traces and discussion. [#9044](https://github.com/QubesOS/qubes-issues/issues/9044) illustrates why a security label alone is insufficient.
- Attacker and consequence (W4, W7, S3, T7) | Keep mirror control as the precondition and the [documented template-wide consequence](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L22-L24) outside “Shown”. [QSB-122](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-122-2026.txt) supports that distinction.
- Affected installations (W9, S1, S11, T7) | Keep “only if”, the [dated regression](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd), clones and standalones. Retain #712’s terminology. The necessary condition avoids claiming every build was tested.
- “from a test repository” (T7) | “from a local test repository” would make the [offline demonstration](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c328f77f5bc8573f246f78cc259cf38d57744343/proofs/QubesOS__qubes-issues__11350/README.md) explicit. The existing wording is accurate.
- Shared verification (S2, S4, T6) | Keep the package installation result and cross-repository issue reference. Leave #83’s disk checks and #712’s sibling signature checks in their existing verification sections. Repeating them would add the redundancy [Ben objected to](https://github.com/QubesOS/qubes-core-admin/pull/905).

CHOICE: B as revised. A overstates the delivery path and tested population. C leaves the security classification unexplained. B distinguishes the documented consequence from the observed package installation.

VERDICT: ready
