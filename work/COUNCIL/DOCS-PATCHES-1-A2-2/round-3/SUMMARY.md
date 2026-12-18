# Council DOCS-PATCHES-1-A2-2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut DOCS-PATCHES-1-A2-2.docs.patch: openai/gpt-6.3-astra | 24 cuts applied, 0 not found | - | - | 130 s |
| reader DOCS-PATCHES-1-A2-2.docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 51 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## DOCS-PATCHES-1-A2-2.docs.patch

Cut text: `/srv/lanes/council/DOCS-PATCHES-1-A2-2/round-3/cut-DOCS-PATCHES-1-A2-2.docs.patch` (24 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The second review pass on 30 November 2026 changed two of them, so most results below cover versions that are no longer in this folder." WITH "The second review on 30 November 2026 changed two patches, so most results cover versions no longer in this folder."
- REPLACE "The restore code in dom0 passes only exact file names or VM directories, so it is compatible with this." WITH "The dom0 restore code already passes only exact file names or VM directories."
- REPLACE "One existing flaky test is unchanged." WITH "One test was already flaky."
- DELETE "The new tests ran against the unpatched code."
- REPLACE "The tests are unit and regression tests with stubs, run on the lab host and not on a running Qubes OS system." WITH "Unit and regression tests used stubs on the lab host, not a running Qubes OS system."
- REPLACE "The cases that pass before the fix are positive controls, such as a well-formed property or a valid layout, and they pass in both runs." WITH "Positive controls, including a well-formed property and a valid layout, pass in both runs."
- REPLACE "No runtime regression tests before or after the fix (see Limits)." WITH "No runtime tests (see Limits)."
- REPLACE "Regression tests: none at runtime (see limitations). Before the fix: n/a. After the fix: builds." WITH "No runtime tests (see Limits). The patched code builds."
- REPLACE "The run before the fix used the final test files against the original sources, plus only the test hook described below." WITH "The baseline used the final tests against the original sources with only the test hook described below."
- REPLACE "This is intended, because the paste is the newer clipboard operation." WITH "The paste is the newer clipboard operation."
- REPLACE "The tests are a sanitizer harness and Python regression tests run on the lab host, not on a running Qubes OS system." WITH "A sanitizer harness and Python regression tests ran on the lab host, not on a running Qubes OS system."
- REPLACE "The patch passes `git apply --check` against `main`, the secret regex scan of the patch is clean, and `git status --porcelain` is empty." WITH "The patch passes `git apply --check` against `main`. The secret regex scan found nothing, and `git status --porcelain` is empty."
- REPLACE "All five failures come from the environment and predate the patch." WITH "All five are pre-existing environment failures."
- REPLACE "QubesDB shares configuration between dom0 and each qube. `qubes-linux-utils` contains the partition table tool and file copy code." WITH "QubesDB shares dom0 and qube configuration. `qubes-linux-utils` handles partition tables and file copying."
- REPLACE "now holds the rebuilt patch, and its evidence is in the [second-pass evidence]" WITH "now holds the rebuilt patch (see [second-pass evidence]"
- REPLACE "Every test case runs in its own forked process, so a sanitizer abort fails only that case." WITH "Each case runs in a forked process, so a sanitizer abort fails only that case."
- REPLACE "The first versions of three hardening patches for the Split GPG tools fix findings F1 to F8 in the services that let a qube use keys kept in another qube." WITH "The three first-pass patches fix F1 to F8 in Split GPG services that let a qube use keys held in another qube."
- REPLACE "Both runs skipped test_009_genkey_with_pinentry, a skip that predates this change." WITH "Both runs skipped test_009_genkey_with_pinentry, as before."
- REPLACE "The upstream `make` prints the same warnings before and after the change: one existing note about the redefinition of `_FORTIFY_SOURCE`, from the flags of the Makefile itself on Ubuntu gcc." WITH "Before and after the fix, upstream `make` prints one note: the Makefile flags redefine `_FORTIFY_SOURCE` on Ubuntu gcc."
- REPLACE "Unchanged in the second pass and not tested again in it." WITH "Neither changed nor retested in the second pass."
- REPLACE "Its netback and privcmd changes, which the second pass repaired and dropped, are described in [WITHDRAWN.md](WITHDRAWN.md)." WITH "See [WITHDRAWN.md](WITHDRAWN.md) for the netback and privcmd changes."
- REPLACE "The F1 test places the `data` array of the event 64 bytes into a larger buffer that the test owns, so the out-of-bounds read before the fix is deterministic." WITH "The F1 test puts the event's `data` array 64 bytes into its own larger buffer, making the pre-fix out-of-bounds read deterministic."
- REPLACE "The Python test dependencies were installed only into a virtual environment of the lab:" WITH "Python test dependencies were installed only in a lab virtual environment:"
- REPLACE "The runs used the committed trees." WITH "Tests used the committed trees."

### Reader

1. This rewrites eight pages documenting the first round of tests for Qubes OS hardening patches. It distinguishes the versions originally tested from patches later repaired, withdrawn, replaced or submitted upstream.

2. Readers could mistake passing tests for evidence that the patches currently in the repository work. Some original patches introduced regressions themselves, including a DNS leak and a clipboard failure after about 24.9 days. Several tests used stubs rather than a running Qubes system.

3. Each page now identifies the patch status near the top, links to later evidence where available, and separates the original findings, test results and limitations. The change is documentation only.

4. Keeping the original results alongside the later review decisions lets readers see what was actually tested and why some patches changed.

5. I would check that the commit IDs, test counts and upstream status claims match their sources. In particular:
   - The qrexec page reports five existing failures but shows four failure names in the supplied extract.
   - The QubesDB status paragraph has an unclosed parenthesis around the second-pass evidence link.
   - Several pages say the raw logs are unavailable in the repository. Can readers independently verify the summarized results from the published material?

6. I would have skipped these sentences on a first read:
   - “All working trees were clean after the commit.”
   - “The patch has 71271 bytes and was made with `git format-patch -1`.”
   - “The secret regex scan found no matches.”
   - “The hunk header is updated to `+20241,20`, with the later hunk offsets and the diffstat to match.”
   - “The context line of 0011 changes from `}` to `g_clear_pointer(&tmp, g_free);`, and its header from `-20291` to `-20294`.”
   - “The hunk headers and the diffstat are updated (+3 lines).”
   - “Nothing was pushed.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no section titled “Testing and verification” in the supplied text. I would open the individual before-and-after results for the withdrawn patches and follow their second-pass links, since those are the cases where a passing first-round test could be most misleading.
