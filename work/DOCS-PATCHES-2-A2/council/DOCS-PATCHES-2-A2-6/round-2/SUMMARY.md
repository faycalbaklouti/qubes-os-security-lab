# Council DOCS-PATCHES-2-A2-6, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut patches__verified__post-saturation__p4-gui-x11__README.md: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 42 s |
| reader patches__verified__post-saturation__p4-gui-x11__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 42 s |
| cut patches__verified__post-saturation__p5-ipc-userspace__README.md: openai/gpt-6.3-astra | 23 cuts applied, 0 not found | - | - | 42 s |
| reader patches__verified__post-saturation__p5-ipc-userspace__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 46 s |
| cut patches__verified__post-saturation__p6-qubesd-net-whonix__README.md: openai/gpt-6.3-astra | 24 cuts applied, 0 not found | - | - | 60 s |
| reader patches__verified__post-saturation__p6-qubesd-net-whonix__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |
| cut patches__verified__post-saturation__pass2-unified__README.md: openai/gpt-6.3-astra | 22 cuts applied, 0 not found | - | - | 52 s |
| reader patches__verified__post-saturation__pass2-unified__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## patches__verified__post-saturation__p4-gui-x11__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-6/round-2/cut-patches__verified__post-saturation__p4-gui-x11__README.md` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Commit 1/2 stops a qube from setting override-redirect on its own window *inside* a window-manager frame." WITH "Commit 1/2 prevents a qube from setting override-redirect on its own framed window."
- REPLACE "It also makes qubes-guid withdraw a minimized window when the qube unmaps it." WITH "It also makes qubes-guid withdraw minimized windows when the qube unmaps them."
- DELETE "Version 4.3.21 already includes commit 1/2's fix."
- REPLACE "The run was lab-assisted: a test program replaced the qube's GUI agent, and `qubes-guid` was started by hand." WITH "The lab-assisted run used a test program in place of the qube's GUI agent and started `qubes-guid` by hand."
- DELETE "After this trace both reviews voted to move `P4-01` (commit 1/2) to the threat-model folder as `08-MEDIUM` and to keep `P4-02` (commit 2/2) in `47-MEDIUM`."
- REPLACE "The files didn't change." WITH "Trace 42 changed no files."
- REPLACE "The six files were replaced on 8 December 2026 to address `F1` from round 1 of the first code review." WITH "The 8 December 2026 revision of all six files fixes `F1` from round 1 of the first code review."
- REPLACE "Commit 1/2 of all six files now unmaps the window, clears the flag and maps it again." WITH "Commit 1/2 now unmaps the window, clears the flag and remaps it."
- REPLACE "The six files carry byte-identical `+`/`-` lines, and the bases in the Files table are unchanged." WITH "All six files have identical `+`/`-` lines and retain the bases listed below."
- REPLACE "Two of the seven verified prerequisites no longer apply on the new heads. The two verified-stack files therefore require the tested base." WITH "The two verified-stack files require the tested base because two of the seven prerequisites no longer apply on the new heads."
- DELETE "; not today's head, see above"
- DELETE "; not today's head"
- REPLACE "Check the map state first (cross-signoff fix 1)." WITH "Check the map state first (fix 1)."
- REPLACE "A window already" WITH "A window already"

### Reader

1. This documents two fixes for the Qubes GUI daemon. One protects the visual cues that identify a window's qube; the other prevents a desktop configuration mismatch from closing all that qube's windows. The first fix has merged upstream, and the second is still under review.

2. A compromised qube can hide its own name and three sides of its coloured frame, making it harder for users to identify the window's origin. Minimized windows can also remain framed after withdrawal, preventing later popups. Separately, a dom0 X client can cause a work-area mismatch that closes all windows belonging to a qube. No security impact was demonstrated for that mismatch.

3. The first commit prevents a framed window from becoming override-redirect, handles withdrawal of minimized windows, and corrects how the daemon tracks pending map requests. The second keeps the daemon running when the desktop number and available work-area entries disagree.

4. Changing override-redirect while a window is mapped can leave it without either frame. Unmapping it first avoids that state. Tracking map notifications from the attribute query onward also accounts for the window manager mapping the window before the daemon does. The reason for the particular implementation of the second fix is not stated.

