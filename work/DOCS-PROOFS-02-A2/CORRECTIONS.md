# Facts corrected or added on the 26 pages, with sources

Sources: `docs/submissions.md` of the tracker (list as of 2026-12-17 22:01 UTC); the GitHub snapshot of our open items (taken 2026-12-17 23:22 UTC); upstream git in the lab's clones under /srv/qubes-lab/repos; the judge-queue done/ and held/ notes; the newer proof folders in the tracker at the base commit.

| Page | Change | Source |
|---|---|---|
| split-gpg2 43 | PR revised after the 12 Dec run (head now ec918f16); its description links `..._43-revision` | snapshot of qubes-app-linux-split-gpg2#43 |
| split-gpg trusted-key | Fix sent as qubes-app-linux-split-gpg#125, opened 2026-12-17 22:21 UTC; unlike the tested patch it leaves gpg-client-wrapper unchanged, so sops encryption through the wrapper fails with "Forbidden option: --trusted-key" | snapshot of #125; `..._disallow-trusted-key/README.md`; the tested patch file (wrapper maps --trusted-key to --always-trust) |
| split-gpg trusted-key | The old awk self-check was replaced in WORKAROUNDS.md on 12 Dec; the pointer to a non-public lane summary was dropped | tracker commit 3dfde26c |
| split-ssh agent-filter | `comment.md` is not in the folder; the comment was posted on qubes-issues#1962 on 12 Dec (issuecomment-7649654888) | ops/completion-2026-12-12/ACTIONS.md line 33; docs/audit-completion-and-submission-manifest-2026-12-11.md line 365 |
| split-ssh agent-filter | `../side-findings/selinux-ssh-add-option.log` does not exist; the side bug is qubes-issues#11396 with its own record | tracker tree at the base commit |
| split-ssh agent-filter, host-git, publish-state | The logs don't record the KSM state; the page says so | the logs (no ksm line) |
| split-ssh option files | The page tested the first version (a6f5411); after DemiMarie's review of 14 Dec the PR treats an existing but unreadable option file as an error; current record `..._3-r3` | snapshot of qubes-app-linux-split-ssh#3 (comments 14 and 16 Dec) |
| split-ssh option files | The `build/` folder the page listed is not in the published record | folder listing |
| usb-proxy 65, 65-rerun-l4 | main reverted fbe494a as 9d4e53d on 15 Dec; #65 now restores it with fixes; current record `..._65-review-17dec`; qubes-issues#11379 closed when checked on 17 Dec | `..._65-cache-review/README.md`; snapshot of #65; submissions.md (Closed) |
| malformed-interfaces 11339 | Fix sent as qubes-app-linux-usb-proxy#66, opened 2026-12-12; later split into fix and test commits with the same final tree | snapshot of #66 (createdAt, body links this page); `..._66-commit-split/README.md` |
| usb-import port lock 11120 | No PR; held under the 14 Dec rule that non-security fixes stay in the tracker | JUDGE-QUEUE held/IF4-usb-proxy-port-lock-11120-spaced.md |
| usb-import port lock 11120 | The patch's integration test test_012_assign_multiple was not run (CI log ran only the 15 TC_30 unit tests) | the patch file; ci-unit-rpmbuild.log |
| yubikey | Fix sent as qubes-app-yubikey#25, opened 2026-12-12, which links this page | snapshot of #25 |
| builder-archlinux 83 | The PR head changes the same lines as pr83-final.patch; security grounds added from the #11350 record; the page's own model paragraph, which the pipeline table repeats, was dropped (the 12 Dec live-check models are on the #11350 record) | snapshot diff of #83 compared with pr83-final.patch; `QubesOS__qubes-issues__11350/README.md` line 96 |
| builder-gentoo 15 | The page tested head 5c2610a7; the PR now uses sqv and needs qubes-builderv2#277; current record `..._15-sqv` | snapshot of #15 (title, comments of 14, 16 and 17 Dec) and #277 |
| builder-rpm 161 | Merged on 14 Dec 2026; the tested commit 5c45ce33 is on main | submissions.md (Merged); `git branch -r --contains` in the lab clone |
| builderv2 272 | The page tested head 55773257; the revision refuses names that contain "/" or equal ".."; a buildinfo listing a package that copy-out skipped signs as on main; current record `..._272-r3` | `..._272-r3/README.md` |
| builderv2 273 | Closed without merging on 16 Dec; superseded by 4a983213 ("installer: verify templates cache signatures", "Supersedes QubesOS/qubes-builderv2#273", "Closes QubesOS/qubes-issues#11391"), merged through #275 on 16 Dec | submissions.md (Closed); lab clone: merge 6a831c21 and commit 4a983213 (the predecessor's notes named a wrong hash, b462830d) |
| builderv2 copy-out | Sent as qubes-builderv2#274 on 12 Dec with this page as proof; closed 16 Dec; superseded by #276 (merge a2cc57b2, "Supersedes https://github.com/QubesOS/qubes-builderv2/pull/274"); a later lead about #274 was refuted | JUDGE-QUEUE done/EXP-U13-ver-builderv2-copy-out-isolation-pr.md; lab clone; `..._copy-out-staging-symlinks/README.md` |
| builderv2 publish-state | No PR; held | JUDGE-QUEUE held/EXP-U13-ver-builderv2-publish-fixes-pr.json |
| whonix 32 | The RPMs carry the 4.3.7 add-on code without and with the PR's change, not builds of cc2b3689 and 94a3dc3d; the PR now links `..._32-v3` | `..._32-v3/README.md` (file hashes); the page's own hash table; snapshot of #32 |
| core-admin-client 10313, 10960 | No PR; held under the 14 Dec rule | JUDGE-QUEUE held/IF8-qubes-core-admin-client-10313-spaced.md and -10960-spaced.md |
| core-admin-client 540 | Merged on 15 Dec 2026; acd747bd is on main; stale quoted PR title dropped | lab clone: merge 1d5b0d3a "Merge remote-tracking branch 'origin/pr/540'" |
| core-admin-client 541 | The PR was revised (keeps a power state already in the cache); current record `..._541-r4`; stale quoted title dropped | snapshot of #541; `..._541-r4/README.md` |
| core-admin-client 542 | Closed without merging on 15 Dec; Marek Marczykowski-Górecki fixed the same five calls on main on 14 Dec in 38dc70db | submissions.md (Closed); lab clone `git show 38dc70db` |
| core-admin-client 543 | The page tested 8df821b6; the fix was written again (record `..._543-rework`); the "Not covered" line about a backup whose qubes.xml carries the tag was wrong and is replaced | `..._543-rework/README.md` (its last paragraph says so) |
| core-admin-client 544 | The PR was rebased and split; its fix is byte-identical to the tested commit | `..._544-rework/README.md` |
| core-admin-client 545 truncated | The PR was narrowed to one fix (record `..._545-rework`, which lists a failing volume import inside _handle_volume_data() as still only logged); the note "the W1508 messages are what #542 fixes" now says #542 was closed and main fixed them in 38dc70db | `..._545-rework/README.md`; lab clone |
| all pages | Test models from RESUBMIT-ATTRIB/attribution-v1.json and lane records (IF4: Gemini 4 Carbon); "not recorded" where no record names one | lab host records |
