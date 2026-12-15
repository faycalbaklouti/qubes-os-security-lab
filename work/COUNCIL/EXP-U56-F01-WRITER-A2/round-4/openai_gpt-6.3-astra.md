BLOCKING: none

NON-BLOCKING:
- W4, T7: “when Xen uses FRED” correctly distinguishes active use from hardware capability. The distinction matters given the different defaults described in [PLAN.md](../inputs/PLAN.md). | Keep the revised wording.
- W4, T7: “each faulting return gave the guest one event-data value, usually its own” resolves the implication that every return disclosed another domain's data. Ownership is an inference, however. The two verification logs establish that most values were zero. | For strictly observational wording, use “In these tests, each faulting return gave the guest one event-data value, usually zero.” The preceding explanation already covers ownership.
- T1, T7: The opening distinguishes the demonstrated effect from the inference about AMD hardware. The Qubes paragraph distinguishes development packages from an installed system and identifies the untested case. These distinctions follow [SECURITY-WRITING.md, sections 2–4](../inputs/prose/SECURITY-WRITING.md). | Retain the qualifications rather than shortening them away.
- W8, S7, T2: The comparison table, abbreviated excerpt, separate staging results and regression paragraph serve different purposes. The table's stock results agree with the supplied verification logs. | Keep the table and excerpt. Leave the history of earlier runs on the proof page.
- T5, T6: The component-prefixed subject, plain-text format, recipient selection and absence of patch trailers fit a bug report under the [Xen guide, sections 5–8](../inputs/xen.md) and the maintainer's [December 15 reply](https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg01088.html). | Retain the report format, proposed correction in words and disclosure. The PR spoiler rule does not apply to plain-text mail.
- S6: The single physical “Models used:” line is attribution metadata. Its length does not impair the report's argument. | Accept the recorded warning. Replace `PROOF_URL` before sending as planned.

CHOICE: Keep the self-contained report rather than the short pointer mail. The archived message should preserve the demonstrated impact, limitations, affected releases, workaround and verification results independently of the external proof page.

VERDICT: ready after the non-blocking changes
