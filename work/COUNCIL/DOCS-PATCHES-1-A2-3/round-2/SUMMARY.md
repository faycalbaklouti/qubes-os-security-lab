# Council DOCS-PATCHES-1-A2-3, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut DOCS-PATCHES-1-A2-3.docs.patch: openai/gpt-6.3-astra | 31 cuts applied, 0 not found | - | - | 63 s |
| reader DOCS-PATCHES-1-A2-3.docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 45 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## DOCS-PATCHES-1-A2-3.docs.patch

Cut text: `/srv/lanes/council/DOCS-PATCHES-1-A2-3/round-2/cut-DOCS-PATCHES-1-A2-3.docs.patch` (31 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This folder has eight diff files and one hardening script for templates. The script passes `sh -n`." WITH "This folder has eight diffs and one template hardening script that passes `sh -n`."
- DELETE "They cover the GUI daemon audio path, the qrexec policy prompt of GUI qubes, a community WireGuard tool, a community Devuan template and the Windows PV storage driver."
- REPLACE "A separate folder for `.diff` and `.sh` files keeps the pinned `.patch` manifests unchanged." WITH "Separate `.diff` and `.sh` files preserve the pinned `.patch` manifests."
- REPLACE "The builder patch went to the author of the template by mail on 12 December 2026, as patch 1 of a two-patch series" WITH "The template author received the builder patch by mail on 12 December 2026 as patch 1 of 2"
- REPLACE "This folder has 25 patches for the main and release 4.3 branches, each fixing one problem." WITH "These 25 patches each fix one problem on `main` or `release4.3`."
- REPLACE "They cover the Qubes core Python code, the firewall of net qubes, paranoid backup restore, the qrexec policy, `qvm-template`, the U2F proxy and app menu icons." WITH "They include net qube firewalls, `qvm-template`, the U2F proxy and app menu icons."
- REPLACE "Every patch applies cleanly with `git am --whitespace=error`, both on its own and in the combined series of its repository." WITH "Each patch applies cleanly with `git am --whitespace=error` alone or in its repository's series."
- REPLACE "Each patch has a deterministic suite that fails before the fix and passes after it:" WITH "Each patch has deterministic tests that fail before the fix and pass after:"
- REPLACE "The narrower source bugs that the four `11317` patches fix are described in" WITH "The four `11317` patches fix narrower bugs described in"
- DELETE ", so on `main` `11319` needs `11318`"
- REPLACE "One test was renamed, a few lines were wrapped again, and two tests that depend on the clock got a margin of 5 seconds." WITH "One test was renamed, a few lines rewrapped and two clock-dependent tests given a 5-second margin."
- REPLACE "Across all 17 `release4.3` states there are 0 new findings of `pylint`, `black -l80` or `mypy`." WITH "All 17 `release4.3` states had 0 new `pylint`, `black -l80` or `mypy` findings."
- REPLACE "Each step was reviewed by two model families, and every review passed:" WITH "Two model families reviewed each step. All reviews passed:"
- REPLACE "Each patch went through a hostile re-review that ran its tests again." WITH "A hostile re-review reran each patch's tests."
- REPLACE "Where that review found a bug in the first patch, only the revised `v2` is here." WITH "Where review found a bug, only the revised `v2` remains."
- DELETE "Notes: Accepted as is."
- REPLACE "These eleven patches for QubesOS repositories, each with one purpose, were prepared as pull request candidates on 11 December 2026. They were made with `git format-patch`." WITH "These eleven single-purpose patches for QubesOS repositories were prepared with `git format-patch`."
- REPLACE "Most went upstream in revised form that day, as the pull requests named below." WITH "Most went upstream in revised form that day."
- REPLACE "Each patch applies with `git am` on the base named below and has a subject of 60 characters or less." WITH "Each patch applies with `git am` on its listed base and has a subject of at most 60 characters."
- REPLACE "Each was tested in a container: its test fails before the fix and passes after it." WITH "Each container test fails before the fix and passes after."
- REPLACE "These unsigned files need a PGP signature before a push." WITH "PGP-sign these unsigned files before pushing."
- REPLACE "with the same subject. It was closed without being merged." WITH "with the same subject. Closed unmerged."
- REPLACE "This folder holds the patches from the expansion of the audit on 9 December 2026, from 124 to" WITH "On 9 December 2026 the audit expanded from 124 to"
- REPLACE "Two model families reviewed each patch, and the review records are in the" WITH "Two model families reviewed each patch. See the"
- REPLACE "Every subfolder has a `SHA256SUMS.txt` manifest. Check it with `sha256sum -c --strict SHA256SUMS.txt`." WITH "In each subfolder, check the manifest with `sha256sum -c --strict SHA256SUMS.txt`."
- REPLACE "All 8 are third-party community items outside the bar of a Qubes security bulletin, described in" WITH "All 8 are third-party patches below the Qubes security bulletin threshold, described in"
- REPLACE "Three archived and deprecated projects, `securedrop-{export,log,proxy}`, were checked and found `CLEAN` in" WITH "Three archived and deprecated projects, `securedrop-{export,log,proxy}`, tested `CLEAN` in"
- DELETE "They cover VPN qubes, `mirage-qubes`, `Qubes-VM-hardening` and NixOS templates."
- REPLACE "Testing used only containers, network namespace models and builds, with no live Qubes VM." WITH "Tests used containers, network namespace models and builds only, with no live Qubes VM."
- REPLACE "This folder has 12 patch files for 14 audited third-party Qubes community projects for Salt and Ansible automation and split qrexec tools." WITH "This folder has 12 patches from an audit of 14 third-party Qubes community projects."
- REPLACE "Their deterministic suites fail before the fixes and pass after them: `58` failed and `6` passed before, `64/64` passed after." WITH "Deterministic tests: `58` failed and `6` passed before the fixes, `64/64` passed after."

### Reader

1. This rewrites eight README files that catalogue patches from the Qubes OS audit. It groups patches by project, identifies the versions they apply to, and records what was tested and what happened upstream.

2. The old bare-metal index counts nine diffs when it lists eight and a script. Someone choosing a patch could also mistake an archived proposal for a recommended fix or assume the archived file matches the version submitted upstream.

3. It replaces wide tables with individual patch entries or smaller tables grouped by project. It adds upstream status, flags withdrawn proposals, explains patch dependencies, and distinguishes historical test results from checksums for the current files. The patches themselves don't change.

4. The reason for reorganizing the pages isn't stated. The individual headings make it easier to find one patch and read its limitations without scanning an entire table.

5. I'd check the file counts, links and upstream statuses against the manifests. I'd also ask why the core Python page says every patch applies alone when `11319` depends on earlier patches, why `H12-03` links to `h12-04` files, and whether “accepted as is” means accepted by the audit reviewers or merged upstream.

6. I skimmed these sentences, particularly the rebase history and repeated review disclosures:

   - “On 6 December 2026, `QubesOS/qubes-core-admin` `main` moved to `da440b65e2`.”
   - “That commit merged pull request #992 (as `99478535f5`) and pull request #979, which removed `has_firewall()` and `import os` from `qubes/vm/mix/net.py`.”
   - “One test was renamed, a few lines rewrapped and two clock-dependent tests given a 5-second margin.”
   - “The seven-file stack applies cleanly onto `da440b65e2`, with the final tree `0ddb0d11bf59` and no new unit-test failure at any commit.”
   - “The stack gives the tree `035f75e8fb0c`.”
   - “Two model families reviewed each step.”
   - “All reviews passed:”
   - “Two model families reviewed each patch.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section in the supplied text. I would open one if it showed how the revised inventories, links, checksums and apply instructions were checked. The “Review records” sections don't answer those questions.
