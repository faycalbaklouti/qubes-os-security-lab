BLOCKING: none

NON-BLOCKING:
- W4, T7: “would first have to compromise its device model” still presents one hypothetical sequence as necessary. The previous review’s concern remains partly unresolved. | “In the device-model scenario, control of the device model alone wouldn’t suffice.” Keep the distinction between observed results and hypothetical conditions, as in [SECURITY-WRITING.md §4](inputs/prose/SECURITY-WRITING.md).
- S3, S7: “as the FRED specification and Bochs do” gives a specification and an emulator the same action. | “as specified by FRED and implemented by Bochs.”
- S3, W9: “The build swapped back fails like stock” makes the reader reconstruct which build was tested. | “Reverting the test change reproduced the failure.” This keeps the reversal distinct from the two controls.
- T1, T7: Keep the impact-first opening, the distinction between emulation and hardware, the qualified AMD assessment, and the separate treatment of the development and released Qubes versions. | Retain these qualifications rather than shortening them into an unconditional affected-systems claim. [SECURITY-WRITING.md §§2–4](inputs/prose/SECURITY-WRITING.md).
- W8, T2: Keep the release-qualified references, the distinction between tested and subsequently inspected revisions, and the explicit absence of results for unsuccessful runs. | Leave the extra run counts and speculative event types out. The response record supports those editorial decisions; I did not independently verify the branch heads or rerun the tests.
- S7, T7: Keep the separate control columns, one excerpt with omissions marked, and the distinction between the functional check and the other results. | Retain plain text and the promised permalink. The PR-specific spoiler requirement does not apply to mail. [DOCS.md §4](inputs/prose/DOCS.md), [xen.md §6](inputs/xen.md).
- Keep the component-prefixed subject, plain-text report, existing recipient choices, disclosure and omission of patch trailers. | No formatting change. The repository guide documents the mailing-list conventions; the supplied December 15 maintainer instruction supersedes its older anonymous-patch advice. [xen.md §§5–8](inputs/xen.md).

CHOICE: 3(a), the self-contained report rather than the short pointer. Keep the evidence limits visible and leave secondary results in the linked material. The other settled choices need no further editorial changes.

VERDICT: ready after the non-blocking changes
