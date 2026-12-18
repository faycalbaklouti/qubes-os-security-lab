# Council DOCS-PATCHES-1-A2-3, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut DOCS-PATCHES-1-A2-3.docs.patch: openai/gpt-6.3-astra | 29 cuts applied, 0 not found | - | - | 76 s |
| reader DOCS-PATCHES-1-A2-3.docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 55 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## DOCS-PATCHES-1-A2-3.docs.patch

Cut text: `/srv/lanes/council/DOCS-PATCHES-1-A2-3/round-1/cut-DOCS-PATCHES-1-A2-3.docs.patch` (29 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This folder has eight diff files and one hardening script for templates. The script passes `sh -n`." WITH "This folder has eight diffs and one template hardening script that passes `sh -n`."
- REPLACE "The files use the `.diff` and `.sh` extensions and sit in their own folder, so the pinned `.patch` manifests of the other folders stay unchanged." WITH "A separate folder for `.diff` and `.sh` files keeps the pinned `.patch` manifests unchanged."
- REPLACE "To check them, run `sha256sum -c SHA256SUMS.txt` in this folder." WITH "Run `sha256sum -c SHA256SUMS.txt` here."
- REPLACE "Companion full `pacat-simple-vchan` diff adding" WITH "Adds"
- DELETE "Kept as a record."
- REPLACE "The builder patch went to the author of the template by mail on 12 December 2026, as patch 1 of a two-patch series" WITH "The template author received the builder patch by mail on 12 December 2026 as patch 1 of 2"
- REPLACE "Each one fails a test before it and passes after it, and live runs on Qubes OS 4.3.2 are in" WITH "Live runs on Qubes OS 4.3.2 are in"
- REPLACE "There is one exception to applying on its own, described under [apply order](#apply-order)." WITH "For the one exception, see [apply order](#apply-order)."
- REPLACE "Each patch passes a deterministic suite that fails before the fix and passes after it:" WITH "Each deterministic suite fails before the fix and passes after it:"
- REPLACE "Each one has all the fixes from the first round of hostile adversarial review" WITH "Each includes all fixes from the first adversarial review"
- REPLACE "Result before and after the fix:" WITH "Result:"
- REPLACE "There is no patch for `release4.3` (no `release4.3` branch upstream; `main` ships on R4.3)." WITH "Upstream has no `release4.3` branch; R4.3 ships `main`."
- REPLACE "No unit test fails at any of its 17 commits unless it also fails on unpatched upstream." WITH "None of the 17 commits introduces a new unit test failure."
- REPLACE "Each step was reviewed by two model families, and every review passed:" WITH "Both model families passed every step:"
- REPLACE "Each patch passed a hostile re-review that ran its tests again. Where that review found a bug in the first patch, only the revised `v2` is here." WITH "Each patch passed adversarial review and a test rerun. Where reviewers found a bug, only `v2` is included."
- REPLACE "lists these upstream items for patches in this folder:" WITH "lists these submissions:"
- REPLACE "What it fixes, its base, evidence and notes" WITH "Fix, base, evidence and notes"
- REPLACE "This folder has eleven patch commits for QubesOS repositories, each with one purpose, prepared on 11 December 2026 as pull request candidates. They were made with `git format-patch`." WITH "These eleven single-purpose QubesOS patches were prepared with `git format-patch` on 11 December 2026."
- REPLACE "Most of them went upstream the same day, reworked, as the pull requests named below." WITH "Most went upstream in revised form that day."
- REPLACE "The files here are unsigned, so they would need a PGP signature before a push." WITH "These unsigned files need a PGP signature before a push."
- REPLACE "It was closed without being merged." WITH "It closed unmerged."
- REPLACE "This folder holds the patches from the expansion of the audit on 9 December 2026, from 124 to" WITH "On 9 December 2026, the audit expanded from 124 to"
- REPLACE "Each patch was reviewed by two model families; the review records are in the" WITH "Two model families reviewed each patch; see the"
- REPLACE "Each one fails a deterministic test before the fix and passes it after." WITH "Each deterministic test fails before the fix and passes after."
- REPLACE "Round 3 of the dual review gave PASS for every patch:" WITH "Both reviewers passed every patch in round 3:"
- REPLACE "Items this audit opened in this repository:" WITH "Opened by this audit:"
- REPLACE "The evidence comes from container and network namespace models and builds only. None was run inside a live Qubes VM." WITH "Testing used only containers, network namespace models and builds, with no live Qubes VM."
- REPLACE "This folder has 12 patch files for 14 audited third-party Qubes community projects for Salt and Ansible automation and split qrexec tools." WITH "The audit covered 14 third-party Qubes community projects and produced 12 patches."
- REPLACE "Their deterministic suites fail before the fixes and pass after them: `58` failed and `6` passed before, `64/64` passed after." WITH "Deterministic tests: `58` failed and `6` passed before the fixes; `64/64` passed after."

### Reader

1. This rewrites eight READMEs in the verified patch archive. It groups patches by project, describes what each fixes and how it was tested, and links to upstream issues and pull requests where available.

2. Not stated explicitly. Readers looking for a particular fix have to work through dense tables, and the old bare-metal README counts nine diffs where it lists eight.

3. It replaces wide tables with individual patch sections or smaller tables grouped by project. It adds upstream status, corrects the file count and makes some warnings about withdrawn patches and application order more prominent. The patch files themselves are unchanged.

4. The reason for changing the layout is not stated. The new headings make individual patches easier to find and link to.

5. I'd check three things before merging:
   - The core Python README says every patch applies independently, but its application instructions say `11319` requires earlier patches. Which branches and base commits support standalone application?
   - The ecosystem README says every patch passed review and a test rerun, but patch 39 was withdrawn after failing verification, and several entries list only source inspection. What does “passed” mean here?
   - Do the upstream links identify the actual submitted fixes, particularly where only part of an archived patch was submitted? Do the reported test counts correspond to the files currently in the archive?

6. I would have skimmed these sentences, along with repetitions of the same disclosure across the READMEs:

   > One test was renamed, a few lines were wrapped again, and two tests that depend on the clock got a margin of 5 seconds.

   > The stack gives the tree `035f75e8fb0c`.

   > Both model families passed every step:

   > Each patch applies with `git am` on the base named below and has a subject of 60 characters or less.

   > Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.

   > Review by GPT 6.3 Astra.

   > Written with AI assistance.

7. There is no “Testing and verification” section to open. I'd open one to check whether the archived files, their checksums, application instructions and upstream links were verified against the rewritten documentation. The existing “Review records” sections answer a different question.
