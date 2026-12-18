# Council DOCS-PATCHES-1-A2-2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut DOCS-PATCHES-1-A2-2.docs.patch: openai/gpt-6.3-astra | 33 cuts applied, 0 not found | - | - | 107 s |
| reader DOCS-PATCHES-1-A2-2.docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 65 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## DOCS-PATCHES-1-A2-2.docs.patch

Cut text: `/srv/lanes/council/DOCS-PATCHES-1-A2-2/round-1/cut-DOCS-PATCHES-1-A2-2.docs.patch` (33 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This page records how the first versions of three hardening patches were tested. They fix" WITH "The three hardening patches fix"
- REPLACE "Two of the three were changed in the second review pass on 30 November 2026, so most results below are for versions that are no longer in this folder." WITH "The second review on 30 November 2026 changed two patches, so most results cover versions no longer in this folder."
- REPLACE "Unchanged in the second pass and not tested again in it." WITH "Neither changed nor retested in the second pass."
- DELETE "These were not changed:"
- REPLACE "This page records how the first-pass defensive fixes for the GUI agent of Linux qubes were tested. They are in `qubes-gui-agent-linux.patch`, and they harden how the GUI agent in a qube reads window properties, clipboard data, QubesDB values and PulseAudio commands." WITH "`qubes-gui-agent-linux.patch` hardens how the GUI agent in Linux qubes reads window properties, clipboard data, QubesDB values and PulseAudio commands."
- REPLACE "was not changed in the second review pass on 30 November 2026, and it was not tested again in it." WITH "was neither changed nor retested in the second review on 30 November 2026."
- REPLACE "The host was the lab host with the Ubuntu cloud kernel 7.0.0-1018, x86_64, with" WITH "The lab host ran the Ubuntu cloud kernel 7.0.0-1018 on x86_64, with"
- DELETE "Every other case is the same in both runs."
- REPLACE "The cases that pass before the fix are positive controls, such as a well-formed property or a valid layout. They pass both before and after." WITH "The positive controls, including a well-formed property and a valid layout, pass in both runs."
- REPLACE "This page records how the first version of the GUI daemon patch for dom0 was tested, for findings F1 to F8. That version was withdrawn in the second review pass on 30 November 2026:" WITH "The first GUI daemon patch for dom0 was withdrawn in the second review on 30 November 2026:"
- REPLACE "The repaired patch has 15 commits, and its own evidence is in the" WITH "The repaired patch has 15 commits. See the"
- REPLACE "before the fix, 9 passed. After it, 9 passed." WITH "9 passed in both runs."
- REPLACE "`py_compile` of `icon-receiver` is clean, and `git status` is clean after the run after the fix." WITH "`icon-receiver` passes `py_compile`, and `git status` is clean after the patched run."
- REPLACE "This page records how the first-pass hardening patch for qrexec, the Qubes inter-qube RPC system, was tested on 29 November 2026. The patch fixes nine findings in the policy tools, the daemon in dom0 and the agent in qubes." WITH "The qrexec hardening patch tested on 29 November 2026 fixes nine findings in the policy tools, the dom0 daemon and the agent in qubes."
- DELETE "See F3 for its pull request."
- REPLACE "The run on the fixed tree has 0 sanitizer reports. It adds 7 passing tests and has the same 5 failures as `main`:" WITH "The patched run had 0 sanitizer reports, 7 more passing tests and the same 5 failures as `main`:"
- REPLACE "This page records how the first versions of two hardening patches were tested on 29 November 2026. One is for QubesDB, the configuration database that dom0 shares with each qube, and one is for `qubes-linux-utils`, which holds the partition table tool and the file copy code of qubes." WITH "The tests on 29 November 2026 covered two hardening patches: one for QubesDB, the configuration database dom0 shares with each qube, and one for the partition table tool and file copy code in `qubes-linux-utils`."
- REPLACE "was not changed in the second pass, and it was not tested again in it." WITH "was neither changed nor retested in the second pass."
- REPLACE "Its limits were shared between the writes of a qube and the writes of dom0 itself" WITH "Its limits applied jointly to writes from a qube and dom0"
- REPLACE "It is the same before and after the fix, so the fix adds no new warning." WITH "The warning is the same in both runs."
- REPLACE "This page records how the first versions of three hardening patches for the Split GPG tools were tested. They fix findings F1 to F8 in `split-gpg`, `split-gpg2` and `gpg-sign`, the services that let a qube use keys kept in another qube." WITH "The three hardening patches fix findings F1 to F8 in services that let a qube use keys kept in another qube."
- REPLACE "The host was the lab host, with" WITH "The lab host used"
- REPLACE "The build and the test build after the fix have 0 warnings." WITH "Both builds had 0 warnings after the fix."
- REPLACE "test_009_genkey_with_pinentry is skipped in both the baseline and the run after the fix. The skip predates this change. The run after the fix has 0 warnings." WITH "Both runs skipped test_009_genkey_with_pinentry. The patched run had 0 warnings."
- REPLACE "This page records how the first versions of three patches for the HVM stubdomain and its virtualization stack were tested. They are for" WITH "The three patches for the HVM stubdomain and its virtualization stack cover"
- DELETE "The fixes:"
- REPLACE "For the runs before the fix, the committed tests were copied into a `git worktree` of unmodified `main` and run there." WITH "The baseline ran the committed tests copied into a `git worktree` of unmodified `main`."
- REPLACE "The extra hardening that the report suggested was not part of this task and was not done:" WITH "Two hardening suggestions from the report were out of scope:"
- REPLACE "These changes are in build-time patch queues and in the stubdomain rootfs, and they were verified on source trees and harnesses as described above." WITH "The changes cover build-time patch queues and the stubdomain rootfs."
- REPLACE "This page records how the first versions of the hardening patches for the U2F proxy and the USB proxy were tested. They are for `qubes-app-u2f` and `qubes-app-linux-usb-proxy`. They fix findings F1 to F6 of the first-pass" WITH "The hardening patches for `qubes-app-u2f` and `qubes-app-linux-usb-proxy` fix findings F1 to F6 of the first-pass"
- REPLACE "were not changed in the second review pass on 30 November 2026, and they were not tested again in it." WITH "were neither changed nor retested in the second review on 30 November 2026."
- REPLACE "The other results are the same before and after the change and are unrelated to it:" WITH "The remaining failures and skips predate the change and are unrelated to it:"
- REPLACE "A pip build of `libvirt-python` was not possible, because the libvirt development headers are missing." WITH "Missing libvirt development headers prevented a pip build of `libvirt-python`."

### Reader

1. This rewrites eight pages documenting the first round of tests for Qubes OS hardening patches. It explains which patches were subsequently withdrawn, rebuilt or left unchanged, and which fixes have since reached upstream.

2. Readers looking for evidence that the patches currently in the repository work can mistake results from earlier versions for tests of the current ones. Some of those earlier versions introduced regressions, including a DNS leak and a clipboard failure after about 25 days.

3. The change puts patch status and test limitations near the top of each page, links to later evidence and upstream work, and reorganizes findings and test output. It changes the documentation, not the patches or their tests.

4. The original results remain useful as a historical record, but readers need to know which version they describe before relying on them. The status sections make that distinction without discarding the original evidence.

5. I would check that the linked evidence and pull requests correspond to the stated fixes, and that the November `git am` checks still support claims about “current upstream.” I would also reconcile the GUI agent’s seven icon test cases with its eight passes, check the Split GPG introduction against the signer test’s stub GPG, and inspect the rendered finding paragraphs for missing sentence breaks between test names and results.

6. I would have skipped these sentences, including their repetitions across pages:

   - “All working trees were clean after the commit.”
   - “That repository was not modified.”
   - “The patch has 71271 bytes and was made with `git format-patch -1`.”
   - “The secret regex scan found no matches.”
   - “The fix diff was then applied again, and its sha256 matched the one taken before the revert.”
   - “The hunk header is updated to `+20241,20`, with the later hunk offsets and the diffstat to match.”
   - “The context line of 0011 changes from `}` to `g_clear_pointer(&tmp, g_free);`, and its header from `-20291` to `-20294`.”
   - “The hunk headers and the diffstat are updated (+3 lines).”
   - “The new tests ran against the unpatched code.”
   - “The runs used the committed trees.”
   - “After the fix: PASS.”

7. There is no section called “Testing and verification” in the supplied text. I would open the individual before-and-after sections for a finding I was reviewing, but I would follow the second-pass evidence first for any patch that was replaced.