5. I'd check whether the six published patches still correspond to the merged security fix and the open crash fix. Does the revised series have a live test of the work-area mismatch against an unmodified stock package? Trace 42 establishes the security result, but the live evidence cited for the crash uses an earlier revision and a patched baseline. I'd also ask whether the instructions for `>= v4.3.20` should exclude versions that already contain the first fix.

6. I would have skipped these sentences:

   - “Trace 42 changed no files.”
   - “The commit also takes the optional `F2` (the `attr_serial` threshold on the normal path of `handle_map()`) and `F4` (two comments back on their functions), and its message is reworded for `F3`.”
   - “Commit 2/2 is unchanged (same `git patch-id`).”
   - “The first review gave all six files code PASS in round 2; the second passed `6/6`.”
   - “Upstream `qubes-gui-daemon` changed after the freshness check at 13:14 UTC on 5 December 2026.”
   - “Upstream `qubes-gui-daemon` moved on both branches; every other repository of this stage was unchanged at 19:03, 19:40 and 20:28 UTC.”
   - “Added in the close-out of 5 December 2026.”
   - “That is the same text as in the verified-stack files on the tested base.”
   - “The script stops on any other conflict shape; there was none.”
   - “Same 16 hunks in the same functions.”
   - “Two hostile code reviews from different model families passed the 6 revised files (6–8 December 2026; lab-assisted, not live).”

7. There is no collapsed “Testing and verification” section. The test results are already visible. I'd open one if it collected the decisive before-and-after results for the revised patches and identified which tests ran live. I wouldn't open “Review records” unless I needed to resolve a specific discrepancy.

## patches__verified__post-saturation__p5-ipc-userspace__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-6/round-2/cut-patches__verified__post-saturation__p5-ipc-userspace__README.md` (23 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The patches cover eight Qubes OS userspace repositories. Three fixes address operational, integrity or resource bugs." WITH "Three fixes across eight Qubes OS userspace repositories address operational, integrity or resource bugs."
- REPLACE "reports a false attach success" WITH "falsely reports a successful attach"
- REPLACE "of heap per directory that an untrusted sender creates" WITH "of heap per directory created by an untrusted sender"
- REPLACE "Both reviews placed every item outside the Qubes security bulletin bar" WITH "Both reviewers found that no item met the Qubes security bulletin criteria"
- REPLACE "These files contain the P5 inter-VM and IPC fuzzing fixes accepted by both reviewers" WITH "Both reviewers accepted these P5 inter-VM and IPC fuzzing fixes"
- REPLACE "The P5 files used a placeholder identity, and `verify-fable-p5` asked for one identity." WITH "`verify-fable-p5` requested a single author identity to replace P5's placeholder."
- REPLACE "and leaves `close(safe_dirfd)` unchanged" WITH "without changing `close(safe_dirfd)`"
- DELETE "Deliberate differences from the reviewers' files: "
- REPLACE "a function that does not exist on `release4.3`" WITH "which is absent from `release4.3`"
- REPLACE "Content is identical to the verify-carbon-p5 files (tree-identical on both branches), split by concern;" WITH "Both branches match the verify-carbon-p5 trees, split by concern;"
- REPLACE "the log message quotes (`'%s'`) that P5 had removed are kept." WITH "the patch retains the log quotes (`'%s'`) P5 removed."
- REPLACE "The agent socket tests run commands through PAM, so the repository's own" WITH "The agent socket tests use PAM, so the repository's"
- REPLACE "so it is caused by the test environment, not by any patch." WITH "so the test environment caused the failure."
- REPLACE "a request that cannot be parsed is wrapped for the protocol it was parsed for" WITH "a malformed request is wrapped for its original protocol"
- REPLACE "because a slow user touch must still be delivered" WITH "to avoid losing slow touches"
- REPLACE "The two right-hand" WITH "The last two"
- REPLACE "This patch adds none." WITH "No new warnings."
- REPLACE "The non-Linux-only block did not compile" WITH "The non-Linux block did not compile"
- REPLACE "Qubes ships only Linux builds, which exclude this code." WITH "Qubes ships only Linux builds, excluding this code."
- REPLACE "the test below" WITH "the test"
- REPLACE "checks that negative bits are still rejected." WITH "confirms negative bits are rejected."
- REPLACE "adds one commit on top of `s6` `release4.3` with the exact same fix." WITH "applies the same fix in one commit atop `s6` `release4.3`."
- REPLACE "This stage used no dom0 access and did not check live Qubes package freshness." WITH "This stage neither accessed dom0 nor checked live Qubes package freshness."

