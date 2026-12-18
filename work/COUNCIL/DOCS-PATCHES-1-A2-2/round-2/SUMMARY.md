# Council DOCS-PATCHES-1-A2-2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut DOCS-PATCHES-1-A2-2.docs.patch: openai/gpt-6.3-astra | 50 cuts applied, 0 not found | - | - | 91 s |
| reader DOCS-PATCHES-1-A2-2.docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 56 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## DOCS-PATCHES-1-A2-2.docs.patch

Cut text: `/srv/lanes/council/DOCS-PATCHES-1-A2-2/round-2/cut-DOCS-PATCHES-1-A2-2.docs.patch` (50 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The first versions of three hardening patches, tested as described below, fix" WITH "The first versions of three hardening patches fix"
- REPLACE "Where these patches stand now" WITH "Patch status"
- REPLACE "The findings are from the first-pass source reports," WITH "First-pass source reports:"
- REPLACE "on the branch `fix/security-hardening`, by the author faycalbaklouti with the trailer" WITH "on `fix/security-hardening`, by faycalbaklouti with the trailer"
- REPLACE "so a counted NULL slot is no longer possible." WITH "so no NULL slot is counted."
- REPLACE "The restore code in dom0 passes only exact file names or VM directories, so it is compatible with this." WITH "This matches dom0's restore code, which passes only exact file names or VM directories."
- REPLACE "The patch also fixes a leak that LeakSanitizer flagged in the new harness: `cleanup_file()` didn't free its two paths made with `strdup`." WITH "LeakSanitizer caught a leak in the new harness: `cleanup_file()` now frees both paths allocated with `strdup`."
- REPLACE "The name of the temporary file goes through `shlex.quote()`." WITH "`shlex.quote()` quotes the temporary file name."
- REPLACE "and the resolved path is the one opened." WITH "and the resolved path is opened."
- REPLACE "One flaky test predates this work and was not touched." WITH "One existing flaky test is unchanged."
- REPLACE "For the targeted reproduction of F6, a temporary tree" WITH "To reproduce F6, a temporary tree"
- REPLACE "The new tests ran against the unpatched code." WITH "New tests on unpatched code:"
- REPLACE "The fix only guards the empty log, as specified." WITH "The fix only guards the empty log."
- DELETE "It is `qubes-gui-agent-linux.patch`."
- REPLACE "The first-pass patch for the GUI agent of Linux qubes hardens how the agent reads" WITH "The first-pass Linux GUI agent patch hardens how the agent reads"
- REPLACE "The cases that pass before the fix are positive controls, such as a well-formed property or a valid layout, and they pass in both runs." WITH "Positive controls, including a well-formed property and a valid layout, pass in both runs."
- REPLACE "Regression tests: none at runtime (see limitations). Before the fix: n/a. After the fix: n/a." WITH "No runtime regression tests before or after the fix (see Limits)."
- REPLACE "These are unit and regression tests with stubs for Xlib, vchan and QubesDB, built on the lab host. They were not run on the running Qubes OS 4.3.2 VM." WITH "The lab tests stubbed Xlib, vchan and QubesDB. They did not run on the Qubes OS 4.3.2 VM."
- REPLACE "The first version of the GUI daemon patch for dom0, tested here for findings F1 to F8, was withdrawn" WITH "The first GUI daemon patch for dom0 was withdrawn"
- REPLACE "The same buffer change was later sent as [qubes-gui-daemon#190](https://github.com/QubesOS/qubes-gui-daemon/pull/190), which is open." WITH "See [qubes-gui-daemon#190](https://github.com/QubesOS/qubes-gui-daemon/pull/190)."
- REPLACE "The same fix was later sent as [qubes-gui-daemon#191](https://github.com/QubesOS/qubes-gui-daemon/pull/191), which is open." WITH "See [qubes-gui-daemon#191](https://github.com/QubesOS/qubes-gui-daemon/pull/191)."
- REPLACE "The cork commands without a stream were later sent as [qubes-gui-daemon#200](https://github.com/QubesOS/qubes-gui-daemon/pull/200), which is open." WITH "Cork commands without a stream: [qubes-gui-daemon#200](https://github.com/QubesOS/qubes-gui-daemon/pull/200)."
- REPLACE "Tests that failed before the fix:" WITH "Failing tests before the fix:"
- REPLACE "This is intended, because the paste is the newer clipboard operation." WITH "The paste is the newer clipboard operation."
- REPLACE "The first-pass hardening patch for qrexec, the Qubes RPC system between qubes, was tested on 29 November 2026." WITH "The first-pass qrexec hardening patch was tested on 29 November 2026."
- REPLACE "was not changed in the second review pass on 30 November 2026, and it was not tested again in it." WITH "was neither changed nor retested in the second review pass on 30 November 2026."
- REPLACE "This fix and F7 were later sent together as [qubes-core-qrexec#256](https://github.com/QubesOS/qubes-core-qrexec/pull/256), which is open." WITH "See [qubes-core-qrexec#256](https://github.com/QubesOS/qubes-core-qrexec/pull/256)."
- REPLACE "The harness itself doesn't use `-Werror`, for two reasons." WITH "The harness omits `-Werror`:"
- REPLACE "Before the fix: the final tests, with the sources at main" WITH "Before the fix: final tests against main"
- REPLACE "The tests of 29 November 2026 covered the first versions of two hardening patches, for QubesDB and for the Linux utilities of qubes." WITH "The first QubesDB and qubes-linux-utils hardening patches were tested on 29 November 2026."
- REPLACE "QubesDB is the configuration database that dom0 shares with each qube, and `qubes-linux-utils` holds the partition table tool and the file copy code." WITH "QubesDB shares configuration between dom0 and each qube. `qubes-linux-utils` contains the partition table tool and file copy code."
- REPLACE "The rebuilt patch and its evidence are in the [second-pass evidence](../verification/adversarial-review/second-pass/patch-evidence/qubes-core-qubesdb/summary.md)." WITH "See the [rebuilt patch and second-pass evidence](../verification/adversarial-review/second-pass/patch-evidence/qubes-core-qubesdb/summary.md)."
- REPLACE "The harness builds with exit 0 before and after the fix. It has the same 7 existing `-Wextra` warnings, `sign-compare` and `unused-parameter`, in unchanged lines of `db-cmds.c`, so the fix adds no new warning:" WITH "Both harness builds exit 0 with the same 7 `-Wextra` warnings (`sign-compare` and `unused-parameter`) in unchanged lines of `db-cmds.c`:"
- REPLACE "The single warning comes only from the NDEBUG build of gptfixer: `valid_sector_size()` is used only inside `assert()`. The warning is the same in both runs. The unit-test build shows the same single warning for gpt-test-ndebug." WITH "Both runs and gpt-test-ndebug show one warning in the NDEBUG build: gptfixer uses `valid_sector_size()` only inside `assert()`."
- DELETE "They are for `split-gpg`, `split-gpg2` and `gpg-sign`."
- REPLACE "Unchanged in the second pass and not tested again in it." WITH "Neither changed nor retested in the second pass."
- REPLACE "The findings F1 to F8 are from the first-pass [source report]" WITH "F1 to F8 come from the first-pass [source report]"
- REPLACE "Baseline: the full suite at main, before the change" WITH "Baseline: full suite at main"
- REPLACE "Both runs skipped test_009_genkey_with_pinentry, a skip that predates this change." WITH "Both runs skipped the existing test_009_genkey_with_pinentry as before."
- DELETE "These were not changed:"
- REPLACE "The minor observations of the report were left unchanged:" WITH "Other minor observations from the report:"
- REPLACE "The first versions of three patches for the HVM stubdomain and its virtualization stack cover" WITH "The three first-pass patches cover"
- REPLACE "The same code, with the author line of an embedded patch header corrected" WITH "Only the author line in an embedded patch header changed"
- REPLACE "Logging happens only when `ret > 0`, and so does `insiz += ret`." WITH "Both logging and `insiz += ret` require `ret > 0`."
- REPLACE "Two hardening suggestions of the report were out of scope and were not done:" WITH "Two hardening suggestions remain out of scope:"
- REPLACE "The first versions of the hardening patches for the U2F proxy and the USB proxy fix findings F1 to F6 of the first-pass [source report]" WITH "The first-pass U2F and USB proxy hardening patches fix F1 to F6 of the [source report]"
- DELETE "They are for `qubes-app-u2f` and `qubes-app-linux-usb-proxy`."
- REPLACE "F7 was out of scope and is not addressed." WITH "F7 was out of scope."
- REPLACE "The tests are unit tests and script tests run on the lab host, not on a running Qubes OS system." WITH "Unit and script tests ran on the lab host, not on a running Qubes OS system."
- REPLACE "The remaining failures and skips predate the change and are unrelated to it:" WITH "The unrelated failures and skips predate the change:"

### Reader

1. This rewrites eight evidence pages for the first round of Qubes OS hardening patches. It explains which patches survived review, which were replaced or withdrawn, and what the original tests actually established.

2. Readers could mistake successful tests of an earlier patch for evidence that the current patch works. That matters particularly for the GUI daemon and core agent, whose original patches introduced clipboard and networking regressions.

3. It puts patch status near the top of each page, links to later reviews and upstream fixes, distinguishes lab tests from live Qubes tests, and folds longer test output. It also replaces many local report paths with repository links.

4. Readers need to know whether the results apply to the patch they can download before spending time examining individual tests. Keeping the original results preserves the evidence behind the earlier decisions.

5. I'd check four things before merging:
   - Does the November 30 `git am` log support the claim that patches still apply to **current** upstream on December 18?
   - Why does GUI agent finding 9h list seven regression cases but report eight passing tests?
   - Does the first QubesDB patch link point to the withdrawn version or its replacement?
   - Does the virtualization page describe the right kernel patch? Its status discusses netback and privcmd, but its test section covers pciback and the kernel updater.

6. I skimmed or would have skipped these sentences, particularly where they repeat across pages:

   - “All working trees were clean after the commit.”
   - “That repository was not modified.”
   - “The patch has 71271 bytes and was made with `git format-patch -1`.”
   - “The secret regex scan found no matches.”
   - “The patch was made with `git format-patch main..HEAD`: 63362 bytes, 13 files, +1177/-82.”
   - “The patch has 36894 bytes and the SHA-256 `89d6cc5ed95cbf80e4ef301ccf195fe64e56defea01f0c052319f361268c3516`.”
   - “QubesDB shares configuration between dom0 and each qube.”
   - “`qubes-linux-utils` contains the partition table tool and file copy code.”
   - “All work ran on the lab host.”
   - “The hunk headers and the diffstat are updated (+3 lines).”
   - “The context line of 0011 changes from `}` to `g_clear_pointer(&tmp, g_free);`, and its header from `-20291` to `-20294`.”
   - “Neither repository has C sources, so no gcc or ASan build applies.”
   - “After the fix: PASS.” (Repeated across findings.)
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no fold titled “Testing and verification.” I'd open the individual test folds where the results need explaining, especially the GUI agent test counts, and follow the second-pass evidence links before relying on any results for a replacement patch.
