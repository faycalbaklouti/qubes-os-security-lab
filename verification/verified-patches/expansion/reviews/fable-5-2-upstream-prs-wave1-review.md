# Review of the upstream PR plan, Wave 1 (maintainer's view)

Reviewer: `anthropic/claude-fable-5-2`, 9 December 2026. Reviewed: `upstream-prs/PLAN_AND_TRIAGE_MATRIX.md` and the three Wave-1 candidates, each on its exact commit. Rules applied: `qubes-maintainer-review` (including section 0b). Nothing was pushed, filed or mailed. `upstream-prs/`, `repos/`, `tracker/` and dom0 were only read. All tests ran in containers on the lab build host; no Qubes dom0 or qube was used, so nothing here is a live Qubes result.

## Results first

| # | Candidate (commit) | Does it work as claimed? | Verdict | Change before sending |
|---|---|---|---|---|
| 1 | `qubes-builder-archlinux` `4817110` | Yes. First build, rebuild on the same cache and bootstrap refresh all pass; 0 secret keys in the image. | **Send, with one code change** | It leaves an immutable directory in the builder cache, so `rm -rf` of the cache fails; qubes-builderv2's local-executor clean-up, run on such a directory, raises an error. Tested replacement (one line shorter) in `proposed/item1-qubes-builder-archlinux/`. Also: subject is 61 characters, `Fixes` should be `Related to`, issue text needs the exact repositories. |
| 2 | `qubes-gui-daemon` `6292767` | Yes. Builds with `-Wall -Wextra -Werror`, all scenarios pass, no conflict with the five open PRs. | **Send after trimming** | Two concerns in one commit: the `XWithdrawWindow()` part is not needed for the fix (removed: every result stays the same). Commit message is 66 lines. Trimmed, tested patch (123 instead of 147 added lines, 28-line message) in `proposed/item2-qubes-gui-daemon/`. It is already public, so "security team first" no longer applies. |
| 3 | `qubes-core-admin-linux` `568e7a9` | Yes. Real dracut 103 and 107 initramfs: 6 of 11 command lines right before, 11 of 11 after. Merges cleanly with #233, #166, #248, #249. | **Do not send in Wave 1** | Affects only users who typed the option twice; for them an invalid earlier value now makes the script `die` (tested), which stops a real boot; two open PRs touch the same file. Hold it, and later send one PR for `hide_pci` and `dom0_usb` together. |
| – | Plan | Items 1 and 2 are the right ones. | **Fix the plan** | Wrong: "#69 merges cleanly" (it is stale), both "security team first" channels, the conflict tool (`threeway.sh`) cannot detect a stale PR. Details in section 4. |

## 1. `qubes-builder-archlinux`: pacman master key in the template image

### What was run

qubes-builderv2's own template stage (`plugins/template`, `make prepare build-rootimg`, i.e. `prepare-image` + `qubeize-image`, upstream `12fc331`) with the environment the template plugin sets for the R4.3 community Arch template (`use-qubes-repo` 4.3 with testing, default flavour, 20 GiB image with partitions). It runs the repository's unmodified `00_prepare.sh`, `01_install_core.sh` (`prepare-chroot-base`), `02_install_groups.sh`, the whole `04_install_qubes.sh` and `09_cleanup.sh`. Executor: a privileged Fedora 42 container with **real root** (real `chattr`, real loop-mounted ext4 image, real `mknod`), like builderv2's docker executor. Trees: `main` = `02f6d3b` (current GitHub main), `candidate` = `4817110`, `proposed` = `ce86514` (section "Finding 1").

