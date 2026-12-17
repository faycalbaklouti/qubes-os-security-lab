# openQA "Qubes OS updates" build 2026121704-4.3: failure triage

One failure comes from code we merged: **system_tests_dispvm**. Our release4.3 backport
[QubesOS/qubes-core-admin#1005](https://github.com/QubesOS/qubes-core-admin/pull/1005) (in qubes-core-dom0 4.3.55)
brought ben's "Skip cleanup of named disposables" to release4.3. It left out three later commits of the same
upstream PR [#867](https://github.com/QubesOS/qubes-core-admin/pull/867): "Cancel startup on request for domain to
stop", "Skip halted exception on kill if cancelled start" and "Shield start cleanup from cancellation". The backup
restore failure is not ours (confirmed below). Every other failure also happened in earlier R4.3 update builds.

Build: https://openqa.qubes-os.org/tests/overview?distri=qubesos&version=4.3&build=2026121704-4.3&groupid=6
(compared with 2026121004-4.3 and the weekly R4.3 update builds back to 24 Sep). Evidence tier: log and code reads
of openQA job files and upstream git history. Nothing was re-run for this table.

## Failures

| Test | Failing since | Cause | Ours | Evidence |
|---|---|---|---|---|
| system_tests_dispvm (64bit): TC_21 test_016_preload_race_less, then every later test of the job (TC_21 test_017 to test_021, all TC_20 classes on 4 templates) | New on 17 Dec. The job failed weekly before, but only in test_012_preload_low_mem_early_startup and whonix-workstation test_013_preload_gui (19 Nov, 26 Nov, 3 Dec, 10 Dec) | qubes-core-dom0 4.3.55, merge of #1005 (the merge comes after "version 4.3.54"). Lowering the preload maximum makes dom0 call cleanup() on a preloaded disposable that is still starting. kill() reports it as powered off, so the new cleanup() deletes it at once; volume removal fails ("Logical volume ... in use") and the start completes on a qube qubesd no longer tracks. test_016's teardown then times out waiting for libvirt events ("libvirt event impl drain timeout") and finds the qube object still held by its QubesDB watch ("assert not leaked"); the timed-out wait leaves libvirtaio's drain state set, so every later teardown in the test process fails at once on `assert self._finished is None` (30 tests from test_016 on, 61 failures in 40 tests). On main, "Cancel startup on request for domain to stop" makes kill() cancel the start first; ben's commit message describes this exact race | **Yes**: #1005 is our PR (backport plus our follow-up commit "dispvm: keep cleanup(force=) compat and await stopped future"). The race path comes from the cherry-picked "Skip cleanup of named disposables" without its companion commits; our follow-up does not touch it | [step test_016](https://openqa.qubes-os.org/tests/209536#step/TC_21_DispVM_Preload/5), [test log](https://openqa.qubes-os.org/tests/209536/file/system_tests-tests-qubes.tests.integ.dispvm.log) (the `DispVM.cleanup()` traceback ending in `vm-disp3745-private-snap in use`), [objgraph archive](https://openqa.qubes-os.org/tests/209536/file/system_tests-objgraphs-qubes.tests.integ.dispvm.tar.gz) (leaked `disp3745` held by `Handle LocalVM._qdb_watch_reader()`), [10 Dec run](https://openqa.qubes-os.org/tests/208493) |
| system_tests_backupdispvm (64bit): TC_10_RestoreInDispVM on debian-13-xfce, whonix-gateway-18, whonix-workstation-18 | New on 17 Dec (passed in every R4.3 build since 24 Sep) | qubes-core-dom0 4.3.54, fepitre's "gui: refuse guivm loops, protect guivm, audiovm and relayvm tags": qubesd refuses the restore disposable's `admin.vm.tag.Set` for `guivm-dom0` and `audiovm-dom0`. The client side, marmarek's "Skip restoring and cloning automatically managed tags", is in qubes-core-admin-client 4.3.36, which the Fedora template has (that class passes) and the Debian and Whonix templates don't (4.3.35) | No: neither commit is ours, and none of our backup PRs is merged | [debian step](https://openqa.qubes-os.org/tests/209529#step/TC_10_RestoreInDispVM_debian-13-xfce/1), [whonix-gateway step](https://openqa.qubes-os.org/tests/209529#step/TC_10_RestoreInDispVM_whonix-gateway-18/1), [whonix-workstation step](https://openqa.qubes-os.org/tests/209529#step/TC_10_RestoreInDispVM_whonix-workstation-18/1), [journal](https://openqa.qubes-os.org/tests/209529/file/system_tests-journalctl.log) (`permission denied for call b'admin.vm.tag.Set'+b'guivm-dom0'`), [template packages](https://openqa.qubes-os.org/tests/209510/file/update2-template-debian-13-xfce-packages.txt) |
| system_tests_network_updates (64bit): TC_00_Dom0Upgrade_whonix-gateway-18 test_020_install_wrong_sign, "onion repo not reachable via Tor after 300s" | Unstable: the job failed in 7 of the last 12 R4.3 builds, this class on 26 Nov, 12 Nov and 29 Oct; passed 10 Dec | Pre-existing: the test UpdateVM could not reach the onion repository over Tor. The 300 s wait itself is hippalectryon's "tests: wait for the onion repo in whonix dom0 update tests" (4.3.54); the other 7 tests of the class passed | No: qubes-core-dom0-linux is 4.3.26 in both builds, so our merged qubes-core-admin-linux#254 is not in this build | [step](https://openqa.qubes-os.org/tests/209543#step/TC_00_Dom0Upgrade_whonix-gateway-18/7), [26 Nov](https://openqa.qubes-os.org/tests/206400), [12 Nov](https://openqa.qubes-os.org/tests/204552) |
| system_tests_dispvm_perf (hw7): debian-13 test_425_dom0_dispvm_preload_6_gui_api (`qubes.WaitForSession` timeout in a preloaded disposable); whonix-workstation-18 test_413_dom0_dispvm_preload_4_api and test_900_reader | Unstable since at least 8 Oct (failed 10 Dec, 3 Dec, 5 Nov, 15 Oct, 8 Oct; passed 26 Nov, 12 Nov) | Pre-existing: the same tests failed on 3 Dec (whonix-workstation 413, 425, 900) and 8 Oct (debian 425) | No: same tests failed before #1005, and this job's dom0 journal has the usual preload removals but none of the cleanup-race errors | [debian step](https://openqa.qubes-os.org/tests/209525#step/TC_00_DispVMPerf_debian-13-xfce/40), [whonix step](https://openqa.qubes-os.org/tests/209525#step/TC_00_DispVMPerf_whonix-workstation-18/28), [3 Dec](https://openqa.qubes-os.org/tests/207534), [8 Oct](https://openqa.qubes-os.org/tests/199942) |
| system_tests_guivm_gpu_gui_interactive (hw13): clipboard_and_web, stall and no match for `personal-firefox` | Unstable: the same failure on 26 Nov (two jobs); the job failed in 8 of the last 11 R4.3 builds | Pre-existing | No: the GPU and USB controller options in qubes.xml are "True", which our PCI option change (#1009) still treats as enabled | [step](https://openqa.qubes-os.org/tests/209552#step/clipboard_and_web/17), [26 Nov](https://openqa.qubes-os.org/tests/206421) |
| system_tests_guivm_vnc_gui_interactive (64bit): clipboard_and_web, no match for `clipboard-paste-notification` | Failed in every R4.3 build since at least 1 Oct, in clipboard_and_web (10 Dec), gui_filecopy (3 Dec, 26 Nov) or guivm_manager (10 Dec retry) | Pre-existing | No | [step](https://openqa.qubes-os.org/tests/209520#step/clipboard_and_web/17), [10 Dec](https://openqa.qubes-os.org/tests/208495) |
| system_tests_whonix (64bit and hw1): whonixcheck, "Whonixcheck for sys-whonix failed" | Nearly every R4.3 build since Oct, both machines on 10 Dec, 3 Dec, 26 Nov and 19 Nov | Pre-existing | No | [64bit](https://openqa.qubes-os.org/tests/209512#step/whonixcheck/42), [hw1](https://openqa.qubes-os.org/tests/209526#step/whonixcheck/42), [10 Dec](https://openqa.qubes-os.org/tests/208500) |
| system_tests_suspend (64bit and hw1): softfail "Whonixcheck for sys-whonix failed" | Every R4.3 build since 19 Nov (passed 12 Nov) | Pre-existing, same whonixcheck symptom after resume | No | [64bit](https://openqa.qubes-os.org/tests/209547#step/suspend/45), [hw1](https://openqa.qubes-os.org/tests/209550#step/suspend/44) |
| system_tests_gui_interactive (hw1): two incompletes, "worker has been stopped or restarted", passed on the third run | Same pattern in every R4.3 build since 12 Nov | Infrastructure (worker restart) | No | [209549](https://openqa.qubes-os.org/tests/209549), [209557](https://openqa.qubes-os.org/tests/209557), [passed 209558](https://openqa.qubes-os.org/tests/209558) |
| system_tests_backupcompatibility (64bit) | Not a failure: all 7 modules passed; the job was still in state "uploading" at 14:50 UTC | n/a | No | [209528](https://openqa.qubes-os.org/tests/209528) |

## Package changes between the two builds

Package lists: [dom0 on 17 Dec](https://openqa.qubes-os.org/tests/209510/file/update2-dom0-packages.txt) and
[dom0 on 10 Dec](https://openqa.qubes-os.org/tests/208440/file/update2-dom0-packages.txt).

| Where | Changed | Unchanged worth noting |
|---|---|---|
| dom0 | qubes-core-dom0 4.3.53 to 4.3.55, xen 4.19.6-7 to 4.19.6-9 (XSA-537, XSA-538 and XSA-552 patches), kernel and kernel-qubes-vm 6.18.66-1 to 6.18.68-1, fwupd-qubes-dom0 2.0.16-3 to 2.0.16-4, qubes-pdf-converter-dom0 2.2.1 to 2.2.2, new qubes-split-ssh-dom0 1.1.0, new python3-pytest, python3-pluggy and python3-iniconfig | qubes-core-dom0-linux 4.3.26, qubes-core-admin-client 4.3.36, qubes-manager 4.3.25, qubes-utils 4.3.20 |
| templates | Debian and Fedora point updates, fwupd-qubes-vm 2.0.16-4, qubes-pdf-converter 2.2.2, new qubes-split-ssh 1.1.0 | qubes-core-agent 4.3.48, qubes-gui-agent 4.3.21, qubes-core-admin-client 4.3.35 in Debian and Whonix and 4.3.36 in Fedora |

## Our code in this build

| Our merged PR | In this build | Bearing on the failures |
|---|---|---|
| qubes-core-admin#1005 (backport of two #867 commits plus our follow-up) | core-dom0 4.3.55 | Causes the dispvm cascade. Its intended effect shows too: test_012_preload_low_mem_early_startup, which failed every week since at least 19 Nov, passes, and TC_04 and TC_10 pass |
| qubes-core-admin#1008 "Adjust for pylint 4.2" | core-dom0 4.3.54 | None: bare `return` to `return None` or `pass`, one pylint comment, a docstring table |
| qubes-core-admin#1009 "pci: do not enable no-strict-reset/permissive for False" | core-dom0 4.3.54 | None: the option values in the test setups are "True", still accepted |
| qubes-fwupd#12 "Download the Heads update over Tor with --whonix" | fwupd-qubes 2.0.16-4 | None: no failing test uses fwupd |
| qubes-linux-kernel#1426 (XSA-544 patches) | No: 6.18.66-2 only; 6.18.68-1, tested here, reverts it | None |
| qubes-app-linux-pdf-converter#67 | No: merged 16 Dec, after the 2.2.2 tag (2.2.2 only adds marmarek's "tests: set timeout to cancelled qvm-convert-pdf") | None |
| qubes-core-admin-linux#254, qubes-core-admin-client#540, qubes-manager#485 and #486, qubes-img-converter#27, qubes-anaconda-addon#30, qubes-gui-daemon#193 | No: those packages are unchanged between the builds, or the PR was merged after this build | None |

Commits authored "anon" (empty e-mail) and by hippalectryon are also in core-dom0 4.3.54. Nothing ties them to us,
and none of them is behind a failure above.

## Our open PRs

None of QubesOS/qubes-core-admin-client#543, #545 or QubesOS/qubes-core-admin#1024, #1025, #1026, #1030, #1032 is
in this build, and none would fix one of these failures. The backup restore refusal is about guivm and audiovm tags
that an older client copies from the backup. #543 changes dom0's finalize step, and #1032 protects backup-restore-*
tags, which dom0 itself sets in this flow. So neither touches it. #1026 adds test_020_restore_missing_template to the
same backupdispvm class. On a template with client 4.3.35 that test would hit the same refusal.

## Fix for the dispvm failure

The patch for release4.3 is "Wait for a start in progress in DispVM.cleanup()", with its test in a second commit.
ben asked for a fix instead of a revert of #1005 (status room, 17 Dec 20:45 UTC). `cleanup()` takes the qube's
startup lock, as `admin.vm.Remove` does, so it removes a dropped preload only after its start has finished. Details:
`fix/PLAN.md`, the council records and SUMMARY.md.

I tried cherry-picking the cancellation commits of #867 instead and dropped them. On the bare-metal 4.3.2 test
machine, `qvm-start` got no answer within 150 s when the qube was killed or shut down during its start. The reason is
that release4.3 lacks "Clean return logic on transport success or failure" by ben, which is only on main (from
#751). Without it, the Admin API neither answers nor closes a call whose handler is cancelled. An in-process check
of the code of both branches shows this. A disposable start also hung when its domain was destroyed from outside, through a lock cycle
between the domain-stopped handler and the cancelled start's cleanup. After a cancelled start the qube had six LVs
where a halted qube has three. Killing a client while its start was starting its net qube left the net qube paused. Signed 4.3.55 had none of these in the same scenarios.

Written with AI assistance: Claude Opus 5.5 collected the openQA job files and the upstream git history, ran the tests and wrote this triage, and no person checked it.

