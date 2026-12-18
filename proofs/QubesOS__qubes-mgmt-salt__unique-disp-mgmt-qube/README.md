# qubesctl gives a restored `disp-mgmt-<target>` qube root in the target: the first fix of qubes-mgmt-salt#50

A qube restored from an untrusted backup can get root in another qube through qubesctl. qubesctl gives its management DispVM root access to the target and copies the target's rendered pillar into it. Before the fix, it used any existing qube named `disp-mgmt-<target>` as that DispVM. Restoring an untrusted backup with `qvm-backup-restore --paranoid-mode`, the restore mode meant for such backups, can create a qube with that name.

This test ran on Qubes OS 4.3.2 on 13 December 2026. With the shipped package and with `main`, the restored qube wrote a file as root in the target, and with `main` it also received the target's pillar. The fix tested here creates a new DispVM with a random suffix on every call, and the restored qube never ran. The logs are in [logs/](logs/).

This record tests the first fix in [QubesOS/qubes-mgmt-salt#50](https://github.com/QubesOS/qubes-mgmt-salt/pull/50), for [QubesOS/qubes-issues#11412](https://github.com/QubesOS/qubes-issues/issues/11412). It went on the PR on 14 December 2026 as the signed commit `81774bc7`, with the tree tested here. On 16 December the PR's commit was replaced by `68feb57d`, which fixes the bug differently. In that version the DispVM keeps the name `disp-mgmt-<target>`, and qubesctl fails for that target when a qube with that name exists. [The record of the PR's current version](../QubesOS__qubes-mgmt-salt__50/README.md) tests its tree, `2875bb75`. On 18 December the PR and the issue were open.

The fix tested here is in [fix.patch](fix.patch): commit `9fc7795c6426572ce3b094367c76564f4d2e56a6` on `main` `f3619c8a669c`, with the tree `4a8501ba774412dc372c539a1bbd3709ca349863`. The runs used commit `27bb7960`, which differs only in its commit message.

## Result

A backup holding an AppVM named `disp-mgmt-<target>` was restored with `qvm-backup-restore --paranoid-mode` ([logs/setup.log](logs/setup.log), [logs/restore.log](logs/restore.log)). The restored qube's private volume carries its own `qubes.SaltLinuxVM` service ([scripts/qubes.SaltLinuxVM](scripts/qubes.SaltLinuxVM)), which writes a file as root in whatever target qubesctl hands it. Then `qubesctl --skip-dom0 --targets=<target> --show-output test.ping` ran once per package ([scripts/arm.sh](scripts/arm.sh)). The test fails when qubesctl starts the restored qube.

| qubes-mgmt-salt-admin-tools | Result |
|---|---|
| 4.2.4-1, as shipped in Qubes OS 4.3.2 | fails: qubesctl started the restored qube, which wrote a file as root in the target. The pillar copy wasn't checked in this run. |
| `main` `f3619c8a` | fails: the same, and the target's pillar (`combined.sls`, `top.sls`) was copied into the restored qube |
| fix `27bb7960` | passes: qubesctl created and used a new DispVM with a random suffix. Nothing was written in the target, and no pillar was copied. |
| fix reverted `a6168a49` (same tree as `main`) | fails, as `main` |

In the logs the target is `victim` with a lab prefix, and the restored qube has `disp-mgmt-` in front of that name.

`main` ran twice. In the first run ([logs/arm-main.log](logs/arm-main.log)) qubesctl also started the restored qube, but its Salt copy failed with `Failed to copy Salt configuration`. The 4.2.4-1 run had left files in the restored qube's QubesIncoming folder, so its service never ran. Since then, `arm.sh` resets the restored qube to its post-restore state before each run. The second `main` run ([logs/arm-main-rerun.log](logs/arm-main-rerun.log)), the fix and the revert ran that way.

4.2.4-1 ([logs/arm-stock.log](logs/arm-stock.log)):

```
$ qubesctl --skip-dom0 --targets=e2e-u17r2-victim --show-output test.ping
e2e-u17r2-victim:
  hi-from-restored-appvm
$ qvm-run -p -u root e2e-u17r2-victim 'cat /tmp/u17r2_root_proof'
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
written as root over qubes.VMRootShell from disp-mgmt-e2e-u17r2-victim
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-victim -> e2e-u17r2-victim: allowed to e2e-u17r2-victim
```

The fix ([logs/arm-fix.log](logs/arm-fix.log)):

```
$ qubesctl --skip-dom0 --targets=e2e-u17r2-victim --show-output test.ping
e2e-u17r2-victim:
      True
$ qvm-run -p -u root e2e-u17r2-victim 'cat /tmp/u17r2_root_proof'
cat: /tmp/u17r2_root_proof: No such file or directory
INFO: vm.disp-mgmt-e2e-u17r2-vi-0a57453e: Starting qube disp-mgmt-e2e-u17r2-vi-0a57453e
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-vi-0a57453e -> e2e-u17r2-victim: allowed to e2e-u17r2-victim
```

## Must keep working

Checks 1 to 5 are in [logs/mustkeep-fix.log](logs/mustkeep-fix.log).

| What a user does | With the fix |
|---|---|
| `test.ping` on an AppVM | `True`; a new DispVM was created, used and removed (check 1) |
| `state.highstate` on an AppVM with a user top file and pillar | state applied; the file in the AppVM reads `state applied, pillar token: pillar-ok-7741` (check 2) |
| a `state.sls` in dom0 only | state applied in dom0; qubesd logged no `disp-mgmt` activity (check 3) |
| a Fedora and a Debian template as targets, one at a time | `True` for each, through `disp-mgmt-fedora-44-xf-c0866d09` and `disp-mgmt-debian-13-xf-305a6b07`, and nothing was left behind ([log](logs/templates-fix.log)) |
| both templates at once | didn't finish on this test system (check 4): the two templates never finished booting at 400 MB next to two DispVMs on its 6 vCPUs. The run was stopped after 11 minutes, and qubesctl's signal handling removed both DispVMs. |
| two AppVMs whose names share their first 21 characters, two at a time | both `True`, each through its own DispVM (`...-sh-fbe29f80` and `...-sh-fcc9742b`, [log](logs/parallel-fix.log)). `main` and the reverted fix fail the second one with `already exists` ([main](logs/parallel-main.log), [revert](logs/parallel-revert.log)). |
| an unusable template for the management DispVM | qubesctl stops with the error below, and nothing is left behind (check 5) |
| a failure after the DispVM is created and before it starts | the unstarted DispVM is removed ([log](logs/prestart-fix.log)). `main` leaves its DispVM behind ([log](logs/prestart-main.log)), and the next run of the old code would use it. |

Check 1 ran `qubesctl --skip-dom0 --targets=<AppVM> test.ping`. Check 2 ran `qubesctl top.enable <name>` and then `... pillar=true`, and check 3 ran `qubesctl --show-output state.sls <state>`. The two AppVMs ran with `--max-concurrency 2`, and `main` printed `VM disp-mgmt-... already exists`. Check 5 set `template_for_dispvms` to False on the template, and qubesctl printed `ERROR (exception template for disposable (default-mgmt-dvm) needs to be an AppVM with template_for_dispvms=True)`. The failure before the start was injected in the live dom0 by [scripts/prestart.py](scripts/prestart.py).

After all runs, qubesctl's temporary policy file was gone and no management DispVM was left ([logs/policy-after.log](logs/policy-after.log)).

## Start failures and QubesOS/qubes-issues#10243

To make each start fail, the test set the memory of `default-mgmt-dvm` or of the target to 60000 MB ([scripts/startfail.sh](scripts/startfail.sh), [scripts/reqrefused.sh](scripts/reqrefused.sh)).

| Case | `main`, fix reverted | fix |
|---|---|---|
| DispVM can't start, with the qubesd of Qubes OS 4.3.2 (4.3.53) | `Not enough memory to start domain`, and the failed qube stays behind halted, so the next run uses it again | the same error, and the failed DispVM is removed |
| DispVM can't start, with a qubesd that removes a disposable whose start failed | `No such domain`, the error #10243 reports | `Not enough memory to start domain` |
| the target can't start | not run | `retcode: 126` and `stderr: Request refused` from qrexec, the second error in #10243. This change doesn't touch it. |

qubesd 4.3.53 calls `cleanup()` on a failed start, which leaves an auto-cleanup disposable that never ran in place. qubesd on core-admin `main` deletes it (`4a97c1bf`, cherry-picked to release4.3 as `3b2dcc1b`, not in 4.3.53).

For the second row, the installed `qubes/vm/dispvm.py` got `cleanup(force=True)` in `DispVM.start()`, as in upstream `148927e0`, which gives the same result for these disposables. qubesd was restarted, and the file was restored afterwards (`sha256` back to `1d04c19e...`, `rpm -V qubes-core-dom0` clean). Its logs are [logs/newqubesd.log](logs/newqubesd.log), [logs/startfail-main-newqubesd.log](logs/startfail-main-newqubesd.log) and [logs/startfail-fix-newqubesd.log](logs/startfail-fix-newqubesd.log). Rows 1 and 3: [logs/startfail-main.log](logs/startfail-main.log), [logs/startfail-revert.log](logs/startfail-revert.log), [logs/startfail-fix.log](logs/startfail-fix.log), [logs/reqrefused-fix.log](logs/reqrefused-fix.log).

## Other effects of the random name

- Each run has its own set of dom0 log files: `qubesdb.`, `qrexec.`, `guest-` and libxl logs per name, in `/var/log/qubes`, `/var/log/xen/console` and `/var/log/libvirt/libxl`. With the qubesd of Qubes OS 4.3.2 they stay after the DispVM is removed, so the six DispVMs that the fix started left six sets ([logs/leftovers.log](logs/leftovers.log)). qubesd on core-admin `main` removes them with the qube (`01e36751`), and release4.3 has no such code.
- The name keeps 12 characters of the target name, for example `disp-mgmt-fedora-44-xf-c0866d09` for `fedora-44-xfce`.
- pylint 4.2.0 with the repository's `.pylintrc` gives the same messages on `main` and on the fix, plus one `consider-using-f-string` on the new name line. The line above it has the same message on `main` ([logs/pylint-compare.txt](logs/pylint-compare.txt)).

## Environment

- Qubes OS 4.3.2 ran as a QEMU/KVM guest, booted for this run from the shared base image. KSM was on in the host, and the results don't depend on timing or memory sharing. dom0 boot_id `74b58fe0-3bf1-45a2-bc6f-80bb65ccc583`, kernel 6.18.64-1.qubes.fc41, Xen 4.19.6.
- dom0 packages: qubes-mgmt-salt 4.2.4-1, qubes-mgmt-salt-base 4.3.2-1, qubes-core-dom0 4.3.53-1, qubes-core-admin-client 4.3.36-1, qubes-core-qrexec-dom0 4.3.15-1, salt 3007.15-2. These are the same versions as on a system updated from current and security-testing on the same day. qrexec 4.3.15 reads `/run/qubes/policy.d`, where the qubesctl of `main` writes its rules, so packages built from `main` run on 4.3.2.
- All test qubes and default-mgmt-dvm use fedora-44-xfce and have no net qube.
- Two settings were specific to this test system ([logs/lab-settings.log](logs/lab-settings.log)). The dom0 user logs in automatically through lightdm, because the paranoid-mode restore waits for a GUI session in its disposable, which it never gets at the login screen. sys-net, sys-firewall, sys-usb and sys-whonix were shut down or killed to free memory and CPU.

## Not covered

- qubesd from core-admin `main` (Qubes OS 4.4). The qubessalt of `main` ran against the qubesd of 4.3.2, and the newer handling of a failed disposable start was reproduced with the one-line change above.
- Salt states that need network access, for example `update.qubes-vm`.
- Two templates at once, stopped for lack of CPU as described above.

## How the packages were built

All three packages come from the same spec, `rpm_spec/qubes-mgmt-salt.spec.in`, and from sources made the way upstream makes them. The build script ([build-rpms.sh](build-rpms.sh)) takes a `git archive` of the commit and generates `Makefile.vars` with the `yaml-dumper` and `FORMULA-DEFAULTS` of builderv2, the step builderv2 runs before it makes the source archive. Then `rpmbuild -bb` runs in a Fedora 41 container ([logs/rpmbuild/](logs/rpmbuild/)). Only `qubes-mgmt-salt-admin-tools`, with qubesctl and the `qubessalt` module, was installed on the test system. It is the only subpackage the commit changes.

| Build | Commit, module and RPM sha256 |
|---|---|
| main | commit `f3619c8a669c` (upstream main), module `85a17990...a451`, RPM `09c1bb4b...a2e3` |
| fix | commit `27bb79600ab6` (tree `4a8501ba`), module `83182028...a5e7`, RPM `f3f6edc9...fb75` |
| revert | commit `a6168a49491b`, the `git revert` of the fix (tree `4e94edb8`, the same as main), module `85a17990...a451`, RPM `7bcd03a3...be28` |

The module is `qubessalt/__init__.py`, with the same sha256 in git and in the admin-tools RPM. The full hashes are in [logs/build-info.txt](logs/build-info.txt). The package of Qubes OS 4.3.2 has the module sha256 `49163f72...4f37`.

## Am I affected, and what to do until the fix ships

qubesctl creates its management DispVM for one run and removes it afterwards. After restoring a backup you don't fully trust, check for qubes with such a name:

```sh
qvm-ls --raw-list | grep '^disp-mgmt-'
```

If that prints a name and no qubesctl run is in progress, look at the qube and remove it before the next qubesctl run (`qvm-remove <name>`). With the fix tested here, a qubesctl run creates `disp-mgmt-<first 12 characters of the target>-<8 hex digits>` and removes it when the run ends. `journalctl -u qubesd | grep disp-mgmt` shows the names it used. With the PR's current version, an existing `disp-mgmt-<target>` qube makes the run fail for its target instead.

## Files

| File | What it holds |
|---|---|
| [logs/](logs/) | every run, in the order of [logs/all.log](logs/all.log) and [logs/after.log](logs/after.log), and the boot of the test system in [logs/lab-boot.log](logs/lab-boot.log) |
| [scripts/](scripts/) | every script that ran in dom0 |
| [traces.md](traces.md) | the folded trace blocks written for the PR description |
| [fix.patch](fix.patch), [build-rpms.sh](build-rpms.sh) | the fix tested here and the package build |

<!-- models: QubesOS/qubes-issues#11412 -->
## Models used for each step of QubesOS/qubes-issues#11412

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (EXP-U17, 12 Dec) |
| verification | Claude Opus 5.5 (EXP-U17-REV2); Claude Opus 5.5 and Gemini 4 Neon as refusal fallback (EXP-U17-rev); Gemini 4 Neon (EXP-U17-ver) |
| review | Claude Opus 5.5 (judges JQ-EXP-U17-REV2 and JQ-11412-CLARITY, 14 Dec); GPT 6.3 Astra (council rounds 1-2 of the 16 Dec rework, cut and reader); Gemini 4 Neon (16 Dec hold: plan round 1, after GPT 6.3 Astra failed); GPT 6.3 Astra (16 Dec hold: prose rounds 2 and 3 on title and body); Claude Opus 5.5 (pre-judge, 16 Dec) |
| text | Claude Opus 5.5 (original body and edits, EXP-U17-REV2, JQ-EXP-U17-REV2, JQ-11412-CLARITY, 14 Dec); Claude Opus 5.5 (body by prose_writer.py in a clean context, 16 Dec; plan, council answers, restorations and the 16 Dec hold changes by Claude Opus 5.5, this lane, 0 fallback messages); title by Claude Opus 5.5, this lane |
| kind judgement | sec at filing by EXP-U17-REV2 (Claude Opus 5.5); Claude Opus 5.5 (pre-judge priority check, 16 Dec) |
<!-- /models: QubesOS/qubes-issues#11412 -->

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
