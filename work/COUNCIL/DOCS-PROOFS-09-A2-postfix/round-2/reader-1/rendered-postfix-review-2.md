# Correction made after round 1 of the post-round review of DOCS-PROOFS-09-A2

The reviewer asked why the qubes-pass lead said the client command "still reports success" although the fix is merged. The lead now uses the past tense, like other pages for merged fixes.

Old: When the vault qube can't decrypt a password entry, the client command that reads it still reports success, with empty output. Before the fix, on `master` at `528bff5`, `qvm-pass show ENTRY` exits 0.

Now:

When the vault qube couldn't decrypt a password entry, `qvm-pass show ENTRY` reported success with no output. Before the fix, it exited 0 on `master` at `528bff5`. With the one-line patch, `ruddo.PassRead` returns the exit status of `pass` (`exit=2`). Valid entries, missing entries (`exit=8`), listing and inserting behave as before. Tested on bare-metal Qubes OS 4.3.2 on 12 December 2026. Logs: [logs/test-stock.log](logs/test-stock.log) and [logs/test-patched.log](logs/test-patched.log).
