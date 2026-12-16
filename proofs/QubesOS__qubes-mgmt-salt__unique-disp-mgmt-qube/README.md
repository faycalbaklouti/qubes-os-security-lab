# qubes-mgmt-salt: qubesctl uses an existing `disp-mgmt-<target>` qube as its management DispVM

qubesctl gives its management DispVM root access to the target (qrexec rules for `qubes.VMRootShell`,
`qubes.VMShell` and `qubes.Filecopy` with `user=root`) and copies the target's rendered pillar into it. Before the
fix, `salt_call()` looked up a qube named `disp-mgmt-<target>` (cut to 31 characters) and used it as it was. A qube
with that name can come from a backup restored with `qvm-backup-restore --paranoid-mode`, the mode meant for backups
you don't trust. The fix creates a new DispVM with a random suffix on every call.

Fix: QubesOS/qubes-mgmt-salt commit `9fc7795c6426572ce3b094367c76564f4d2e56a6` on main `f3619c8a669c`, tree
`4a8501ba774412dc372c539a1bbd3709ca349863` ([fix.patch](fix.patch)). The runs below used commit `27bb7960`, which
has the same tree; only the commit message changed afterwards. PR planned.

## Three-arm result

A backup holding an AppVM named `disp-mgmt-e2e-u17r2-victim` was restored with `qvm-backup-restore --paranoid-mode`
([logs/setup.log](logs/setup.log), [logs/restore.log](logs/restore.log)). The qube's private volume carries its own
`qubes.SaltLinuxVM` ([scripts/qubes.SaltLinuxVM](scripts/qubes.SaltLinuxVM)), which writes a file as root in
whatever target qubesctl hands it. Then `qubesctl --skip-dom0 --targets=e2e-u17r2-victim --show-output test.ping`
ran once per package ([scripts/arm.sh](scripts/arm.sh)). The test fails when qubesctl starts the restored qube.

| qubes-mgmt-salt-admin-tools | qubesctl started the restored qube | file written as root in the target | target's pillar copied into the restored qube | test |
|---|---|---|---|---|
| 4.2.4-1, as shipped in Qubes OS 4.3.2 | yes | yes | not checked in this run | fails |
| main `f3619c8a` | yes | yes | yes (`combined.sls`, `top.sls`) | fails |
| fix `27bb7960` | no; it created and used `disp-mgmt-e2e-u17r2-vi-0a57453e` | no | no | passes |
| fix reverted `a6168a49` (same tree as main) | yes | yes | yes (`combined.sls`, `top.sls`) | fails |

main ran twice. In the first run ([logs/arm-main.log](logs/arm-main.log)) qubesctl also started the restored qube,
but its Salt copy failed with `Failed to copy Salt configuration`: the 4.2.4-1 run had left its files in that
qube's QubesIncoming, so the qube's own service never ran. Since then `arm.sh` resets the restored qube to its state
right after the restore before every run; the second main run ([logs/arm-main-rerun.log](logs/arm-main-rerun.log)),
the fix and the revert ran that way.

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

Fix ([logs/arm-fix.log](logs/arm-fix.log)):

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

Checked with the fix installed:

| What a user does | Result with the fix |
|---|---|
| `qubesctl --skip-dom0 --targets=<AppVM> test.ping` | `True`; `disp-mgmt-e2e-u17r2-pl-072a54bb` created, used and removed ([logs/mustkeep-fix.log](logs/mustkeep-fix.log), check 1) |
| `state.highstate` on an AppVM with a user top file and pillar (`qubesctl top.enable e2e-u17r2`, `... pillar=true`) | state applied; the file in the AppVM reads `state applied, pillar token: pillar-ok-7741` (check 2) |
| dom0-only `qubesctl --show-output state.sls <state>` | state applied in dom0; qubesd logged no `disp-mgmt` activity (check 3) |
| a Fedora and a Debian template as targets | `True` for each, one at a time, through `disp-mgmt-fedora-44-xf-c0866d09` and `disp-mgmt-debian-13-xf-305a6b07`, nothing left behind ([logs/templates-fix.log](logs/templates-fix.log)). Both at once (check 4) didn't finish in this lab: the two templates never finished booting at 400 MB next to two DispVMs on 6 nested vCPUs, the run was stopped after 11 minutes, and qubesctl's signal handling removed both DispVMs |
| two AppVMs whose names share their first 21 characters, at once (`--max-concurrency 2`) | both `True`, each through its own DispVM (`-sh-fbe29f80`, `-sh-fcc9742b`) ([logs/parallel-fix.log](logs/parallel-fix.log)). main and the reverted fix fail the second one with `VM disp-mgmt-e2e-u17r2-sharedprefi already exists` ([logs/parallel-main.log](logs/parallel-main.log), [logs/parallel-revert.log](logs/parallel-revert.log)) |
| a management DispVM template that can't be used (`template_for_dispvms False`) | `ERROR (exception template for disposable (default-mgmt-dvm) needs to be an AppVM with template_for_dispvms=True)`, nothing left behind (check 5) |
| a failure after the DispVM is created and before it starts (injected in the live dom0 by [scripts/prestart.py](scripts/prestart.py)) | the unstarted DispVM is removed ([logs/prestart-fix.log](logs/prestart-fix.log)); main leaves `disp-mgmt-e2e-u17r2-plain` behind ([logs/prestart-main.log](logs/prestart-main.log)), and the next run of the old code would use it |

After all runs qubesctl's temporary policy file was gone and no management DispVM was left
([logs/policy-after.log](logs/policy-after.log)).

## Start failures and QubesOS/qubes-issues#10243

The DispVM start was made to fail by setting default-mgmt-dvm's memory to 60000 MB; the target start by setting the
target's memory to 60000 MB ([scripts/startfail.sh](scripts/startfail.sh), [scripts/reqrefused.sh](scripts/reqrefused.sh)).

| Case | main, fix reverted | fix |
|---|---|---|
| management DispVM can't start, 4.3.2's qubesd (4.3.53) | `ERROR (exception Not enough memory to start domain 'disp-mgmt-e2e-u17r2-plain')`, and the failed qube stays behind halted, so the next run uses it again | `ERROR (exception Not enough memory to start domain 'disp-mgmt-e2e-u17r2-pl-321287cf')`, and the failed DispVM is removed |
| management DispVM can't start, qubesd that removes a disposable whose start failed | `ERROR (exception No such domain: 'disp-mgmt-e2e-u17r2-plain')`, the error QubesOS/qubes-issues#10243 reports | `ERROR (exception Not enough memory to start domain 'disp-mgmt-e2e-u17r2-pl-65aee8df')` |
| the target can't start | not run | `retcode: 126`, `stderr: Request refused` from qrexec, the second error in #10243; this change doesn't touch it |

qubesd 4.3.53 calls `cleanup()` on a failed start, which leaves an auto-cleanup disposable that never ran in place.
qubesd on core-admin main deletes it (`4a97c1bf`, cherry-picked to release4.3 as `3b2dcc1b`, not in 4.3.53). For the
second row the installed `qubes/vm/dispvm.py` got `cleanup(force=True)` in `DispVM.start()` (upstream `148927e0`,
which gives the same result for these disposables), qubesd was restarted, and the file was restored afterwards
(`sha256` back to `1d04c19e...`, `rpm -V qubes-core-dom0` clean): [logs/newqubesd.log](logs/newqubesd.log),
[logs/startfail-main-newqubesd.log](logs/startfail-main-newqubesd.log),
[logs/startfail-fix-newqubesd.log](logs/startfail-fix-newqubesd.log). Rows 1 and 3: [logs/startfail-main.log](logs/startfail-main.log),
[logs/startfail-revert.log](logs/startfail-revert.log), [logs/startfail-fix.log](logs/startfail-fix.log),
[logs/reqrefused-fix.log](logs/reqrefused-fix.log).

## Other effects of the fix seen here

- Each run now has its own set of dom0 log files. On 4.3.2's qubesd they stay after the DispVM is removed: the six
  DispVMs the fix started left six sets (`qubesdb.`, `qrexec.`, `guest-` and libxl logs per name) in `/var/log/qubes`,
  `/var/log/xen/console` and `/var/log/libvirt/libxl` ([logs/leftovers.log](logs/leftovers.log)). qubesd on core-admin
  main removes them with the qube (`01e36751`); release4.3 has no such code.