Lab additions, none of which changes what the scripts do: `chattr` and `mount` are wrapped to log their arguments before running the real program; the artifacts directory has a unique name; the finished image is inspected read-only, then through a throw-away overlay with an empty ramfs over the key directory (what the template's own `fstab` does at boot).

### Results

| Check | `main` | candidate `4817110` | proposed `ce86514` |
|---|---|---|---|
| First build, exit status | 0 | 0 (cache in the container and cache on ext4) | 0 |
| Where the ramfs for the key was mounted | 18x on the **executor's own** `/etc/pacman.d/gnupg/private-keys-v1.d` | 2x in the bootstrap, 15x in the template root | same as candidate |
| Secret key files in the finished `root.img` | **1** | **0** (only `README`, directory immutable) | **0** |
| Raw scan of the whole root partition for an unprotected GnuPG key | 3 hits (2 GnuPG programs + the key file) | 2 hits (the same 2 GnuPG programs) | 2 hits |
| Qubes repository key in the image | `[ full ]` | `[ full ]` | `[ full ]` |
| `pacman -Sy`; one Arch and one Qubes package, download + signature check | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |
| Test package signed with an unrelated key (control) | refused | refused | refused |
| Test package signed with the key file from the image | **installed** | no key file to sign with | no key file to sign with |
| Second build on the same cache (bootstrap reused) | not run | exit 0, same checks pass | exit 0 |
| Build when the tarball is newer than the cached bootstrap | not run | exit 0, bootstrap replaced (run right after the failed attempt in the next row, immutable directory still present) | exit 0, bootstrap replaced |
| Same refresh with the candidate **minus its `00_prepare.sh` hunk** | – | exit 1: `rm: cannot remove '.../private-keys-v1.d/README': Operation not permitted`; the bootstrap is left half deleted | – |
| `rm -rf` of the cached bootstrap after the build | exit 0 | **exit 1**, `Operation not permitted` | exit 0 |
| Executor's own `/etc/pacman.d/gnupg/private-keys-v1.d` after the build | made immutable, `README` added | untouched | untouched |

Other facts from the same runs:

- The `main` and candidate images have the same 582 packages and the same `pacman.conf`, `fstab` and `mirrorlist`. The file lists (path, type, mode, owner) differ only inside `/etc/pacman.d/gnupg/`.
- Each `pacman-key --init` leaves one more master *public* key in the keyring (candidate image: 2; after a rebuild on the same cache: 3). Their secret halves existed only in the ramfs.
- In the started-template view `pacman-key --populate archlinux` fails with "There is no secret key available to sign with" on the `main`-built image too (the ramfs hides the key file). So the candidate changes nothing for a running template.
- Removing the build container works for `main` and candidate although an immutable directory is left inside it (overlayfs does not set the flag on the host file). The docker executor used by the PR's CI job should therefore not be affected; that job itself was not run.

Answers to the questions in the task:

1. The 16-line branch builds cleanly, first and cached, with 0 secret keys, Qubes key `[ full ]`, packages verifying.
2. It already contains the `chattr -R -i` clean-up (6 lines in `00_prepare.sh`, the same lines as in the lane patch). That hunk is needed: without it the refresh fails as shown above.
3. PR #69 (ejose19, June 2023) is **stale**: it no longer merges into `main` by itself (conflict in `04_install_qubes.sh`, 12 commits there since its base). Its hunks are at lines 27-58 of that file, ours at 94-103, so there is no competition. But "merges cleanly" in the plan is wrong, and `git apply --3way --check` returning 0 proved nothing: the real `git apply --3way` on the PR head leaves conflict markers (`logs/item1-3way-pr69.log`).

### Finding 1 (code): the candidate breaks clean-up of the builder cache

The candidate makes `chattr +i` take effect in `<cache>/bootstrap/etc/pacman.d/gnupg/private-keys-v1.d` and only clears it inside `00_prepare.sh`. Anything else that removes the cache fails. qubes-builderv2's `LocalExecutor.cleanup()` (`shutil.rmtree`, then `sudo rm -rf`) was run on such a directory: it raises `ExecutorError: Failed to clean executor temporary directory` (`logs/item1-local-executor-cleanup.log`). By the plugin's code that becomes "Failed to prepare template" after a successful build; a complete `qb` run with the local executor was not done. Official builds use disposable qubes and CI uses containers; both throw the cache away and are not affected.

Proposed instead (tested on its exact tree, results in the table above): drop the `00_prepare.sh` hunk and clear the flag where the bootstrap is left, in `prepare-chroot-base`'s existing exit trap:

```sh
    umount "${BOOTSTRAP_DIR}/mnt" || true
    # arch-chroot-lite marked the bootstrap's key directory immutable. The
    # bootstrap is only a build tool; let it be removed again.
    if [ -d "${BOOTSTRAP_DIR}/etc/pacman.d/gnupg/private-keys-v1.d" ]; then
        chattr -R -i -- "${BOOTSTRAP_DIR}/etc/pacman.d/gnupg/private-keys-v1.d" || true
    fi
```

15 added lines instead of 16; `00_prepare.sh` stays as on `main`; refresh and `rm -rf` both work. The template root keeps its immutable directory, which is the point of the design. Trade-off: if a build is killed with SIGKILL inside `prepare-chroot-base`, the flag stays and the next refresh fails; the candidate's hunk covers that case but not clean-up. Keeping both hunks (21 lines) covers both, if the maintainers prefer. Ready patch: `proposed/item1-qubes-builder-archlinux/0001-*.patch`.

### Finding 2 (say it in the PR): one install script now fails during pacstrap

With the fix, `archlinux-keyring`'s install script can no longer sign in the new root: the build log gains one `==> ERROR: There is no secret key available to sign with` / `error: command failed to execute correctly` (4 such lines instead of 3). The template then uses the keyring as copied from the bootstrap. In these runs that keyring was complete although the bootstrap tarball had `archlinux-keyring-20260909` and the image `20261204`: of 182 keys, 83 usable in a freshly populated reference keyring and the same 83 in the template, none missing. If Arch adds a packager key between two monthly tarballs, steps 02/04 could fail to verify a package until the next tarball. That fails loudly, not silently. A maintainer will see the new error line in the CI log, so the PR text should mention it (done in the proposed text). No code change recommended in this PR.

### Finding 3 (texts)

- Commit subject is 61 characters (limit 60). Proposed: `arch-chroot-lite: keep pacman master key out of the image` (57).
- `Fixes QubesOS/qubes-issues#N` would close the issue when the builder change is merged, while the published packages still contain their key. Use `Related to` (rule 0b.6).
- Issue: say where the builds are. Checked today on `yum.qubes-os.org`: R4.3 has **no** Arch template in `templates-community`; `templates-community-testing` has 4 builds; R4.2 has 1 in `templates-community` and 3 in testing. Only two of these builds were examined by the lane.
- Issue: "every template built this way ships the same key" can be read as one key for all builds. It is one key per build, shared by all its users.
- Issue: "I can post tested commands" is weak for a leaked key. Post the commands as the first comment. They must be the tested ones; they were **not** tested in this review (another review is running them on booted templates).
- The introducing commit is worth naming: `f077e5e` (January 2021, "No functional change").

Proposed issue, PR body and commit message: `proposed/item1-qubes-builder-archlinux/`.

Evidence tier for item 1: real scripts, real root, real image, in a container. Not a `qb` run, not the CI job, not booted, no Qubes.

## 2. `qubes-gui-daemon`: override-redirect window inside a window-manager frame

### What was run

The real `qubes-guid`, built from `main` (`4d8c251`, current) and from the candidate `6292767` (same tree as the `75d5496` the lane tested), driven by the earlier reviews' test GUI agent over the socket vchan, on a private Xvfb with a real window manager, one throw-away container per run. Window managers: Fedora's xfwm4 4.18, a Qubes-patched xfwm4 built by an earlier review (used as found), awesome 4.3.

- **Build:** the repository's Makefile flags (`-Wall -Wextra -Werror -Werror=missing-prototypes`) plus Fedora's `%{optflags}`, and again with `-fsanitize=address,undefined`: both build with 0 warnings (gcc 14.3.1). clang 19 cannot build `main` itself with `-Werror` (the Makefile passes `-pie` while compiling, and two older lines use a C23 extension); with those two things switched off for the check, `main` and candidate both give 0 warnings. `gcc -fanalyzer`: 8 warnings before and 8 after, of the same kinds.
- **Open PRs:** #190, #191, #187, #182, #181 each still merge into `main`; `main` + PR + candidate merges without conflict in all five (real `git apply --3way`, no unmerged path, no conflict marker). #191, #187 and #181 also touch `xside.c`, in other places. Proposal A gives the same result. Of the nine other open PRs (eight drafts and #115, from 2021 to 2025), only #152 still merges into `main`; #171, #159, #158, #137, #136, #124, #115 and #90 are stale, so the plan's "#171, #159, #158 ... all merge cleanly" is wrong for the same reason as #69. None of them is active, so there is no competing work. (`logs/item2-3way.log`)
- **Scenarios** (`logs/item2-02-scenario-matrix.md`, 26 scenario/WM combinations, 5 builds): `qubes-guid` was still running at the end of every run and there was no ASan/UBSan report. As in the lane's runs, the older `memcpy(dst, NULL, 0)` in `double-buffer.c` is suppressed for UBSan in all builds.

| Scenario | `main` | candidate | candidate without `XWithdrawWindow()` | smallest variant (see below) |
|---|---|---|---|---|
| map, unmap, configure, map-as-popup, 1 ms apart, 30 tries (xfwm4 / Qubes xfwm4 / awesome) | 20-22 / 17 / 0 bad | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |
| map, unmap, map-as-popup with no pause at all, 30 tries (xfwm4 / Qubes xfwm4 / awesome) | 0 / 0 / 1 bad | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |
| minimized window, then the same (5 tries, each WM) | 5 of 5 bad | 0 of 5 | 0 of 5 | 0 of 5 |
| new test: map, unmap, wait until the WM has framed the window, map-as-popup, configure; without and with a backlog of X events in `qubes-guid` (3 tries each) | 3 of 3 bad, stays bad | never bad | never bad | never bad |
| WM stopped during the sequence; forced "check, then WM frames, then change" order (the shim fired in all 10 candidate tries); stale MapNotify | 0 bad at the end (10 of 10 bad for a moment in one of them) | 0, also no bad moment | 0, no bad moment | 0, no bad moment |
| normal window, 20 rapid unmap/map, popup with border, managed window becomes popup after a completed unmap, transient-for | 6/6 and 6/6 | 6/6 and 6/6 | 6/6 and 6/6 | 6/6 and 6/6 |
| a dom0 X client reparents a popup into another window (lab-only unit check of the guard) | flag stays | flag cleared | flag cleared | flag stays |

"Bad" = the window is mapped, inside a WM frame and has override_redirect set, as read from the X server.

### Finding 1 (single concern): the `XWithdrawWindow()` part does not belong in this commit

`handle_unmap()` sends an ICCCM withdraw for a minimized window. Removing it (24 lines out, the 2 original lines back) changes no result above; only "the WM released the minimized window on MSG_UNMAP" goes from 5 of 5 to 0 of 5, which is a different behaviour change with its own regression risk. The branch name (`icccm-withdraw-...`) and one of three PR bullets are about it. Take it out; send it separately later if wanted.

### Finding 2: two of the remaining checks were never needed by a window manager

The candidate has three layers: (a) do not touch a window that is mapped now, has a MapRequest pending, or is in a frame; (b) grant override_redirect only if `XQueryTree()` says the parent is the root window; (c) clear the flag if such a window is reparented into a frame. In the 25 candidate runs other than the lab-only reparent check, (c) fired 0 times (its log line never appears), and a build without (b) and (c) passes every WM scenario, including the forced-order and backlog tests. Only the lab-only check where a dom0 client reparents the window tells them apart. The commit message itself says (a) is "a filter, not a proof", so keeping (b) and (c) as defence in depth is defensible; but a reviewer will ask. Recommendation: send variant A (candidate minus `XWithdrawWindow()`, 123 added lines) and say in the PR that (b) and (c) can be dropped; variant B (68 added lines) is ready for that case. Both are in `proposed/item2-qubes-gui-daemon/`, each identical to a tree that ran the whole matrix, and both cherry-pick cleanly onto `release4.3`.

Why not something even smaller: a variant with 23 added lines that only uses the frame information `qubes-guid` already gets from events (refuse the flag for a framed window, clear it on ReparentNotify) passes all end-state checks. But with a backlog of 3000 queued unmap/map pairs the bad state was on screen for 59-73 ms in 3 of 3 tries (0 ms without a backlog; larger backlogs were not measured), and the qube decides how large the backlog is. The candidate's check against the X server and its pending-MapRequest tracking are what prevent this, so layer (a) should stay as it is.

### Finding 3 (texts and small code points)

- Commit message: 66 body lines. Proposed: 28 lines, same content without the history of earlier attempts.
- PR body: remove the `XWithdrawWindow()` bullet; the race numbers in it (14/30) are from one run, this review saw 17 to 22 of 30. Proposed text uses the range.
- Issue, last sentence of "Actual behavior": "`MSG_MAP`(0), `MSG_UNMAP`, `MSG_MAP`(1) hits the same state in about half of the tries" is not what was measured. With no pause that sequence gave 0 of 30 with xfwm4 here. The "about half" comes from the scenario with `MSG_CONFIGURE` messages and 1 ms pauses in between. The proposed text says that.
- Issue: a maintainer cannot follow the steps without the test client. It is public already; link it once (done in the proposed text). Say that `qubes-guid` was started by hand (it does, keep that).
- `xside.h`: the two new fields carry comments of 80+ characters on the same line; fine, but shorter is enough ("a MapRequest of ours may be pending", "serial of that XMapWindow()").
- `(long)(ev->serial - vm_window->map_request_serial) >= 0`: correct. On 64-bit dom0 a plain `>=` is equivalent; keep or simplify as the reviewer prefers.
- Cost: one extra X round trip per `MSG_MAP` (two for popups). Not measured; expected to be negligible on the local socket. Do not claim anything about speed.
- No new exit path: `BadWindow` from `XQueryTree()` is tolerated like that of `XGetWindowAttributes()`; the early `return` when the window is gone is correct.
- In the "pending or framed" branch `handle_map()` returns before the transient-for handling and keeps the old override_redirect value. That is intended and the comment says so; the three new comment blocks are longer than the code they explain, which is acceptable for this subject.

Evidence tier for item 2 in this review: real binary, real X server and window managers, test agent, in containers. The live dom0 runs (5 of 5 before, 0 of 5 after) are the lane's, with `qubes-guid` started by hand, and were not repeated here. KWin and i3 were not run here.

## 3. `qubes-core-admin-linux`: `rd.qubes.hide_pci` given more than once

### What was run

A real initramfs was built with the distribution's `dracut` (Fedora 41, `dracut-103-4.fc41`, which the lane reports as dom0's version in R4.3; and Fedora 43, dracut 107) containing the tree's `90qubes-pciback` module. Inside the unpacked initramfs, dracut's own `cmdline` hook stage (`source_hook cmdline` under the image's `/bin/sh`) ran the installed hook. Lab substitutes inside the image: a fake `/sys/bus/pci` with 5 devices, and stubs for `lspci`, `modprobe`, `systemctl`. The hook in the image is byte-identical to the tree's script; `grep` and `dracut-getargs` are in the image. `main` = `a2ff2c3` (current), candidate = `568e7a9`.

| Command line | `main` | candidate |
|---|---|---|
| two options; three options (one with two devices); two options, one in PCI-path form | only the last option is used | all devices hidden |
| one comma-separated option; no option; option without a value; `rd.qubes.hide_all_usb` + `rd.qubes.dom0_usb` | unchanged | unchanged |
| `rd.qubes.hide_pci=03:00.0 rd.qubes.hide_pci` (value, then bare option) | 03:00.0 stays in dom0 | 03:00.0 hidden |
| invalid value in the first of two options | ignored, script continues | warning `Bogus rd.qubes.hide_pci option`, then the script calls `die` (hook exit status 1) and hides nothing, as `main` does for a single invalid option. In a real boot `die` stops the boot. |

Totals: 6 of 11 before, 11 of 11 after, same on both dracut versions (`logs/item3-01-real-dracut-fc41.log`, `...-fc43.log`). `getargs` really prints one value per line and the option name for a bare option, as the patch comment says. The candidate merges cleanly with #233, #166, #248 and #249 (#233 and #166 touch the same file, in other places) and cherry-picks cleanly onto `release4.3`. `issue.md` (30 lines) and `pr-body.md` are accurate and short enough.

### Why it should not be in Wave 1

1. **Who is affected:** only someone who typed `rd.qubes.hide_pci=` twice. In the lab's copies of the Qubes repositories the only file that mentions `rd.qubes.hide_pci` is this script; no tool writes it. (`rd.qubes.dom0_usb` is read by Salt and the installer. The documentation repository is not among the lab's copies.)
2. **Risk for exactly those users:** values that were silently ignored are now used. An invalid one makes the script `die` (tested, table above). A device they listed long ago is now really taken away from dom0. That is the correct behaviour, but it is a boot-affecting change for a rare misconfiguration, and the PR text does not say so.
3. **Same file as two open PRs:** #233 (active) and #166 (the maintainer's own). Rule 0b.3 says wait. The plan already postpones the identical `rd.qubes.dom0_usb` fix until after #233; two PRs for one pattern cost the maintainer twice.
4. **Pacing:** see section 4.