### Reader

1. This is a collection of Qubes OS userspace patches covering USB device handling, file transfers, qrexec policy evaluation and several smaller fixes. The README explains which patches to apply on each branch, their prerequisites and what the tests showed.

2. A USB device can remain attached even though the frontend reports a successful detach. An attach can also report success when it failed. Users receiving files can lose up to 16 KiB of memory per directory until the unpacker exits. Stale disposable template rules can break qrexec policy evaluation, and the policy layer can approve an invalid default disposable template that qubesd subsequently rejects. No security impact was demonstrated.

3. The patches preserve USB status errors, reject empty bus IDs, free the unpacker's directory path allocation and handle missing or invalid disposable templates in the policy layer. The remaining patches address malformed input, build failures and test coverage across the other components.

4. The USB fix preserves the original command's exit status because shell negation discards it. The unpacker frees an allocation it no longer needs. The policy fix makes implicit disposable targets follow the same checks as explicit ones. The U2F patch deliberately omits a timeout change because it caused valid slow touches to be lost.

5. I'd check the following before merging:
   - Why does the introduction say eight repositories when the application table and component sections cover seven?
   - Which five repositories lack a `release4.3` branch? The explanation names three that build from `main` and one that has a `release4.3` branch.
   - Does “`main` already correct” mean upstream `main` or the previously patched stack?
   - Which patches were actually verified on 5 December, given that the USB rebase dates from 9 December? Why does the replay report `14/14` checksums while the final section reports `15/15`?
   - Does the failing qrexec test also fail on unmodified `release4.3`? Reproducing it on upstream `main` alone doesn't establish that the container caused it.
   - Have the USB and disposable policy fixes been exercised on a live Qubes system? The stated evidence stops short of that.

6. I would have skimmed or skipped these sentences:

   > Both reviewers accepted these P5 inter-VM and IPC fuzzing fixes ([`verify-fable-p5.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-fable-p5.md), [`verify-carbon-p5.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-carbon-p5.md), and the round-3 sign-off in [`cross-signoff-rounds-1-2-3.md`](../../../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md)), plus one LeakSanitizer fix from `verify-fable-p5`.

   > Every commit is authored `faycalbaklouti <faycalbaklouti@users.noreply.github.com>` and keeps `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`.

   > `verify-fable-p5` requested a single author identity to replace P5's placeholder.

   > Commits 1/3 and 2/3 are otherwise the carbon content (tree-identical on `main`), split by concern.

   > Both branches match the verify-carbon-p5 trees, split by concern; the patch retains the log quotes (`'%s'`) P5 removed.

   > Standalone per verify-fable-p5.

   > Tree-identical to the verify-carbon-p5 file, split by concern.

7. There is no collapsed “Testing and verification” section. I'd open one if it contained the test scope and limitations, particularly the distinction between simulated and live tests. As written, I had to reach the end of the page to learn that none of the tests ran on a live Qubes dom0.

