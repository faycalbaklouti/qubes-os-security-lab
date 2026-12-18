# Council DOCS-PATCHES-1-A2-3, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut DOCS-PATCHES-1-A2-3.docs.patch: openai/gpt-6.3-astra | 26 cuts applied, 0 not found | - | - | 130 s |
| reader DOCS-PATCHES-1-A2-3.docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 54 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## DOCS-PATCHES-1-A2-3.docs.patch

Cut text: `/srv/lanes/council/DOCS-PATCHES-1-A2-3/round-3/cut-DOCS-PATCHES-1-A2-3.docs.patch` (26 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The script passes `sh -n`."
- REPLACE "The builder patch went to the author of the template by mail on 12 December 2026, as patch 1 of a two-patch series" WITH "The template author was mailed the builder patch on 12 December 2026 as patch 1 of 2"
- REPLACE "Every patch applies cleanly with `git am --whitespace=error` in the combined series of its repository, and all but one also apply on their own." WITH "Every patch applies cleanly with `git am --whitespace=error` in its repository's series. All but one also apply alone."
- REPLACE "That includes compatibility with the second-pass" WITH "The series also works with the second-pass"
- REPLACE "The exception is explained under [apply order](#apply-order)." WITH "See [apply order](#apply-order) for the exception."
- REPLACE "The fix sent upstream is " WITH "Upstream fix: "
- REPLACE "which `11319` uses, so on `main` `11319` needs `11318`." WITH "which `11319` uses."
- REPLACE "Both were rebased onto `73933dd1f5` on 8 December 2026 and replace the older files, so the rebased files no longer apply on `da440b65e2`." WITH "Both were rebased onto `73933dd1f5` on 8 December 2026. Their replacements no longer apply on `da440b65e2`."
- REPLACE "The `main` test counts above were measured on the files for `afb194637fe5` that were replaced on 8 December 2026. The same holds for the SHA-256 values in [`SUMMARY.md`](../../../verification/verified-patches/core-python/SUMMARY.md)." WITH "The `main` test counts above and the SHA-256 values in [`SUMMARY.md`](../../../verification/verified-patches/core-python/SUMMARY.md) refer to the files for `afb194637fe5` replaced on 8 December 2026."
- REPLACE "## Patches in other folders that stack with these" WITH "## Compatible patches in other folders"
- REPLACE "It also has 11 Qubes core patches prepared as pull requests, in" WITH "Another 11 Qubes core patches prepared as pull requests are in"
- REPLACE "A hostile re-review reran each patch's tests. Where review found a bug, only the revised `v2` remains." WITH "A hostile re-review reran each patch's tests. Where it found a bug, only `v2` remains."
- REPLACE "Evidence: qtest: 42 lines to 1; 8 of 8 VGA cases. Notes: qtest with a grant shim, not a live stubdomain." WITH "Evidence: qtest with a grant shim, not a live stubdomain: 42 lines to 1; 8 of 8 VGA cases."
- REPLACE "Review noted QEMU's own renderer path is still unchecked." WITH "QEMU's own renderer path is still unchecked."
- REPLACE "The fix is real (device argument, keyboard+mouse devices), but the earlier stated reason, BusyBox `sed` producing `qubes.Inputumouse`, was wrong: the template ships GNU sed." WITH "The fix covers the device argument and keyboard+mouse devices. The earlier explanation that BusyBox `sed` produced `qubes.Inputumouse` was wrong: the template ships GNU sed."
- REPLACE "These eleven patches for QubesOS repositories, each with one purpose, were prepared as pull request candidates on 11 December 2026. They were made with `git format-patch`." WITH "These eleven single-purpose patches for QubesOS repositories were made with `git format-patch` on 11 December 2026."
- REPLACE "Most went upstream in revised form that day, as the pull requests named below." WITH "Most went upstream in revised form that day."
- REPLACE "The current state of every pull request is in [docs/submissions.md](../../../../docs/submissions.md)." WITH "[docs/submissions.md](../../../../docs/submissions.md) lists each pull request's current status."
- REPLACE "It was closed without being merged." WITH "It was closed unmerged."
- REPLACE "This folder holds the patches from the expansion of the audit on 9 December 2026, from 124 to" WITH "On 9 December 2026 the audit expanded from 124 to"
- REPLACE "This folder has 8 patch files for the most used Qubes community projects. They cover" WITH "The 8 patches cover"
- REPLACE "Each patch has a deterministic test that fails before the fix and passes after it." WITH "Each patch has a deterministic test that fails before the fix and passes after."
- REPLACE "and `sd-log` (`21/21` `log`, `110` `export`, `6/6` Rust `proxy`, `30/30` Python `proxy` upstream suites PASS)." WITH "and `sd-log`. All upstream suites passed."
- REPLACE "All 11 are outside the bar of a Qubes security bulletin, described in" WITH "All 11 fall below the Qubes security bulletin threshold, as described in"
- REPLACE "All 12 are outside the bar of a Qubes security bulletin, described in" WITH "All 12 fall below the Qubes security bulletin threshold, as described in"
- REPLACE "The patches were also checked with the real binaries:" WITH "Tests also used the real binaries:"

### Reader

1. This rewrites eight READMEs in the verified patch archive. It explains what each patch fixes, which revision it applies to, how it was tested and what happened to it upstream.

2. Anyone choosing a patch from the archive can mistake an older version for the one submitted upstream, or rely on test results from a superseded revision. Some patches are kept only as historical records.

3. It replaces wide tables and long introductory paragraphs with sections grouped by patch or project. It adds upstream submission links and statuses, corrects the bare-metal folder’s file count, and brings the withdrawal of Alpine patch 39 into the introduction. It changes no patch files.

4. Not stated explicitly. The new layout makes it easier to find a particular patch and read its limitations alongside its results.

5. I’d check three things before merging:
   - The core Python page says all but one patch apply independently, but describes dependencies for both `main` and `release4.3` versions of `11319`. Does the exception count fixes or files?
   - The ecosystem page says only `v2` remains where review found a bug, but entries 39 and 53 describe `v3`. Which versions are actually in the manifest?
   - Do the linked submissions cover the entire archived patch or only part of it? I’d also check the status labels against the submission ledger and make sure the historical test counts aren’t presented as results for the current files.

6. I would have skipped these sentences:

   > Each includes all the fixes from the first round of hostile review ([round-1 report], [full summary and logs]).

   > One test was renamed, a few lines rewrapped and two clock-dependent tests given a 5-second margin.

   > Two model families reviewed each step.

   > All reviews passed:

   > Each patch applies with `git am` on its listed base and has a subject of at most 60 characters.

   And, after the first occurrence, the repeated footer:

   > Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

   > Written with AI assistance.

7. There’s no “Testing and verification” section in the supplied text. I would open one if it showed how the revised inventories, links, application order and upstream statuses were checked. The existing “Review records” sections concern the underlying patches, which is a different question.
