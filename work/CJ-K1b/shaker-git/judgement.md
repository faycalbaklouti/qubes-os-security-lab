# Judgement: unman/shaker, "git: serve only the repository named in the qrexec call"

Live re-check (12 Dec): default branch `main`, HEAD `963a99253982` (1 Nov 2026), the same base as the test. Open PR #1 (typo) only. Open issues are unrelated (Tor recipe, pihole, cacher). No CONTRIBUTING, PR template or AI policy. Status: READY.

The text was already clear: point, reproducer, fix, table. Changes:
- Dropped the two "Salt states applied" folds. The patched one was confusing: empty `git.install_client` output, and a `ln -sf dash` error because sh was already dash. Kept from them only the 3 lines a reviewer needs (sha256 of the installed `qubes.Git`, and `grep -c QREXEC_SERVICE_ARGUMENT` 0 vs 1), at the top of the before/after folds. The full Salt output stays in the proof.
- Added a short visible block with the decisive lines: `key.txt` stolen and `secret` overwritten on main, `No such file` and `secret initial` with this PR. It's labelled as shortened commands.
- Explained `evil-qrexec` in one sentence and named the server/client qubes, since both appear in the folded logs.
- Untested scope tightened: says plainly that Fedora 44 qubes were used, not the formula's Debian template, and that the bash 5.3 hang also happens on main.

Commit message: unchanged (accurate).
