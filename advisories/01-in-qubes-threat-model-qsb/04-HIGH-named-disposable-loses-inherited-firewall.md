# A named disposable loses its inherited firewall rules when qubesd restarts

A named disposable loses the firewall rules it inherited from a firewalled disposable template when the Qubes daemon restarts. The daemon restarts at every reboot and when `qubes-core-dom0` is updated. When the qube starts after that, it silently allows all outbound traffic. Untrusted software in a qube that you meant to keep offline or restricted can then send data to any host. The firewall is enforced outside the qube, in its net qube, which is `sys-firewall` by default. In a live test on Qubes OS 4.3.2, a named disposable whose only rule was `drop` reached an external listener when it was started after the restart.

## What to do

No official update contains the fix yet. Until one does, save the firewall rules on each named disposable itself, in dom0. That creates `/var/lib/qubes/appvms/<name>/firewall.xml` on disk, and the rules then survive a restart. The fix, once installed, doesn't change named disposables created before it, as the [test of 14 December 2026][proof-r2] notes. For those, save the rules the same way, or set them again if they are already lost.

The example below is for a named disposable that should drop all traffic and has a single rule, `0 accept` or `0 drop`. It adds a `drop` rule and then deletes rule 0. For other rule sets, use [section 4 of the workarounds page][wa4] instead. Its example A resets the rules and leaves only `drop`. Its example B adds an extra rule and deletes it again, which saves the rules the qube has now. Use it before the next reboot or `qubesd` restart, while the qube still has its inherited rules.

Two comments below overstate what the commands do. The comment about copying the template's `firewall.xml` has no command under it. The last two commands only check that `firewall.xml` exists and list the current rules. They don't copy the template's rules or restart `qubesd`. [Trace 10][trace10] shows a saved `drop` rule surviving a restart.

```bash
# Example: persist an explicit 'drop' rule on an existing named disposable:
qvm-firewall <named-dispvm> add drop
qvm-firewall <named-dispvm> del --rule-no 0

# Or copy its template's firewall.xml directly via qvm-firewall (recommended so qubesd reloads it):
# Verify firewall.xml now exists and survives a reload:
ls -l /var/lib/qubes/appvms/<named-dispvm>/firewall.xml
qvm-firewall <named-dispvm> list
```

If a named disposable must be completely offline, remove its net qube with `qvm-prefs <named-dispvm> netvm ''`. That cuts all network connectivity, whatever the firewall rules say.

### Am I affected?

This read-only check in dom0 finds named disposables that have no `firewall.xml` on disk. Compare their rules with the rules of their template:

```bash
rpm -q qubes-core-dom0
for vm in $(qvm-ls --raw-data --fields NAME,CLASS | awk -F'|' '$2=="DispVM"{print $1}'); do
  if [ ! -f "/var/lib/qubes/appvms/$vm/firewall.xml" ]; then
    tpl=$(qvm-prefs "$vm" template 2>/dev/null)
    echo "MISSING firewall.xml: $vm (template=$tpl, auto_cleanup=$(qvm-prefs "$vm" auto_cleanup 2>/dev/null))"
  fi
done
```

A named disposable has `auto_cleanup=False`. Any such qube in the output whose template has custom firewall rules will silently revert to `0 accept` at the next `qubesd` restart or reboot.

No advisory in this repository is an official Qubes Security Bulletin.

| At a glance | Details |
|---|---|
| Affected | `qubes-core-dom0-4.3.53-1.fc41`, tested live on Qubes OS 4.3.2. A [live test of 14 December 2026][proof-r2] reproduced it with version `4.3.55-1` from `current-testing`. Upstream `qubes-core-admin` at `afb194637fe5` has the same code. |
| Upstream status, checked 18 December 2026 | [`qubes-issues#11318`][issue] is open. The pull request [`qubes-core-admin#1000`][pr1000] is open. ben-grande reviewed it on 16 December 2026, and a revised version went out the same day. |
| Fix | The upstream pull request, and standalone patches in this repository. Both are described under "The fix". |
| Rating in this repository | HIGH |