## patches__verified__post-saturation__p6-qubesd-net-whonix__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-6/round-2/cut-patches__verified__post-saturation__p6-qubesd-net-whonix__README.md` (24 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "# `qubesd`, net qube firewall and Whonix: preloaded disposables, IPv6-off rules, DNS after a server change, and Whonix hardening (`p6-qubesd-net-whonix`)" WITH "# `qubesd`, net qube firewall and Whonix fixes (`p6-qubesd-net-whonix`)"
- REPLACE "Preloaded disposables can keep an old firewall or old tags after the template changes." WITH "Preloaded disposables can keep outdated firewall rules or tags after a template change."
- REPLACE "A net qube or VPN qube can keep sending one DNS flow to the old resolver after its DNS servers change." WITH "After a DNS server change, a net or VPN qube can keep sending one DNS flow to the old resolver."
- REPLACE "`P6-2`: preloaded disposables of a template whose firewall, tags or expiring rules changed;" WITH "`P6-2`: stale preloaded disposables after firewall changes, tag changes or rule expiry;"
- REPLACE "`P6-2`, and from `P6-3` only the removal and import fixes: on `release4.3` nothing can cancel a start." WITH "`P6-2` and only the removal and import fixes from `P6-3`. Starts cannot be cancelled on `release4.3`."
- REPLACE "All 6 files apply cleanly with `git am --whitespace=error` on top of the" WITH "All 6 files apply cleanly with `git am --whitespace=error` atop the"
- REPLACE "## Where they were sent" WITH "## Upstream status"
- REPLACE "State on 17 December 2026, from" WITH "As of 17 December 2026, per"
- REPLACE "`P6-1` (`devices_denied` `mode != 'manual'`) was dropped." WITH "`P6-1` (`devices_denied` `mode != 'manual'`)."
- REPLACE "`P6-5b` (`qubes-nmhook` on `down`, `reapply` and `dns-change`) was dropped." WITH "`P6-5b` (`qubes-nmhook` on `down`, `reapply` and `dns-change`)."
- REPLACE "`P6-8` (`[...]` brackets around IPv6 in `anon-ws-disable-stacked-tor`) was dropped." WITH "`P6-8` (`[...]` around IPv6 in `anon-ws-disable-stacked-tor`)."
- REPLACE "The cancellation hunks for `cancel_start()` / `QubesVM.start()` on `qubes-core-admin` `release4.3` were dropped." WITH "`qubes-core-admin` `release4.3`: cancellation hunks for `cancel_start()` / `QubesVM.start()`."
- REPLACE "`cancel_start()` does not exist on `release4.3`, and `qubes-core-admin-r43.patch` contains zero `qubes/vm/qubesvm.py` changes." WITH "`release4.3` lacks `cancel_start()`. `qubes-core-admin-r43.patch` makes zero changes to `qubes/vm/qubesvm.py`."
- REPLACE "for both the tightening case and the expiry case." WITH "both after tightening and after expiry."
- REPLACE "The stock 4.3.53 test omitted one `firewall.py` hunk for `_on_expire_timer()`, which only `11319` adds." WITH "The stock 4.3.53 test omitted one `firewall.py` hunk because only `11319` adds `_on_expire_timer()`."
- REPLACE "All three requests after the fix were cold starts (about 41–43 s)." WITH "All three post-fix requests were cold starts (about 41–43 s)."
- REPLACE "The placement review's unit test (not live) showed that on stock 4.3.53 with commit 1 alone, once a temporary template rule expires, every newly preloaded disposable is immediately judged outdated, so preloading stops working for that template until its rules are saved again or `qubesd` restarts." WITH "In the placement review's unit test (not live) on stock 4.3.53 with commit 1 alone, a temporary template rule expired. Every newly preloaded disposable was immediately deemed outdated. Preloading stopped for that template until its rules were saved again or `qubesd` restarted."
- REPLACE "The review's proposed three-line change to `Firewall.clone()`, which skips already expired rules, is **not** part of this patch and has had no second review or live test." WITH "The review's proposed three-line `Firewall.clone()` change to skip already expired rules is **not** in this patch. It has had no second review or live test."
- REPLACE "`qubes-core-admin-main.patch` here was rebased: only commit 2/4 changed, and it keeps the xenstore call where upstream now has it." WITH "Rebasing `qubes-core-admin-main.patch` changed only commit 2/4, preserving upstream's new xenstore call location."
- REPLACE "Only two context blocks in `qubes/firewall.py` changed, with no code change, and it passed again (round 4 of that review, and Round 6 of the cross-signoff)." WITH "Only two context blocks in `qubes/firewall.py` changed. The code was unchanged and passed again (review round 4 and cross-signoff Round 6)."
- REPLACE "Upstream `main` has since moved to `73933dd1f5`" WITH "Upstream `main` then moved to `73933dd1f5`"
- REPLACE "In the rebase of 8 December, commit 2/4 (`notify_failed_startup()`) keeps upstream's new ASCII escaping of the failure reason." WITH "The 8 December rebase of commit 2/4 (`notify_failed_startup()`) preserves upstream's ASCII escaping of the failure reason."
- REPLACE "A non-blocking note from the review: the unchanged `pass2-unified/qubes-core-admin-main.patch` adds `qubes/tests/test_security_hardening.py` without a `%files` line in `rpm_spec/core-dom0.spec.in`, which matters if you build an RPM." WITH "Non-blocking RPM build note: the unchanged `pass2-unified/qubes-core-admin-main.patch` adds `qubes/tests/test_security_hardening.py` without a `%files` line in `rpm_spec/core-dom0.spec.in`."
- REPLACE "See `SHA256SUMS.txt` (`sha256sum -c SHA256SUMS.txt`)." WITH "Run `sha256sum -c SHA256SUMS.txt`."

