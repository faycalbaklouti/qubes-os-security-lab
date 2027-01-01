# Wave 51: qubesd, admin client, qrexec, QubesDB, GUI daemon, desktop widgets and Qube Manager fixes

This wave published 25 verified commits in 8 Qubes OS repositories, in two proof bundles. Bundle 1 holds 12 commits in 4 repositories, and Bundle 2 holds 13 commits in 4 other repositories. Fifteen commits are fixes and ten are tests.

No Qubes Security Bulletin follows from this wave. All 25 commits are reliability or hardening changes, and none is presented as a security fix. Nothing ran on a Qubes OS system, so no impact on a real installation is claimed either way.

## Bundle 1: qubesd rollbacks, admin client caches, the qrexec policy cache and QubesDB

| Repository | Commits | Fixes |
|---|---|---|
| `QubesOS/qubes-core-admin` | 4 | `Volume.start_encrypted()` left the volume started and the dm-crypt mapping open when the open or the overwrite failed. It now calls `stop_encrypted()`. `admin.vm.volume.Clear` left its import volume behind, and sent no import-end event, when touching the path failed. It now ends the import with `success=False`. The stop handler of a qube caught only storage pool errors, so any other error skipped the reset events. It now logs every error and carries on. A fourth commit adds the tests. |
| `QubesOS/qubes-core-admin-client` | 4 | `refresh_cache()` deleted removed pools and labels while it iterated over them, so the first refresh after a removal raised `RuntimeError`. It now iterates over a copy. A property set, reset or delete left the old value in the cache until the event arrived, so the cache now drops the entry after the call succeeds. `domain-shutdown-failed` cached the state `Running` even for a paused qube, so the cached state is now dropped. A fourth commit adds the tests. |
| `QubesOS/qubes-core-qrexec` | 2 | An inotify queue overflow was ignored, so the policy daemon kept the policy it had loaded before the lost events. An overflow now marks the cache outdated. The second commit adds the test. |
| `QubesOS/qubes-core-qubesdb` | 2 | The daemon saved the signal mask again after `ppoll()` was interrupted, with `SIGTERM` already blocked, so a daemon that had seen another signal could no longer be stopped with `SIGTERM`. The loop now restores the saved mask. The second commit adds the test. |

Proof bundle: [qubes-defensive-core-admin-qrexec-qubesdb-rollbacks-20270101](../../proofs/qubes-defensive-core-admin-qrexec-qubesdb-rollbacks-20270101/README.md), also as a [folder at commit c76cb0f](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/c76cb0ff2076052482c54911cbd5fae022ff37b3/proofs/qubes-defensive-core-admin-qrexec-qubesdb-rollbacks-20270101). It holds 8 fixes and 4 test commits, and `verify.sh` rebuilds every tree from the patches.

## Bundle 2: GUI daemon, desktop widgets, appmenus and Qube Manager

| Repository | Commits | Fixes |
|---|---|---|
| `QubesOS/qubes-gui-daemon` | 4 | `qubes-localgroup.sh` used `>& /dev/null`, which dash rejects, so on Debian `xhost` never ran and a shell that sourced the script stopped. It now redirects with `>/dev/null 2>&1`. `watch-screen-layout-changes` passed a blocked `SIGTERM` and an ignored `SIGCHLD` on to every layout handler. A handler in C or Python, such as `qvm-start-gui`, could then not wait for its children. The child now restores both signals before `exec()`. Each fix has a test commit. |
| `QubesOS/qubes-desktop-linux-common` | 2 | Unsetting the `menu-items` feature did not refresh the menu of the qube, although setting it did. The handler now also takes the delete event. The second commit adds the test. |
| `QubesOS/qubes-desktop-linux-manager` | 2 | Cancel and Escape in the tray dialog "Force shutdown" ran the forced shutdown as well, so backing out could shut down a NetVM under its clients. Only OK does it now. The second commit adds the test. |
| `QubesOS/qubes-manager` | 5 | An `os-eol` feature that is not a date made `VmInfo.update_power_state()` raise on every refresh, so Qube Manager could not start. A malformed value is now ignored. A `domain-delete` event for a qube that was never listed raised `StopIteration`, and it is now ignored. A failed shutdown was reported with the title "Error starting Qube!", and it now uses the shutdown title. That commit has no test, because it changes a text. The other two fixes have one each. |

Proof bundle: [qubes-defensive-agent-linux-gui-usb-splitgpg-20270101](../../proofs/qubes-defensive-agent-linux-gui-usb-splitgpg-20270101/README.md), also as a [folder at commit fd2b2df](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/fd2b2df8709b8bc9679cf30bb3e3eb9df83d35f5/proofs/qubes-defensive-agent-linux-gui-usb-splitgpg-20270101). It holds 7 fixes and 6 test commits. The folder name lists agent, USB and split-GPG topics from an earlier plan, and the final bundle has no commit in those repositories.