## Who is affected, and why it is in the threat model

Named disposables are created with the dialog "Create New Qube -> Disposable" of Qubes 4.3, with `qvm-create --class DispVM`, or with Salt. They are widely used as persistent service or task qubes. Such a qube wipes its filesystem at every shutdown and keeps a fixed name and fixed settings.

You are affected if you lock down the firewall of a disposable template, for example to `drop` all outbound traffic or to allow only specific hosts, and then create a named disposable from it. The bug is a silent, fail-open bypass of a firewall boundary that was configured in dom0. It concerns a first-class feature of Qubes OS 4.3, and routine reboots or dom0 updates trigger it. That puts it inside the Qubes threat model.

## What happens, step by step

1. Right after creation everything looks right. `qvm-firewall <named-dispvm> list` and Qube Settings both show the restrictive rules, and `sys-firewall` really blocks outbound traffic.
2. The rules exist only in the memory of `qubesd`. No `firewall.xml` is written to disk. Opening Qube Settings -> Firewall on the named disposable and clicking OK does not write it either, unless you change a rule (`qubesmanager/firewall.py:417`).
3. `qubesd` restarts at the next host reboot. It also restarts at a routine update of the `qubes-core-dom0` package, whose RPM scriptlet runs `%systemd_postun_with_restart qubesd.service`.
4. After the restart, `qubesd` reloads the named disposable and finds no `firewall.xml`. It silently falls back to `0 accept`. The next time the qube starts, its net qube gets that rule, and the qube has full, unrestricted outbound access. A named disposable that keeps running across the restart was not tested.

Two related cases have the same cause:

- Backups. `qvm-backup` includes named disposables by default (`include_in_backups=True`). It can't include `firewall.xml`, because the file does not exist on disk (`qubes/backup.py:434-436`). In a live backup and restore on bare metal, the restored named disposable listed `drop` again, copied from its template once more, and still had no `firewall.xml`. So a restored named disposable stays exposed to the restart bug.
- Preloaded unnamed disposables (`dispXXXX`) that are paused or running. After a restart of the daemon, `qvm-firewall dispXXXX list` flips to `0 accept`.

## What was shown, and what was not

| Claim | State of the evidence |
|---|---|
| A named disposable inherits `0 drop` and is blocked before the restart | Shown live in [Trace 10][trace10]: `HTTP=000`, 0 packets on `eth0` of `sys-net`, and no `firewall.xml` on disk. |
| After `systemctl restart qubesd` it resets to `0 accept` and, started again, reaches the network | Shown live in [Trace 10][trace10]: `HTTP=200`, the external listener was hit, and 12 `tcpdump` lines on `eth0` of `sys-net`. |
| Saving the rules on the named disposable keeps them across a second restart | Shown live in [Trace 10][trace10]: `firewall.xml` exists, `HTTP=000`, 0 packets. |
| A backup has no `firewall.xml` for the named disposable | Shown by the unit test, and live in a backup and restore on bare metal ([log][restorelog]). The restored qube listed `drop` and had no `firewall.xml`. That run did not restart `qubesd` after the restore. The test of 14 December did. |
| Preloaded unnamed disposables show `0 accept` after the restart | The rule listing was observed live on two preloaded disposables in Trace 10. Traffic was not shown to pass. `sys-firewall` still held its stale entry `0000 = action=drop`. The later sync that would replace it is verified in the code and was not observed live. |
| This repository's patch keeps `0 drop` across the restart | Shown live ([Trace 28][trace28]). |

The [live test of 14 December 2026][proof-r2] restarted `qubesd` after the restore. With the signed `4.3.55-1` package, the restored qube then had no `firewall.xml`. Its rule was `accept` after the restart. With that test's patched package it had `firewall.xml` and kept `drop`.

The sync in the fifth row would happen at a restart or reload of `sys-firewall`, or when a deferred net qube change is applied at unpause.

