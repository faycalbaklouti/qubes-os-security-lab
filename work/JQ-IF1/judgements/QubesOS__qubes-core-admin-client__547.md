# QubesOS/qubes-core-admin-client#547 (IF1-10926-pr): clarity judgement before posting

A maintainer first needs to know that qvm-remove crashes instead of naming the dependency, and where it crashes: `klass` on a dom0 object without a cached class. The first two lines say exactly that, with the traceback tail visible.

The proof is visible above the folds: the before/after table (AssertionError against "VM e2e-if1-t2 cannot be removed. It is in use as: - global property default_template", and `get_blind("dom0").klass` AssertionError against AdminVM) and the one-line reproducer.

There are three folds, one per run that matters: before, after, and regression with unit tests and lint. The qvm-ls usage text inside the before and after folds is verbatim; left as is.

Changed: the untested-scope sentence, now a hypothetical, so it no longer suggests that a policy can hide dom0 from its own listing. The meaning is kept. Everything else is left as is. The title follows the commit subject (the repo's norm), with [bug:low].