- The name keeps 12 characters of the target name: `disp-mgmt-e2e-u17r2-vi-0a57453e` for `e2e-u17r2-victim`.
- pylint 4.2.0 with the repository's `.pylintrc` gives the same messages on main and on the fix, plus one
  `consider-using-f-string` on the new name line; the line above it has the same message on main
  ([logs/pylint-compare.txt](logs/pylint-compare.txt)).

## Environment

- Nested Qubes OS 4.3.2 under QEMU/KVM, booted for this run from the shared base image, KSM on at L0. dom0 boot_id
  `74b58fe0-3bf1-45a2-bc6f-80bb65ccc583`, kernel 6.18.64-1.qubes.fc41, Xen 4.19.6.
- dom0 packages: qubes-mgmt-salt 4.2.4-1, qubes-mgmt-salt-base 4.3.2-1, qubes-core-dom0 4.3.53-1,
  qubes-core-admin-client 4.3.36-1, qubes-core-qrexec-dom0 4.3.15-1, salt 3007.15-2: the same versions as a lab
  updated from current + security-testing on the same day. qrexec 4.3.15 reads `/run/qubes/policy.d`, where main's
  qubesctl writes its rules, so packages built from main run on 4.3.2.
- All test qubes and default-mgmt-dvm use fedora-44-xfce and have no netvm.
- Lab-only settings, not part of the test ([logs/lab-settings.log](logs/lab-settings.log)): lightdm autologin for the
  dom0 user (the paranoid-mode restore waits for a GUI session in its disposable, which it never gets at the login
  screen); sys-net, sys-firewall, sys-usb and sys-whonix shut down or killed to free memory and CPU.

## Not covered

- qubesd from core-admin main (Qubes 4.4). main's qubessalt ran against 4.3.2's qubesd; qubesd's newer handling of a
  failed disposable start was reproduced with the one-line change above.
- Salt states that need network access (for example `update.qubes-vm`).
- Two templates at once (stopped for lab CPU, see above).

## How the packages were built

All three packages come from the same spec (`rpm_spec/qubes-mgmt-salt.spec.in`) and sources the way upstream builds
them: `git archive` of the commit, `Makefile.vars` generated with builderv2's own `yaml-dumper` and
`FORMULA-DEFAULTS` (the step builderv2 runs before it makes the source archive), then `rpmbuild -bb` in a Fedora 41
container ([build-rpms.sh](build-rpms.sh), [logs/rpmbuild/](logs/rpmbuild/)). Only `qubes-mgmt-salt-admin-tools`
(qubesctl and the `qubessalt` module) was installed in the lab; it is the only subpackage the commit changes.

| Build | Commit | `qubessalt/__init__.py` sha256 (git = RPM) | admin-tools RPM sha256 |
|---|---|---|---|
| main | `f3619c8a669c` (upstream main) | `85a17990...a451` | `09c1bb4b...a2e3` |
| fix | `27bb79600ab6` (tree `4a8501ba`) | `83182028...a5e7` | `f3f6edc9...fb75` |
| revert | `a6168a49491b` (`git revert` of the fix; tree `4e94edb8`, the same as main) | `85a17990...a451` | `7bcd03a3...be28` |

Full hashes: [logs/build-info.txt](logs/build-info.txt). 4.3.2's own package has
`qubessalt/__init__.py` sha256 `49163f72...4f37`.

## Am I affected, and what to do until the fix ships

Any qube named `disp-mgmt-...` that exists while qubesctl is not running deserves a look; qubesctl creates its
management DispVM for one run and removes it afterwards. After restoring a backup you don't fully trust, check:

    qvm-ls --raw-list | grep '^disp-mgmt-'

If that prints a name and no qubesctl run is in progress, look at the qube and remove it before the next qubesctl run
(`qvm-remove <name>`). With the fix, a qubesctl run creates `disp-mgmt-<first 12 characters of the target>-<8 hex
digits>` and removes it when the run ends; `journalctl -u qubesd | grep disp-mgmt` shows the names it used.

## Files

- [traces.md](traces.md): the folded trace blocks for the PR description.
- [logs/](logs/): every run, in the order of [logs/all.log](logs/all.log) and [logs/after.log](logs/after.log); the lab boot in
  [logs/lab-boot.log](logs/lab-boot.log).
- [scripts/](scripts/): every script that ran in dom0.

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
