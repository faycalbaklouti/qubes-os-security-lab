BLOCKING: none

NON-BLOCKING:
- Mock boundary (W1, W4, T7) | Keep the replacement. `fuzz_drm.c:129–761` defines functions from both libraries. `run-harness.sh:27–28` uses their headers but omits both libraries from the link arguments. The revised sentence resolves both round-15 blockers.
- CI image and build results (W10, S3, T3) | Keep both revisions. The harness and CI traces identify the same image. Both amdgpu build jobs exited successfully, and the extra `-Dwerror=true` builds each passed nine tests. The text distinguishes those builds from the project's CI job.
- Untested scope and Draft status (W4, S3, T4, T7) | Keep the revised sentence. `README.md:129–133` supports all three exclusions. The visible hardware limitation explains the Draft and the request for testing. The spoiler distinguishes the Mesa source reading from an observed result.
- Opening and security grounds (S1, T1–T3, T7) | Keep the moved sentence last. The QEMU build conditions now stay together. The final clause identifies the evidence behind the claimed effects without narrating test steps or claiming a live QEMU result. This satisfies D2.1 and D4.1.
- Cause, fix and compatibility trade-off | Keep the explanation of the renderer-local check, object cleanup and host page rounding. The [msm precedent](https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1124) and [amdgpu precedent](https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1383) support the placement. The leak comparison justifies departing from the sibling error paths. The mixed-page-size limitation belongs in the visible description because it changes compatibility.
- Verification layout and proof | Keep the bold spoiler, three-row comparison, leak result, regression controls, proof link and three plain trace folds. D2.6 requires this order. The external harness supplies evidence without adding a mock framework to the upstream patch. The supplied prose norms describe Qubes OS, so they establish no independent virglrenderer preference for this formatting.
- Title and required disclosures | Keep the Draft prefix, component subject, priority suffix, Qubes OS scope statement, DCO explanation and trailers. The final style checker reported zero failures and one S6 warning on the mandatory single-line model disclosure. Retain that exception. No other D0 construction warrants a change.

CHOICE: B for both decisions in `PLAN.md`. Keep the renderer-local validation with cleanup rather than leaking the object, restoring it for another lookup or changing the common mapping contract. Keep the QEMU preconditions visible and the results folded. Option A leaves verification results visible; option C hides information needed to assess exposure.

VERDICT: ready
