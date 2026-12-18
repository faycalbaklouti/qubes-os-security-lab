# Round 2 responses (DOCS-PROOFS-02-A2, prose, author Claude Opus 5.5)

Critic: GPT 6.3 Astra (cut pass, 42 edits, and reader). Result: clean, the reader restated the lead. One cut pointed at a real error (35), and the reader raised two clarity points, so the text changed after this round, and round 3 reviews the final patch. Diff before round 2: 26 files, 1596 insertions, 643 deletions.

## Cuts

| # | Page | Cut | Answer |
|---|---|---|---|
| 1 | split-gpg2 43 | "This page tested its head of 12 December, ..." | Accepted. |
| 2 | split-gpg trusted-key | the two sentences on what the backend stores | Accepted, keeping "for signatures made with that key" instead of the ambiguous "its signatures". |
| 3 | split-ssh agent-filter | the order of the two client roles | Accepted. |
| 4 | split-ssh agent-filter | "Stock is upstream main at `b7082e9`." | Accepted; the lead explains `socat`. |
| 5 | split-ssh agent-filter | "Both log headers record them." | Accepted. |
| 6 | split-ssh agent-filter | the separate-bug sentence | Accepted. The critic's quote had a wrong link target (`..._split-ssh__3`); the page keeps the correct link to the option-file record. |
| 7 | split-ssh option files | the revision sentence | Accepted. |
| 8 | split-ssh option files | the regression-check intro | Accepted. |
| 9 | split-ssh option files | the repository-test sentence | Accepted. |
| 10 | usb-proxy 65, 65-rerun-l4 | delete "The code that this page tested is no longer upstream." | Rejected. It is the plain consequence that a reader arriving from an old link needs first; the revert date and hash after it only imply it. |
| 11 | usb-proxy 65-rerun-l4 | lead's first sentence | Accepted. |
| 12 | usb-proxy 65 | lead's first sentence | Accepted. |
| 13 | usb-proxy 65 | the case B sentence | Accepted. |
| 14 | malformed-interfaces | "All runs shared one dom0 boot" | Accepted. |
| 15 | usb-import port lock | lead's first sentence | Accepted, worded "When several USB devices are attached to a qube at once, some attaches can fail." (dom0 attaches the devices, not the qube). |
| 16 | yubikey | "The 4-line patch denies those cases. Valid setups still work." | Accepted. |
| 17 | yubikey | delete "The end of the log shows it." | Rejected. It tells the reader where the restored state is recorded, as the base page did with "(end of `run.log`)". |
| 18 | yubikey | "The dedicated PAM service contained:" | Accepted. |
| 19 | builder-archlinux 83 | "The comparison excludes local master keys." | Accepted. |
| 20 | builder-gentoo 15 | "The full `qubes-template-gentoo` image was not built." | Accepted. |
| 21 | builder-rpm 161 | delete "Both ran directly on Fedora 44 against Google's live repository." | Rejected. It is the reason why the full image build was not needed, which is the scope statement of the page. |
| 22 | builderv2 272 | drop "and the results below are those of the earlier head" | Accepted; the status paragraph names the tested head. |
| 23 | builderv2 272 | the regression sentences into one | Accepted. |
| 24 | builderv2 273 | "The test ran `make iso-templates-cache` on a local repository." | Accepted. |
| 25 | builderv2 copy-out | "Stock main at `12fc331b` and the patch gave the same result in one run each." | Accepted. |
| 26 | builderv2 host-git | "The result held with git 2.43.0" | Accepted. |
| 27 | builderv2 publish-state | the lead's first sentence, shorter | Accepted. |
| 28 | whonix 32 | "With the PR build, Whonix templates got `anon-timezone` ..." | Accepted. |
| 29 | whonix 32 | delete "The installed file hashes below show it." | Rejected. It is the evidence pointer for the correction of the build statement. |
| 30 | whonix 32 | "PR revisions:" | Accepted. |
| 31 | 10313 | "The client is a halted, non-disposable AppVM." | Accepted. |
| 32 | 10960 | "The test restarted `lightdm.service`." | Accepted. |
| 33 | 10960 | delete the PipeWire sentence in Environment | Accepted; Not covered says the same. |
| 34 | 540 | "With the PR, `rpm2archive -n` writes an uncompressed payload for `tar`." | Accepted. |
| 35 | 541 | delete "The first column counts ..." | The critic is right that the first column is Build: that was an error. Fixed instead of deleted, because the scope "all dom0 clients" is a fact of the base page: "The `CurrentState` column counts the `admin.vm.CurrentState` calls of all dom0 clients." |
| 36 | 541 | the after-window sentence | Accepted, worded "In the after window, no dom0 client called `admin.vm.CurrentState`, qui-domains and qvm-start-daemon included." ("that window" was ambiguous). |
| 37 | 542 | the skip-decision sentence | Accepted. |
| 38 | 543 | "The pull request was later rebased and the fix rewritten." | Accepted. |
| 39 | 543 | "That was wrong. This run used such a backup." | Accepted. |
| 40 | 544 | delete the sentence on `pacat-simple-vchan` in the second paragraph | Accepted; the lead says it since round 1. |
| 41 | 545 truncated | lead's first sentence | Rejected. "despite truncating the file" would say the restore cut the file; the backup lacked the chunk, and the restored file was short. |
| 42 | 545 truncated | delete "The truncated restores leave the same result behind with every version." | Rejected. "With every version" is the claim; the next sentences give the sizes and the commit's effect. |

## Reader

- Answer 5, usb-proxy 65: the two pages called the same kernel gadget a "virtual stick" and "a real USB mass-storage device". Fixed on the 65 page: "a mass-storage device that the kernel's `dummy_hcd` and a configfs gadget create in the backend. No physical USB hardware was used." The rerun page already says virtual and lists a physical device under Not covered.
- Answer 5, builderv2 copy-out: 0 failures and 11 failures in the same image came from different selections. Fixed from the log: `ci-pytest.log` ends "227 passed, 6 skipped, 11 deselected", and the later run of all CI targets ran those 11 tests, which failed on `main` and with the patch because the container lacks docker and the qvm tools.
- Answer 5, the security-only sentence: kept. It is the reason no pull request exists for that fix, and it is dated. The user's decision of 14 December is still in force in this lane's brief.
- Answer 6: the repeated sentences stay on their own pages, which are read one at a time.
- Answer 7: as in round 1, the pages are the test records, so they carry no "Testing and verification" fold.