## Evidence

| Tested on | Version |
|---|---|
| Environment | Qubes OS 4.3.2 in the main lab of this audit, where Qubes runs as a KVM virtual machine |
| Package state | `latest + security-testing`, in the words of the trace header |
| dom0 | `qubes-core-dom0-4.3.53-1.fc41.noarch` |
| Template of the qubes | `qubes-core-agent-4.3.48-1.fc44` |

### The live test

<details>
<summary>Trace 10: blocked before the restart, open after it, blocked again with the workaround (37 lines)</summary>

In the trace, `k2-dvm` is the disposable template and `k2-named` is the named disposable.

```text
--- Step 1: disposable template k2-dvm whose only firewall rule is drop, and named disposable k2-named
$ qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm=sys-firewall --property template_for_dispvms=True k2-dvm
$ qvm-firewall k2-dvm add drop && qvm-firewall k2-dvm del --rule-no 0
$ qvm-create --class DispVM --template k2-dvm --label red k2-named
$ qvm-firewall k2-named list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
$ ls -la /var/lib/qubes/appvms/k2-named/
(no firewall.xml file exists)

--- Baseline before qubesd restart (blocked):
$ qvm-run -p k2-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/dispfw-base'
HTTP=000
RESULT dispfw-base: answered by k2-named, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0

=== BEFORE workaround: restart qubesd, then start k2-named again
$ systemctl restart qubesd
$ qvm-firewall k2-named list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
$ qvm-start k2-named
$ qvm-run -p k2-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/dispfw-after-restart'
HTTP=200
19:57:44.899663 IP 10.0.2.16.36972 > 10.0.2.2.18080: Flags [S], ...
RESULT dispfw-after-restart: answered by k2-named, HTTP=200, listener hit: yes (1), sys-net tcpdump lines: 12

=== AFTER workaround: explicitly save the drop rule on k2-named itself, then restart qubesd again
$ qvm-firewall k2-named reset && qvm-firewall k2-named add drop && qvm-firewall k2-named del --rule-no 0
$ ls -la /var/lib/qubes/appvms/k2-named/
-rw-rw-r--  1 root qubes  166 Nov 30 19:59 firewall.xml
$ systemctl restart qubesd
$ qvm-firewall k2-named list
0   drop    -     -         -        -               -          -       -
$ qvm-start k2-named
$ qvm-run -p k2-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/dispfw-wa'
HTTP=000
RESULT dispfw-wa: answered by k2-named, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0
```

</details>

The full trace is [`10-live-named-disposable-firewall-after-qubesd-restart.txt`](../../traces/10-live-named-disposable-firewall-after-qubesd-restart.txt).

### The unit test

[`test_invariants.py`](../../reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py) reproduces the same defect on stock code. Its test `test_1_dispvm_firewall_persistence_backup_and_preload` also covers the omission in `qvm-backup` and the unnamed, preloaded disposables.

```bash
PYTHONDONTWRITEBYTECODE=1 python3 \
  reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py
```

A historical result exists for the old combined patch, which is withdrawn. It is in [`verification.log`](../../patches/third-pass/verification.log) and refers to [`03-qubes-core-admin-firewall-restore-devices.patch`](../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch). That patch applied cleanly to commit `afb194637fe5`. Both `git apply --check` and `git am` passed. The file under that name is now a placeholder without a diff, and the original is kept as [`03-UNSAFE-qubes-core-admin-firewall-restore-devices.patch`](../../patches/third-pass/withdrawn/03-UNSAFE-qubes-core-admin-firewall-restore-devices.patch).

- The test `test_01_h05a_01_dispvm_persists_firewall_xml` failed before the fix with `rc=1`. It passed after the fix with `rc=0`.
- The upstream suite `qubes.tests.firewall` passed, 55/55.

## Why it happens

