# DOCS-PATCHES-1-A2-3, round 2: answers (author Claude Opus 5.5)

Round 2 ran on the pages with the round-1 outcomes applied. Critic: GPT 6.3 Astra (cut pass and reader test). Result: clean, 0 open reader points, 31 cuts. As in round 1, a cut is applied unless it drops a fact the brief requires to keep or breaks a rule of the description skill. The answer to the reader about core-python added new wording, so round 3 reviews it.

`git diff --shortstat` against the base commit, before this round: 8 files changed, 791 insertions(+), 185 deletions(-); after the answers below: 8 files changed, 791 insertions(+), 185 deletions(-).

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | bare-metal lead with `sh -n` in the first sentence | rejected, as in round 1 |
| 2 | DELETE the bare-metal summary sentence "They cover the GUI daemon audio path, ..." | rejected: it is the only sentence that says what the folder covers before the file list |
| 3 | "Separate `.diff` and `.sh` files preserve the pinned `.patch` manifests." | rejected: drops that the files sit in a folder of their own |
| 4 | "The template author received the builder patch ..." | rejected, as in round 1 |
| 5 | core-python lead "These 25 patches each fix one problem on `main` or `release4.3`." | rejected: code in the first sentence, and the patches come in pairs for both branches |
| 6 | core-python "They include net qube firewalls, `qvm-template`, ..." | rejected: drops three of the topics (core Python code, paranoid restore, the qrexec policy) |
| 7 | "... alone or in its repository's series." | replaced by the answer to the reader, below |
| 8 | "Each patch has deterministic tests that fail before the fix and pass after:" | applied |
| 9 | "The four `11317` patches fix narrower bugs described in" | applied |
| 10 | DELETE ", so on `main` `11319` needs `11318`" | rejected: drops a dependency that matters when applying |
| 11 | rebase sentence with the 5-second margin | applied |
| 12 | "All 17 `release4.3` states had 0 new `pylint`, `black -l80` or `mypy` findings." | applied |
| 13 | "Two model families reviewed each step. All reviews passed:" | applied |
| 14 | "A hostile re-review reran each patch's tests." | applied |
| 15 | "Where review found a bug, only the revised `v2` remains." | applied |
| 16 | DELETE "Notes: Accepted as is." | rejected: a note of the base page whose meaning this lane can't confirm; SUMMARY.md lists it |
| 17 | PR queue lead without the date | rejected: drops the date and "pull request candidates", and starts with code |
| 18 | "Most went upstream in revised form that day." | rejected: drops "as the pull requests named below" |
| 19 | "Each patch applies with `git am` on its listed base and has a subject of at most 60 characters." | applied |
| 20 | "Each container test fails before the fix and passes after." | applied |
| 21 | "PGP-sign these unsigned files before pushing." | applied |
| 22 | "Closed unmerged." | rejected, as in round 1 |
| 23 | expansion lead starting with a date | rejected, as in round 1 |
| 24 | "Two model families reviewed each patch. See the expansion ledger." | applied |
| 25 | "In each subfolder, check the manifest with `sha256sum -c --strict SHA256SUMS.txt`." | applied |
| 26 | "All 8 are third-party patches below the Qubes security bulletin threshold" | applied |
| 27 | "... tested `CLEAN` in" | applied |
| 28 | DELETE the c2 sentence listing VPN qubes, `mirage-qubes`, ... | applied: the title names them |
| 29 | "Tests used containers, network namespace models and builds only, with no live Qubes VM." | applied |
| 30 | c3 lead "This folder has 12 patches from an audit of 14 third-party Qubes community projects." | applied this time: the title names the topic, Salt, Ansible and split qrexec tools |
| 31 | "Deterministic tests: `58` failed and `6` passed before the fixes, `64/64` passed after." | applied: the semicolon of round 1 is gone |

## Reader

- Answer 5, core-python "says every patch applies alone when `11319` depends on earlier patches": fixed. The section now says that every patch applies cleanly in the combined series of its repository and that all but one also apply on their own, with the exception explained under apply order. This follows the base page ("both standalone and in combined repository series (one exception since 7 December 2026 ...)").
- Answer 5, "why `H12-03` links to `h12-04` files": the finding and the file names are those of the base page and of the files in the folder. This lane did not rename files; SUMMARY.md lists the mismatch.
- Answer 5, "Accepted as is": a note of the base page; SUMMARY.md lists it as a note whose meaning this lane could not confirm.
- Answer 6, skimmed sentences: kept for the reasons of round 1 (facts of the record; the model line and the disclosure are required).
- Answer 7: no Testing and verification fold on tracker pages.
