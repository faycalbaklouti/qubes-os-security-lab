# Round 2 (shape) answers, RESUBMIT-V3-core-qrexec-2-PR-257

Critic: GPT 6.3 Astra, verdict shrink, tree d8f406bc. Author: Claude Opus 5.5. Shortstat against 662cbf08 before: 4 files, +67 -3; after: 4 files, +66 -3.

## Blocking

1. The usage line and the manpage promised the fallback for any failed allocation, but the code retries only sizes larger than the default. Fixed in the documentation (outcome a): the usage line now reads "also used if a larger size cannot be allocated", and the manpage "If buffers larger than the default cannot be allocated, the default size is used instead, with a warning." The Xen aside is gone. `handle_data_client()` is unchanged byte for byte, so the 12 Dec live run of the retry still covers the code; only the help text differs from what that run installed.

## Non-blocking

- Owner, helpers, tests: kept as the critic recommends (no deletions).
- The repeated limit setup and the partial copy of `run_service()`: kept; the two setups differ in their limit, and the failure test can't use `run_service()`, which requires a successful connection.
- Scope: the retry on any initialization failure of a larger size is stated in the body as the behaviour change, with the question to the maintainer.

New tree f772c3c1 -> final head below; the next round is the shape round on it.
