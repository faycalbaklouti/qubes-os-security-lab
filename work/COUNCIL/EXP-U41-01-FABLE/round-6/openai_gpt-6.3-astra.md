BLOCKING:
- `README.md:137`, T7: “Nothing here measures timing or memory.” | `01-vfs.sh:56` measures free memory, and `01-vfs.log:41-42` records `4065`. `lib.sh:114,137` measures startup time, recorded as 51 seconds in `run-pr.log:131` and 50 seconds in `run-pr-fix9963.log:114`. The results do not depend on those measurements, but the measurements exist. | Replace the first sentence with “The test results don't depend on timing or memory measurements.” Keep the dated KSM statement.

NON-BLOCKING:
- All round 5 decisions are applied. The warning, conditional wording, dated branch scope, cleanup failure, terminology, journal excerpts, permission question and disclosures match the decisions. The README alone retains the #904 precedent, consistent with [ben-grande’s objection to repetition](https://github.com/QubesOS/qubes-core-admin/pull/905). | No change.
- The live and unit tables match the supplied logs, including the two skips. The negative runs claim only the absence of assigned PCI devices. The proof distinguishes the test check from a proposed patch and states its cost for management qubes. This follows the repository’s preference for [tests that demonstrate the failure](https://github.com/QubesOS/qubes-core-admin/pull/859) and [careful treatment of permission boundaries](https://github.com/QubesOS/qubes-core-admin/pull/985). | No change.
- The upstream tree checks, host KSM reading and unit test implementation are documented in the supplied context but cannot be independently verified from the supplied logs alone. Round 5 explicitly retained those statements. | No change.

CHOICE: A. One top-level comment keeps the permission question with the design discussion, following [marmarek](https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7618930814) and [ben-grande](https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7638180267). Keep the detailed evidence on the linked proof page.

VERDICT: blocks submission