When a `DispVM` object is constructed, `self.firewall.clone(template.firewall)` copies the rules of the disposable template into memory. At that point `create_on_disk()` has not yet created the directory `/var/lib/qubes/appvms/<name>/`. Nothing calls `self.firewall.save()` after the directory exists. So `firewall.xml` never exists on disk.

Whenever `qubesd` reloads its domains, `Firewall.load()` finds that the file is missing. It then silently starts from `[Rule(None, action='accept')]`. This happens at a host reboot, at `systemctl restart qubesd` and at an RPM upgrade.

<details>
<summary>Code locations in qubes-core-admin</summary>

The functions that never save the firewall after the qube directory is created are `DispVM.create_on_disk()`, `QubesVM.create_on_disk()`, `admin.vm.Create.*` and `DispVM.gen_disposable()`. `Firewall.load()` takes the fallback when `os.path.exists(firewall_conf) == False`.

- `qubes-core-admin/qubes/vm/dispvm.py:282-286`: `DispVM.include_in_backups` defaults to `not self.auto_cleanup`, so named disposables are backed up by default.
- `qubes-core-admin/qubes/vm/dispvm.py:411`: `self.firewall.clone(template.firewall)` inside `DispVM.__init__`, before `self.dir_path` exists on disk. In the live `4.3.53` this is line `397`.
- `qubes-core-admin/qubes/vm/dispvm.py:990-1014`: `DispVM.gen_disposable()` never calls `self.firewall.save()`.
- `qubes-core-admin/qubes/api/admin.py:2342-2359`: `admin.vm.firewall.Set` calls `self.dest.firewall.save()` at line `2358`. That is the only call site of `firewall.save()` outside tests in the `qubes-core-admin` codebase.
- `qubes-core-admin/qubes/firewall.py:465-502`: `Firewall.load()` falls back to `self.load_defaults()`, which gives `[Rule(None, action='accept')]`, whenever `firewall.xml` is absent. In the live `4.3.53` these are lines `528-547`.
- `qubes-core-admin/qubes/backup.py:434-436`: `if os.path.exists(firewall_conf): vm_files.append(...)`
- `qubes-core-admin/rpm_spec/core-dom0.spec.in:183`: `%systemd_postun_with_restart qubesd.service`

</details>

## The fix

### The pull request upstream

[`qubes-core-admin#1000`][pr1000] saves the inherited firewall when the disposable is created on disk. It was tested on Qubes OS 4.3.2 from an installed `qubes-core-dom0` package. Its [proof folder](../../proofs/QubesOS__qubes-core-admin__1000/README.md) in this repository records the runs before and after the change. The [test of 14 December 2026][proof-r2] repeated them with the revised commit, including a `qubesd` restart after the restore. In the backup and restore test with the pull request, `firewall.xml` was part of the backup and came back with the restore.

After ben-grande's review on 16 December 2026, the pull request has two commits, the fix and its test. The fix now compares the two rule lists (`.rules`) where the tested form compared the two firewall objects. By the source both forms decide the same way, and the new unit test runs the line that ships. The [record of 16 December][proof-r3] explains this and says that there was no new live run.

### The patches in this repository

The standalone patch is available for `main` and `release4.3`:

- [`11318-qubes-core-admin-dispvm-firewall-main.patch`](../../patches/verified/core-python/11318-qubes-core-admin-dispvm-firewall-main.patch)
- [`11318-qubes-core-admin-dispvm-firewall-r43.patch`](../../patches/verified/core-python/11318-qubes-core-admin-dispvm-firewall-r43.patch)

It does two things in `qubes/vm/dispvm.py`:

1. It writes `firewall.xml` on the event `domain-create-on-disk`, so the rules of a named disposable persist.
2. It cancels and cleans up the scheduled timer handles of `_expire_rules()` on `domain-remove-from-disk`. This resolves a blocker about `_expire_timer` from the adversarial review, and it is loop-safe under PEP 734.

