BLOCKING: none

NON-BLOCKING:
- The revised openings correctly limit the immediate tag change to the first switch. Stock C2b confirms why that qualification matters. The issue distinguishes the observed behavior from the intended behavior in [core-admin#870](https://github.com/QubesOS/qubes-core-admin/pull/870). | Keep both openings.
- The PR distinguishes successful calls from policy decisions that would prompt the user. The development release, administrator action and limits on demonstrated impact support the classification under `SECURITY-WRITING.md` §§2–4 and [qubes-issues#11350](https://github.com/QubesOS/qubes-issues/issues/11350). | Keep the stated limits.
- The commit explains why the shared pre-set handler owns the deferral, why changing back still resets it, and why neither extension needs its own workaround. The existing test helper covers both classes, consistent with [#999](https://github.com/QubesOS/qubes-core-admin/pull/999) and [#859](https://github.com/QubesOS/qubes-core-admin/pull/859). | Keep the commit message and unchanged tree.
- The revised B3, E and G descriptions agree with the supplied evidence. The folds distinguish the shutdown retry from the repeat, the two failing regression tests from the passing fix, and the unchanged storage failures from lint results. | Keep the folds and links. The visible explanation stands alone, as recommended by `qubes-core-admin.md` §6.
- All three style checks exited 0. The only warnings were S6 on the mandatory “Models used:” lines. The S2 detector mistook the imperative “Set active_template” for a subject. The S3 passives retain the qube or property as the topic. | Keep these constructions. No wording change is needed.
- Both bodies contain `TRACKER_PROOF_URL` as well as `PROOF_URL`. The posting instructions explicitly describe only the latter. | Ensure finalization resolves both tokens separately and substitutes `ISSUE_NUMBER` in the PR and commit before submission.

CHOICE: Option A and `[sec:low]`. Recording the active template before the property changes fixes the shared cause without duplicating logic in the extensions. The same running guest gained access before the intended transition. The required administrator action and development-only scope justify low priority.

VERDICT: ready
