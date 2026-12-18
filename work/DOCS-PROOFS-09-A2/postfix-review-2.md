# Correction made after round 1 of the post-round review of DOCS-PROOFS-09-A2

The reader of that round asked why the qubes-pass lead still said the client command "still reports success" although the fix is merged. The lead now uses the past tense for the old behavior, as the other pages of merged fixes do.

Old: When the vault qube can't decrypt a password entry, the client command that reads it still reports success, with empty output. Before the fix, on `master` at `528bff5`, `qvm-pass show ENTRY` exits 0.

Now:

When the vault qube couldn't decrypt a password entry, the client command that read it still reported success, with empty output. Before the fix, on `master` at `528bff5`, `qvm-pass show ENTRY` exited 0. With the one-line patch, `ruddo.PassRead` exits with the non-zero status of `pass` (`exit=2`). Valid entries, missing entries (`exit=8`), listing and inserting behave as before. This ran on bare-metal Qubes OS 4.3.2 on 12 December 2026, and the logs are [logs/test-stock.log](logs/test-stock.log) and [logs/test-patched.log](logs/test-patched.log).
