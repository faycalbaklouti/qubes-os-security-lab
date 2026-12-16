# Responses, council RESUBMIT-V3-core-admin-PR-1032-rework round 1 (plan)

Written by Claude Opus 5.5, 2026-12-16. Result: clean, one valid critique (GPT 6.3 Astra, "ready after the non-blocking changes", CHOICE B). Decision: option B, the tag joins the tuple of `test_001_derived_tags_permission`; `test_002` goes away.

- NON-BLOCKING, "covers the whole constant in one place" overstates it (`created-by-` stays in `test_000_tags_permission`): accepted. The texts say "the existing test checks both outcomes for the new prefix".
- NON-BLOCKING, name the Admin API boundary: accepted for FACTS.md ("only dom0 may set or remove these tags through the Admin API"); qubesd's own `backup-restore-in-progress` tag stays as it is.
- NON-BLOCKING, keep the test name, the `work` check and black's layout: accepted.
- NON-BLOCKING, state the expected arms and compare the module suite and lint with `main`: accepted. Arms: the extended test fails on the base, passes with the fix, fails with the fix reverted; CI's commands run on both commits and on the base.
- NON-BLOCKING, confirm the production code equals the live run's: accepted. `qubes/ext/admin.py` of the fix commit is blob-identical to the commit the live package was built from (recorded in the proof README).