### Reader

1. This is a guide to six patch files for Qubes and Whonix, covering stale firewall policy, DNS routing, qube startup and Tor isolation. It lists the required patch stacks, upstream submissions, rejected fixes and limits of the live testing.

2. Users of preloaded disposables can get outdated firewall rules or tags, even after a rule expires. Qubes configured with IPv6 off never load the corresponding firewall rules. Net and VPN qubes can keep sending an existing DNS flow to the previous resolver. Workstations sharing `sys-whonix` with certain optional profiles can see each other's onion-service events. The non-default `timesync-fail-closed` mode also permits a Tor bypass over loopback. The user-visible consequences of the `qubesd` bugs aren't stated.

3. The patches prevent reuse of stale disposables, fix startup cleanup and volume handling, load the IPv6-off rules, and correct DNS routing after resolver changes. They also tighten `onion-grater` filtering and Whonix firewall rules. The `release4.3` patch omits startup cancellation because that branch lacks the feature.

4. The text explains why the disposable fix needs `11319`: without it, expiring a temporary rule can stop preloading altogether. It also explains why several proposed changes were dropped, particularly the NetworkManager hook that could send VPN DNS traffic to the ISP. The reasoning behind most of the other individual fixes isn't stated.

5. I'd check whether the exact published disposable patch stack passes a live test, including reuse of an unchanged disposable and saving an already expired rule. The live test used an adapted patch, and every post-fix request was a cold start. I'd also check the evidence for the other five files and whether the missing RPM `%files` entry prevents packaging the full stack.