## What was left out

Each audit reported twelve items, and the bundles dropped those that were not confirmed, need a design decision, or overlap earlier submissions.

| Group | Why no commit |
|---|---|
| Loop devices leaked by the file pool snapshot scripts, and the `qrexec-daemon` socket and accept errors | They need root, a real device-mapper or a C test harness that the repository does not have. |
| `QubesVM.start()` storage cleanup, the policy admin temporary file name, and a candidate set of GUI and appmenus items | An earlier submission of ours covers them. One Bundle 2 draft was cut from 19 commits to 13 by removing 6 duplicate commits spread over three repositories. The one repository left with no commit, `qubes-core-agent-linux`, was dropped. |
| The LVM revision check, the qrexec policy cache start-up race and the Global Config thread work | They need a design decision first. |
| Resuming a qube in Qube Manager and `XFreeModifiermap` with a null pointer | Wrong. Qube Manager already starts a resumed qube, and the call accepts a null pointer. |
| Admin client event dispatcher items, the QubesDB vchan write check and the `qubes-gui-agent-linux` C items | They need a real connection, the vchan library or a test that can fail, and none was available. |

## Verification

Each bundle has a `verify.sh` that rebuilds every patched tree from the patches on clean clones and compares the commits and trees with the recorded hashes. Each fix check must fail on the base tree, pass on the patched tree and fail again with the fix reverted. Both logs end with `ALL CHECKS PASSED`.

| Run | Check | Result |
|---|---|---|
| Bundle 1 | One test per fix, with stand-ins for `cryptsetup`, `dd`, the storage object, the libvirt domain and the vchan library. Unchanged-behavior tests and the changed test modules on both trees. `black -l80`, `py_compile` and a `-Wall -Wextra` build of the QubesDB test. | All 8 fixes pass the three arms. No test fails only on the patched tree, and the lint steps report no warning. |
| Bundle 2 | One test per tested fix, with stand-ins for `xhost`, the qrexec tools and the appmenu subprocesses. The GTK and Qt tests run under a private Xvfb. Shell and C checks on the changed files. | All 6 tested fixes pass the three arms. The Qube Manager, tray and GUI daemon suites pass on the patched tree, and `shellcheck` goes from 1 finding to 0. |
| Commits | Author, committer and dates of every commit, and the commit and shape style checks. | Author and committer are the same, the dates are equal, no trailers are present, and `git diff --check` reports nothing. |
| Review | A reviewer from another model family read both bundles. | Bundle 1 passed in its second round and Bundle 2 in its third. Earlier rounds failed on wrong statements in the texts and on duplicates of published work, and both were fixed. |

The decisive lines:

```text
PASS: qubes-core-qubesdb: 'daemon: restore the signal mask when ppoll is interrupted': test fails with the fix reverted
PASS: qubes-gui-daemon: 'watch-screen-layout-changes: reset signals for the handler': test fails with the fix reverted (SigBlk)
PASS: qubes-manager: 'qube_manager: ignore removing a qube that is not listed': test fails with the fix reverted (StopIteration)
```

## What was not tested

Nothing ran on Qubes OS. No dom0 package was built or installed, no qube was started or shut down from the tray, and no real `cryptsetup`, device-mapper call or Debian session ran.

Some older tests in the changed admin daemon and admin client modules fail on the test host before and after the patches, and `verify.sh` only checks that the patches add no failure. The asynchronous qrexec policy tests were skipped on both trees for a missing plugin. The overflow and `SIGTERM` tests drive the code directly and do not overflow a real inotify queue or run the daemon with a real vchan. The layout handler test reads the signal state of the handler on a private Xvfb and does not run `qubes-guid`.

## Result

No exploit was run against Qubes OS, and no Qubes OS security impact is confirmed. The 15 fixes are reliability or hardening changes, and the other 10 commits are tests. The fixes were tested only in harnesses.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Bug finding for Bundle 1 | Gemini 4 Neon |
| Bug finding for Bundle 2 | Gemini 4 Carbon |
| Patches, tests, harnesses and bundle texts | Claude Sonnet 5.5 for both bundles |
| Review of both bundles | Gemini 4 Neon |
| This report | Claude Sonnet 5.5 |
| Review of this report | Gemini 4 Neon |
| Provider fallbacks | Transient 502 errors triggered fallback attempts that all failed with zero tokens: to Claude Sonnet 5.5 and 5.6 routes while writing the fixes, and to Gemini 4 Neon and GPT 6.3 Astra while finding the bugs of Bundle 2. The second review round of Bundle 2 also tried Gemini 4 Carbon and GPT 6.3 Astra, and both failed the same way. Every completed turn ran on the model named in its row above, so GPT 6.3 Astra and Claude Sonnet 5.6 completed no turn. |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found the bugs, Claude Sonnet 5.5 wrote the fixes and texts, and Gemini 4 Neon reviewed them, without hand checks.