If it is sent later: one PR for both options after #233 is merged, no separate issue, with the behaviour-change sentence (`proposed/item3-qubes-core-admin-linux/pr-body.md`).

Evidence tier for item 3: real dracut and real initramfs, fake sysfs. xen-pciback itself was not involved.

## 4. Plan, channels and staging

**Are these the right three?** Items 1 and 2: yes. They are the only new candidates with a shown effect on users of current releases. Item 3: no (section 3). For the third place, either leave it empty or move up `qubes-notification-proxy` (Wave 2, #6): `notify-send --category=x-gnome.music test test` in a qube is a one-command check a maintainer can do, the `todo!()` is at `notification-proxy-client.rs:334` on today's `main`, the patch is 11 lines, the repository has no open PR. That candidate was only read here, not re-tested.

**Channels.**

- **Item 2 is already public.** `advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md`, its traces, screenshots, reproducer and patch have been on the lab's GitHub repository since 8 December. "Security team first, PR after their answer" cannot be done any more and only delays the fix. File the public issue and PR now. A short note to security@qubes-os.org pointing to the issue is polite (earlier bugs of this kind became QSB-072, -073, -128), but nothing should wait for a reply.
- **Item 1: public issue and PR, at the same time as the lab's public batch that contains it, not after it.** Reasons: nothing is secret (the key has been in public, signed packages since September 2023, and shellcheck flags the line in the public source); it is an opt-in community template, for which the Qubes documentation says the project "does not provide updates" and which is fixed by a normal PR and a rebuild; the lab's `SECURITY.md` says its findings cannot be kept confidential; and what protects users is the re-keying commands plus a rebuilt template, which both need the public issue. The bar for writing to the security team is met (one command, expected output), so one short mail pointing to the issue is fine. The one combination to avoid is "mail the team, wait, but publish the batch anyway". If you would rather give the team a head start, the consistent way is to keep this one finding out of the lab's batch as well, and to name a date in the mail.
- Every mail, issue, PR and comment must end with `Written with AI assistance.` All six drafts do.

**Pacing (rule 0b.2), checked on GitHub today.** `faycalbaklouti` has 26 open items in `QubesOS/*`: 16 PRs (the plan says 15; `qubes-linux-utils#155` from today is missing in its section 2) and 10 issues. Eleven of them have no comment yet (seven of the eight issues among them carry triage labels), including both gui-daemon PRs (#190, #191). Three PRs carry the label `Low priority`. Three items as issue + PR are six new threads. Suggested: item 1 and item 2 as issue + PR now; nothing else until maintainers have answered some of the backlog; small fixes later as a PR without a separate issue.

**Wave 2 and 3 (read only, not tested).** The order is reasonable. `qubes-core-admin` already has four of our PRs open, so `pci-option-false-string` should indeed wait although it matters (asking Salt for a strict reset gives the opposite); its evidence is a unit test, so run the three commands of its own issue once on a machine with a PCI device before sending. The kernel and Xen items correctly go to the upstream lists first and as comments on the existing issues. `qubes-fwupd` (no Heads release on LVFS, nobody exposed) is a candidate for dropping rather than for Wave 3.

**Corrections for `PLAN_AND_TRIAGE_MATRIX.md`.**

1. Row 1, conflicts: not "#69 merges cleanly". #69 is stale (conflicts with `main` by itself); its hunks do not overlap ours. Row 2: #171, #159 and #158 are stale too; say "stale drafts" instead of "merge cleanly".
2. Row 1, evidence and gate: the exact branch has now been built (section 1). Replace the 00_prepare.sh hunk as proposed, or state the clean-up limitation.
3. Rows 1 and 2, channel: as above.
4. Row 2: 147 lines becomes 123 (or 68); gate text accordingly.
5. Row 3: move out of Wave 1; note the boot-stopping behaviour change.
6. Section 1.4 and section 2: 16 open PRs, add `qubes-linux-utils#155`.
7. `threeway.sh` cannot detect a stale PR: in `t1=$(git merge-tree ... | head -1); rc1=${PIPESTATUS[0]}` the status is that of the assignment, always 0. For a stale PR it then tests our patch against a tree that contains the PR's conflict markers and prints "CLEAN". Also `git apply --3way --check` exits 0 when the real apply would leave conflicts. A corrected script is `tools/threeway2.sh` here. Section 4 of every `ci-check.log` should be redone with it; this review redid it only for the three Wave-1 candidates.
8. Keep the signing gate. None of the commits (candidates or proposals) is signed. After signing, `git diff <tested-sha> HEAD` must be empty: tested trees are `ce86514` (item 1 proposal), `7609162` / `4afd590` (item 2 variants A / B) and `568e7a9` (item 3) in this review's repository copies.

## 5. Limits of this review

- No Qubes dom0 and no qube were used. Item 1 was not booted and not run through `qb` or the GitLab job. The commands for already installed Arch templates were not tested here.
- Item 1: the statements about the two published template packages (key file present, test package accepted) are the lane's and earlier reviews'. Here the same was shown on an image built from `main`, not on the published packages.
- Item 2: rates are from 30 (or 5, 3) tries in one lab setup. The Qubes-patched xfwm4 binary came from an earlier review and was not rebuilt. KWin, i3 and non-reparenting window managers were not run.
- Item 3: a fake sysfs cannot show what pciback does with a device that does not exist.
- Wave 2 and 3 candidates were read, not tested.
- Three of my own runs had harness mistakes: for item 1 a left-over artifacts directory and a refresh trigger that `wget` undid (first build of that run valid, the rest not); for item 3 a field separator, then a wrong expected value in two cases. They are kept and labelled in `logs/`, and all were repeated correctly.

## 6. Files

```
review.md                                   this file
proposed/item1-qubes-builder-archlinux/     patch (tested tree ce86514), commit message, issue title + text, PR text
proposed/item2-qubes-gui-daemon/            A-*.patch (recommended, 7609162), B-*.patch (smallest, 4afd590), messages, issue, PR text
proposed/item3-qubes-core-admin-linux/      PR text for a later wave, note
logs/                                       item1-run-*.summary.txt (+ build logs), item1-*.log, item2-01-build.log,
                                            item2-02-scenario-matrix.md, item2-3way.log, item3-*.log, item3-case-logs-fc41/
item1/build/{harness,src,plugins}           builder harness and the exact trees that were built
item2/{harness,logs,repo}                   GUI harness (incl. tests/s11_event_backlog.py), per-run logs, repository copy with all variants
item3/{harness,src,repo}                    dracut harness and cases
tools/threeway2.sh                          corrected conflict check
```

Clean-up done: all containers and the review's private container storage are removed, no loop device, mount or immutable file is left, large images and build trees are deleted (about 50 MB remain).

Written with AI assistance.