The live test after the fix is [Trace 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt), on Qubes OS 4.3.2. Newly created named disposables wrote `firewall.xml`. They kept `0 drop` across `systemctl restart qubesd`. The [patch index](../../patches/verified/core-python/README.md) has the logs.

The patch doesn't repair earlier backups that lack `firewall.xml`.

The patch supersedes two earlier attempts: the [withdrawn combined patch 03](../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch) and an earlier [review-only candidate](../../verification/maintainer-triage/candidates/11318/README.md).

## Code execution: what was checked

The tests showed no code execution. The proof covers this bug together with other bugs in the same Python code of dom0: in `qubesd`, backup restore, `qmemman` and the app icons. They live in Python 3 logic and in XML and tag state. On the tested Python and shell paths they perform no native memory writes and don't hijack the instruction pointer. The analysis classifies them as Class A2: memory-safe Python 3, Admin API and Pillow PNG logic. It observed `PC_CONTROLLED = 0` on the tested paths and `0` command executions, before and after the fixes.

<details>
<summary>What the analysis checked</summary>

`py_ast_boundary_check.py` ran across all 14 primary modules (`11,532` LOC) and 16 companion modules (`12,300` LOC). It confirms:

- `0` `ctypes` pointer writes
- `0` uses of `eval`, `exec` or `compile`
- `0` uses of `pickle` or `marshal`
- `0` calls with `shell=True` that interpolate data from a qube

[Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) covers the unusual mechanisms `M10` and `M11`. In its tests, the Jinja2 environment of `qubesd` (`autoescape=True`) rendered a template expression as plain text, so the injection attempt (SSTI) had no effect. The `lxml` parsers that were tested loaded no external entity (`XXE`). `appicons_create` rejected symlinks to `.bashrc` and to `/proc/self/mem`.

`13/13` adversarial `pytest` suites pass with `0` command executions and `PC_CONTROLLED = 0`, before and after the fixes.

</details>

The [proof notes](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md) come with a [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json). The [proof index](../../verification/pc-control-proofs/README.md) has the matrix of unusual mechanisms `M1` to `M12`. [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run.

To run the proof from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
```

## References

| Item | Where |
|---|---|
| Live test before the fix | [Trace 10][trace10] ([`.cast`][cast10]) |
| Live test after the fix | [Trace 28][trace28] |
| Unit test | [`test_invariants.py`][unit] |
| First report of the finding | [hunt result][hunt] |
| Verifier from the opposite model family | [verdict][verdict]: `CONFIRMED_QSB`, `HIGH` |
| Ledger | [third-pass ledger][ledger] |

[issue]: https://github.com/QubesOS/qubes-issues/issues/11318
[pr1000]: https://github.com/QubesOS/qubes-core-admin/pull/1000
[proof-r2]: ../../proofs/QubesOS__qubes-core-admin__1000-r2/README.md
[proof-r3]: ../../proofs/QubesOS__qubes-core-admin__1000-r3/README.md
[restorelog]: ../../proofs/QubesOS__qubes-core-admin__1000/logs/regression-backup-restore-baremetal.txt
[wa4]: ../WORKAROUNDS.md#4-named-disposables-losing-inherited-firewall-h05a-01
[trace10]: ../../traces/10-live-named-disposable-firewall-after-qubesd-restart.txt
[cast10]: ../../traces/10-live-named-disposable-firewall-after-qubesd-restart.cast
[trace28]: ../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt
[unit]: ../../reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py
[hunt]: ../../verification/adversarial-review/third-pass/h05a-admin-fw-api-result.json
[verdict]: ../../verification/adversarial-review/third-pass/v05a-admin-fw-api-verdict.json
[ledger]: ../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md

Models used: finding and verification by one Claude model and one Gemini model, one as hunter and one as verifier. The [third-pass ledger][ledger] records this pairing, with Claude Fable 5.2 or Opus 5.5 on one side and Gemini 4 Carbon or 4 Neon on the other. The ledger does not record which model did which step. Text by Claude Fable 5.2, with edits by Claude Opus 5.5. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the text.
