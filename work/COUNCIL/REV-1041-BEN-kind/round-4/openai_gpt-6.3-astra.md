BLOCKING: none

NON-BLOCKING:
- Issue title (D3.3, T1): The timing of the visible tag change matters more than the implementation. The title follows the symptom-first pattern in ISSUES.md §3 and [#10568](https://github.com/QubesOS/qubes-issues/issues/10568). | Keep it as written.
- Brief summary (W1, W7, S3, S4, T2, T7): “already uses the updated tags” identifies when policy evaluation changes without claiming the tags persist until shutdown. Trace sections A2, B2 and C2 establish the effect; C2b and F explain why the duration matters. | Keep the sentence and the clock example. Leave the other cases and their supporting links in the existing fold (ISSUES.md §4, D3.7).
- Security assessment (W4, W9, S6, T7): The administrator controls the template change, and the resulting access is expected on the next boot. Both reasons matter. [Ben’s review](https://github.com/QubesOS/qubes-core-admin/pull/1041#pullrequestreview-6355605085) supports this distinction, as does the trusted-input explanation in [core-vchan-xen#34](https://github.com/QubesOS/qubes-core-vchan-xen/pull/34). | Keep the explanation instead of listing security effects the test did not demonstrate.
- PR title and body (D2.1, D3.8): The imperative title matches commit `452403495fdd` and PRS.md §3. Preserving the [quoted description](https://github.com/QubesOS/qubes-core-admin/pull/1041#pullrequestreview-6355605085) takes precedence over retroactively changing its wording or testing layout. | Change only the suffix while that commit remains the head. Apply D2.6 to any newly submitted PR description.

CHOICE: `[bug:low]` for both titles. The demonstrated defect is premature policy evaluation, with no further isolation loss shown. The development release, narrow template-switching conditions and shutdown workaround justify low priority. Leave the existing issue’s priority label to maintainers (ISSUES.md §§4–5).

VERDICT: ready
