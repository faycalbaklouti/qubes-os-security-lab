# DOCS-PATCHES-1-A2-3, round 1: answers (author Claude Opus 5.5)

Pages: patches/verified/baremetal-and-community-20261211, core-python, ecosystem-xenstored-20261211, its qubes-core-pr-queue, expansion, and expansion/c1, c2 and c3 (README.md each).

Critic: GPT 6.3 Astra (cut pass and reader test). Result: clean, 0 open reader points, 29 cuts. The cuts were applied by hand to the page sources, except where a cut drops a fact the brief requires to keep or breaks a rule of the description skill.

`git diff --shortstat` against the base commit, before this round: 8 files changed, 791 insertions(+), 185 deletions(-); after the answers below: 8 files changed, 791 insertions(+), 185 deletions(-). The answers changed wording inside lines, so the line counts barely move; the text is shorter where cuts removed repeated sentences, and a few sentences were added where the reader asked for missing context.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | bare-metal lead in one sentence with `sh -n` | rejected: puts code in the first sentence (the lead rule); the two short sentences stay |
| 2 | "A separate folder for `.diff` and `.sh` files keeps the pinned `.patch` manifests unchanged." | applied |
| 3 | "Run `sha256sum -c SHA256SUMS.txt` here." | applied with a change: "Check the files with `sha256sum -c SHA256SUMS.txt` in this folder." keeps what the command is for |
| 4 | "Adds" for "Companion full `pacat-simple-vchan` diff adding" | applied: the heading says "all `pacat-simple-vchan` fixes" and the cell says "on top of `01`" |
| 5 | DELETE "Kept as a record." | rejected: it says why a diff marked "do not apply" is still in the folder |
| 6 | "The template author received the builder patch ..." | rejected: the record shows the patch was mailed, not that it was received |
| 7 | core-python lead "Live runs on Qubes OS 4.3.2 are in ..." | applied: the next section says that each patch fails a test before and passes after |
| 8 | "For the one exception, see apply order." | applied |
| 9 | "Each deterministic suite fails before the fix and passes after it:" | applied with a change: "Each patch has a deterministic suite that ..." keeps that every patch has one |
| 10 | "Each includes all fixes from the first adversarial review" | applied with a change: "the first round of hostile review" |
| 11 | "Result:" | applied (13 sections) |
| 12 | "Upstream has no `release4.3` branch; R4.3 ships `main`." | applied with a change: a comma instead of the semicolon (S6) |
| 13 | "None of the 17 commits introduces a new unit test failure." | applied |
| 14 | "Both model families passed every step:" | rejected: it reads as if the reviewers themselves passed; the current sentence says the reviews passed |
| 15 | ecosystem lead "Each patch passed adversarial review and a test rerun ..." | applied with a change, also answering the reader: "Each patch went through a hostile re-review that ran its tests again. ... Patch 39 was withdrawn after a later end-to-end run and is kept as a record." |
| 16 | "lists these submissions:" | applied |
| 17 | "Fix, base, evidence and notes" | applied |
| 18 | PR queue lead starting with `git format-patch` | applied with a change: "These eleven patches for QubesOS repositories, each with one purpose, were prepared as pull request candidates on 11 December 2026.", then "They were made with `git format-patch`." keeps "pull request candidates" and no code in the first sentence |
| 19 | "Most went upstream in revised form that day." | applied with a change: keeps "as the pull requests named below" |
| 20 | "These unsigned files need a PGP signature before a push." | applied |
| 21 | "It closed unmerged." | rejected: a pull request doesn't close itself; "It was closed without being merged." stays |
| 22 | expansion lead "On 9 December 2026, the audit expanded ..." | rejected: the first sentence would start with a frame instead of the main clause (S1, T1), and the next sentence would lose its subject |
| 23 | "Two model families reviewed each patch; see the" | applied with a change: "Two model families reviewed each patch, and the review records are in the expansion ledger." (no semicolon) |
| 24 | "Each deterministic test fails before the fix and passes after." | applied with a change: "Each patch has a deterministic test that fails before the fix and passes after it." (c1, c2) |
| 25 | "Both reviewers passed every patch in round 3:" | applied (c1, c2, c3) |
| 26 | "Opened by this audit:" | applied (c1, c2, c3) |
| 27 | c2 "Testing used only containers, network namespace models and builds, with no live Qubes VM." | applied |
| 28 | c3 lead "The audit covered 14 third-party Qubes community projects and produced 12 patches." | rejected: drops what the projects are (Salt and Ansible automation and split qrexec tools), the subject of the folder |
| 29 | c3 "Deterministic tests: `58` failed ...; `64/64` passed after." | rejected: a label and a semicolon (S6); the current full sentence stays |

## Reader

- Answer 5, core-python "says every patch applies independently, but `11319` requires earlier patches": the section says every patch applies on its own and in its series, and points to the one exception under apply order, which explains `11319`. The wording now reads "For the one exception, see apply order."
- Answer 5, ecosystem "every patch passed review and a test rerun, but patch 39 was withdrawn": fixed as in cut 15. The lead now says the patches went through the re-review and that patch 39 was withdrawn after a later end-to-end run. The rows that list only source inspection say so in their evidence column.
- Answer 5, "do the upstream links identify the actual submitted fixes": the pages name a pull request as the sent version only where its title and commits match (the PR queue: same subject or the same change opened on 11 December 2026, checked against the commits in the GitHub snapshot). Elsewhere they list "Opened by this audit" for the repository or say "related". The test counts are those of the base pages, not rerun here.
- Answer 6, skimmed sentences: kept. They are facts of the record (the renamed test and the 5-second margin, the stack tree, the subject length rule), and the brief requires every fact to stay. "Each step was reviewed by two model families, and every review passed:" introduces the fold.
- Answer 7: tracker pages have no Testing and verification fold.