6. I would have skimmed these sentences:

   - “Both placement reviews after Trace 41 keep `P6-2` in folder `02`.”
   - “Every commit keeps `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`.”
   - “Upstream `qubes-core-admin` `main` moved to `da440b65e2`, which contains pull request `#992` (merged as `99478535f5`; it moved the call that writes a qube's xenstore entries) and pull request `#979` (it removed `has_firewall()` and `import os` from `qubes/vm/mix/net.py`).”
   - “Round 3 of the P7 review passed this file, with no new unit-test failure at any of the 17 commits.”
   - “On 7 December 2026 the file was refreshed for the lint-cleaned `11319`.”
   - “Only two context blocks in `qubes/firewall.py` changed.”
   - “The code was unchanged and passed again (review round 4 and cross-signoff Round 6).”
   - “Stack tree: `0ddb0d11bf59`.”
   - “The earlier bases were `da440b65e2` and `afb19463`.”

7. There's no “Testing and verification” section to open. I'd follow Trace 41 and open “Review records” to see which results apply to the published files and which came from the adapted live test.

## patches__verified__post-saturation__pass2-unified__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-6/round-2/cut-patches__verified__post-saturation__pass2-unified__README.md` (22 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These 15 patch files carry the security and reliability commits of the second pass (`patches/*.patch`) that don't overlap with anything else in" WITH "These 15 files contain second-pass security and reliability fixes (`patches/*.patch`) that don't overlap with"
- REPLACE "Verification covered builds, unit tests and static checks, not live tests." WITH "Checks: builds, unit tests and static checks, not live tests."
- REPLACE "Commutes in either order with `P6-2` + `P6-3`." WITH "Applies in either order with `P6-2` + `P6-3`."
- REPLACE "Backport of the same 2 commits, adapted to `release4.3`" WITH "The same 2 commits adapted to `release4.3`"
- REPLACE "Commutes in either order with `P6-4` + `P6-5a`" WITH "Applies in either order with `P6-4` + `P6-5a`"
- REPLACE "The same 12 commits rebased cleanly on `release4.3` and the verified stack" WITH "The same 12 commits rebased cleanly on `release4.3`"
- REPLACE "The `release4.3` backport: validation of the `vmupdate` progress token, and `--no-markup` in `qfile-dom0-agent.c`" WITH "The `release4.3` backport validates the `vmupdate` progress token and uses `--no-markup` in `qfile-dom0-agent.c`"
- REPLACE "Commit 3/4's message no longer names `active_template`, which is absent on `release4.3`." WITH "Commit 3/4's message drops `active_template`, absent on `release4.3`."
- REPLACE "The first version failed to compile on 10.5.0. After the round-1 review, removing the `attrBuf` change let both commits build libvirt 10.5.0 with all 19 Qubes patches and `-Dwerror=true`." WITH "The first version failed to compile on 10.5.0. After round 1, both commits built libvirt 10.5.0 without the `attrBuf` change, with all 19 Qubes patches and `-Dwerror=true`."
- REPLACE "1 commits" WITH "1 commit"
- REPLACE "later found that the two effects that `Q1` and `Q2` guard against don't happen in the daemon." WITH "found that neither effect guarded against by `Q1` and `Q2` occurs in the daemon."
- REPLACE "The sanitizer report came from calling the function directly with a heap string." WITH "A direct call with a heap string triggered the sanitizer report."
- REPLACE "The `net.fake-ip` validation has no upstream issue or pull request of this audit" WITH "This audit filed no upstream issue or pull request for `net.fake-ip` validation"
- REPLACE "Not sent: hardening against mistakes of the dom0 user, with no attacker." WITH "Not sent: hardening against dom0 user mistakes, with no attacker."
- REPLACE "The two items that remain after advisory 17 are in this audit's open pull requests" WITH "The two remaining items after advisory 17 are in this audit's open pull requests"
- REPLACE "A non-blocking review note: the message of `s6` commit 2/2 writes" WITH "Non-blocking: the `s6` commit 2/2 message says"
- REPLACE "It stayed the head until pull request `#929` was merged on 7 December, 13:18 UTC by commit time." WITH "It remained the head until `#929` merged on 7 December, 13:18 UTC by commit time."
- REPLACE "it moved the call that writes the xenstore entries" WITH "it moved the call that writes xenstore entries"
- REPLACE "None of the 17 commits adds a unit-test failure over unpatched upstream." WITH "None of the 17 commits adds a unit-test failure against unpatched upstream."
- REPLACE "A non-blocking review note: commit 1/2 adds" WITH "Non-blocking: commit 1/2 adds"
- REPLACE "The older `s5b` `main` file no longer applied there and was rebased" WITH "The old `s5b` `main` file no longer applied and was rebased"
- REPLACE "See `SHA256SUMS.txt` (`sha256sum -c SHA256SUMS.txt`)." WITH "Run `sha256sum -c SHA256SUMS.txt`."

### Reader

1. This is an index of 15 second-pass patch files for eight Qubes repositories. It explains which versions they apply to, how they fit with earlier patches, what was tested and which fixes went upstream.

2. The problems vary by component. For example, `qubes-dom0-update` can lose the exit status of `qvm-run`, and restarting `qubes-firewall` can leave a gap in filtering. The affected users and practical consequences aren't stated for most entries. The two QubesDB problems explicitly didn't reproduce in the daemon.

3. The patches add input checks, fix error handling and address several reliability problems. The README identifies the prerequisites and branch-specific versions, including separate QubesDB patches for 4.3.3 and 4.3.4.

4. The series omits fixes already covered elsewhere so readers can apply it alongside the earlier series without duplicating changes. Separate backports account for differences between branches.

5. I'd check which base and application order reproduce the published patches today. The opening says they apply to `origin/HEAD`, but several entries describe older revisions. I'd also check whether the missing RPM entry was fixed by the later packaging changes, and distinguish the firewall patch's live test from the checks on this series.

6. I skimmed the long commit inventories and would have skipped these sentences in the rebase history:

   - “They remain for existing links.”
   - “Its tree is `965390ac32aa`.”
   - “Non-blocking: the `s6` commit 2/2 message says `sanitize_hdr()` instead of `verify_hdr()`, as on `main`.”
   - “It remained the head until `#929` merged on 7 December, 13:18 UTC by commit time.”
   - “It contains pull request `#992` (merged as `99478535f5`; it moved the call that writes xenstore entries) and pull request `#979` ("Drop dead helpers"; it removed `has_firewall()` and `import os` from `qubes/vm/mix/net.py`).”
   - “These four files, `s5b` and this folder's `qubes-core-admin-main.patch` were replaced together on 7 December 2026 by versions cleaned up for upstream's `pylint` and `black -l80` jobs; in this folder's file only hunk line numbers and `index` lines changed.”
   - “`release4.3` did not move.”
   - “The three files were verified on `062c87ba0d`.”

7. There is no “Testing and verification” section to open. I'd open “Review records” if I needed to confirm which patch revisions the reported tests covered.
