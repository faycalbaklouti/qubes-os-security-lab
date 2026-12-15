BLOCKING: none

NON-BLOCKING:
- Fold 1, working directory (`mr-body.md:31`). `run-harness.sh:7,76–78,92–94` confirms that both executables run from `/w/build`. | No change.
- Fold 1, fuzzer input (`mr-body.md:34`). The absolute path matches `run-harness.sh:94` and the `Executed` records at lines 66, 79, 92 and 118. The previous relative path would resolve under `/w/build`. | No change.
- Title, impact and security grounds. The component prefix follows the supplied [amdgpu precedent](https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1383). The opening distinguishes demonstrated renderer behavior from conclusions drawn from QEMU source. `SECURITY-WRITING.md` sections 2–4 support that distinction. | No change.
- Cause, fix and cleanup. The explanation identifies why the renderer owns validation and why copying the [msm check](https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1124) alone would leak. The two 40-byte LeakSanitizer results support the additional cleanup. | No change.
- Verification, limitations and Draft state. The table exposes both failures and the valid controls. The page-size limitation and hardware test request remain visible. The proof link and three folds keep the remaining evidence accessible without interrupting the explanation. | No change.
- Required Qubes OS scope, DCO explanation and disclosure. These are submission requirements. The supplied prose norms describe Qubes OS, so they do not establish a separate virglrenderer preference for these disclosures. | No change.
- D0 checks W1–W10, S1–S11 and T1–T7. Neither revised line introduces a terminology, sentence or scope error. The mechanical check returned zero failures and one S6 warning on the required single-line `Models used:` disclosure. | Retain the disclosure as required.

CHOICE: Keep the revised fold 1 comment and option B from `PLAN.md`. The explicit working directory and absolute input path describe the recorded invocation accurately. Option B follows the existing renderer-specific validation approach and releases the removed object, avoiding the measured leak without changing the common mapping interface.

VERDICT: ready
