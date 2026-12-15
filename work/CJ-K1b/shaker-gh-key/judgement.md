# Judgement: unman/shaker, "qubes-builder, qubes-doc: update GitHub CLI signing key"

Live re-check (12 Dec): `main` HEAD `963a99253982`, the same base. No open PR or issue about gh or keys. Status: READY. It can go out together with the sys-git PR (same repo, two unrelated fixes, two PRs).

The visible text was good: point, independent key check values (sha256, both fingerprints), result table, honest Fedora 44 caveats. The problem was below it. The kit had ~830 lines of folded Salt output (68-package download progress), which buried the result.
- Folds cut from 5 to 3: `dnf install gh` main+PR (verbatim, ~90 lines), `qubes-doc.install` main+PR (the run script's own result summary, verbatim), `qubes-builder.install` main+PR (excerpt marked with `[...]`, from the second run). Full Salt output stays behind the proof link.
- Cut the stock run's trailing `qvm-run` traceback (qubesd restarted by an unrelated test after the state finished). It raises a question the PR doesn't answer. The file is still in the proof.
- Untested scope made explicit: the install states were applied to Fedora 44 AppVMs, not the Fedora 43 templates the formulas create; the `create`/`clone` states weren't run. Didn't mention the SOCKS-proxy network setup; it doesn't affect what the PR changes and is in the proof README.

Files the second lane added under `proof/shaker-gh-key/logs/`: `state-qubes-{doc,builder}-{stock,patched}.log` stay. They are the only evidence for the `qubes-builder.install` table row and the third fold. `gh-perf2bm-run.sh` and `dom0-gh-proxy.py` are the scripts behind those logs, so they stay as supporting files. Nothing from them is linked individually.

Commit message: unchanged (accurate).
