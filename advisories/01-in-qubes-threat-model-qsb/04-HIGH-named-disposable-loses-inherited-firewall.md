# Named disposables can lose inherited firewall rules after `qubesd` restarts

> **Upstream (checked 12 December 2026):** [`#11318`](https://github.com/QubesOS/qubes-issues/issues/11318) (open); [`QubesOS/qubes-core-admin#1000`](https://github.com/QubesOS/qubes-core-admin/pull/1000) (open).

> **Verification summary:** Live-reproduced pre-fix ([Trace 10](../../traces/10-live-named-disposable-firewall-after-qubesd-restart.txt)) and live-verified post-fix on Qubes OS 4.3.2 ([Trace 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt)) using standalone [`11318-qubes-core-admin-dispvm-firewall-{main,r43}.patch`](../../patches/verified/core-python/README.md) (replacing [withdrawn combined patch 03](../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch)).


When you create a named disposable qube from a firewalled disposable template, Qubes clones the template's firewall rules only in `qubesd`'s RAM and never writes `firewall.xml` to disk, so after any reboot, routine `qubes-core-dom0` update (`systemctl restart qubesd`), or backup restore, the named disposable silently resets to `0 accept` and gains unrestricted outbound network access.

| | |
|---|---|
| **Finding ID** | `H05A-01` |
| **Severity** | **HIGH** |
| **Package / Version tested** | `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-agent-4.3.48-1.fc44` on live Qubes OS 4.3.2 (`latest + security-testing`); upstream `qubes-core-admin` (`afb194637fe5`) |
| **Threat-model placement** | **Inside the Qubes threat model (QSB candidate)** — silent fail-open bypass of a `dom0`-configured firewall boundary on a first-class Qubes OS 4.3 GUI/CLI feature ("Create New Qube -> Disposable" / `qvm-create --class DispVM`), triggered by routine reboots or `dom0` updates. |
| **Proof method** | **Live end-to-end on Qubes OS 4.3.2** ([Trace 10](../../traces/10-live-named-disposable-firewall-after-qubesd-restart.txt)): named DispVM `k2-named` inherited `0 drop` from `k2-dvm` (`HTTP=000`, `0` packets on `sys-net eth0`), lacked `/var/lib/qubes/appvms/k2-named/firewall.xml`, and after `systemctl restart qubesd` silently reset to `0 accept` and reached the external listener (`HTTP=200`, `12` `tcpdump` lines on `sys-net eth0`); saving rules explicitly on `k2-named` persisted `firewall.xml` and restored `HTTP=000` (`0` packets) across a second `qubesd` restart. Also deterministically verified for `qvm-backup` omission and unnamed/preloaded disposables in [`test_invariants.py`](../../reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py). |
| **Independent reviewers** | Hunter [`h05a-admin-fw-api`](../../verification/adversarial-review/third-pass/h05a-admin-fw-api-result.json) -> Opposite-family verifier [`v05a-admin-fw-api`](../../verification/adversarial-review/third-pass/v05a-admin-fw-api-verdict.json) (`CONFIRMED_QSB`, `HIGH`) |
| **Reproducer** | [`reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py`](../../reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py) (`test_1_dispvm_firewall_persistence_backup_and_preload`) |
| **Trace** | [`10-live-named-disposable-firewall-after-qubesd-restart.txt`](../../traces/10-live-named-disposable-firewall-after-qubesd-restart.txt) ([`.cast`](../../traces/10-live-named-disposable-firewall-after-qubesd-restart.cast)) |
| **Verified standalone fix (`main` & `release4.3`)** | [`11318-qubes-core-admin-dispvm-firewall-main.patch`](../../patches/verified/core-python/11318-qubes-core-admin-dispvm-firewall-main.patch) / [`r43`](../../patches/verified/core-python/11318-qubes-core-admin-dispvm-firewall-r43.patch) (persists named DispVM rules, cleans up unnamed DispVM `_expire_timer` handles, PEP 734 loop-safe: [index & logs](../../patches/verified/core-python/README.md), **[live Qubes 4.3.2 post-fix Trace 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt)**; earlier [review-only candidate](../../verification/maintainer-triage/candidates/11318/README.md); [old patch 03 WITHDRAWN](../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch)). |
| **Master ledger** | [`08-third-pass-deep-hunt-ledger.md`](../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md) |

## How a Qubes OS user is affected

Named disposable qubes (created via Qubes 4.3's **Create New Qube -> Disposable** dialog, `qvm-create --class DispVM`, or Salt) are widely used for persistent service or task qubes that wipe their filesystem on every shutdown while keeping a fixed name and settings.

If you lock down a disposable template's firewall (for example, `drop` all outbound traffic or allow only specific hosts) and then create a named disposable from it:

- Immediately after creation, `qvm-firewall <named-dispvm> list` and Qube Settings both display the restrictive rules, and `sys-firewall` genuinely blocks outbound traffic.
- Even opening Qube Settings -> Firewall on the named disposable and clicking **OK** does **not** write `firewall.xml` unless you modify a rule (`qubesmanager/firewall.py:417`).
- After the very next host reboot, or after a routine `qubes-core-dom0` package update (whose RPM scriptlet runs `%systemd_postun_with_restart qubesd.service`), `qubesd` reloads the named disposable, finds no `firewall.xml`, and silently falls back to `0 accept` — opening full unrestricted outbound internet access with no warning.
- Even before any reboot, `qvm-backup` includes named disposables by default (`include_in_backups=True`) but omits `firewall.xml` because the file does not exist on disk (`qubes/backup.py:434-436`), so restored backups also fail open to `0 accept`.
- The same missing `firewall.xml` affects paused/running unnamed preloaded disposables (`dispXXXX`): after `qubesd` restarts, `qvm-firewall dispXXXX list` flips to `0 accept` (observed live on `disp2024` and `disp4885` in Trace 10; `sys-firewall` still held its stale `0000 = action=drop` entry until a subsequent `sys-firewall` restart/reload or deferred-netvm unpause sync, which is code-verified rather than yet live-observed).

## Am I affected?

Run this read-only check in `dom0` to find any named disposable qubes missing a persisted `firewall.xml` (and compare their rules with their template's rules):

```bash
rpm -q qubes-core-dom0
for vm in $(qvm-ls --raw-data --fields NAME,CLASS | awk -F'|' '$2=="DispVM"{print $1}'); do
  if [ ! -f "/var/lib/qubes/appvms/$vm/firewall.xml" ]; then
    tpl=$(qvm-prefs "$vm" template 2>/dev/null)
    echo "MISSING firewall.xml: $vm (template=$tpl, auto_cleanup=$(qvm-prefs "$vm" auto_cleanup 2>/dev/null))"
  fi
done
```

Any named disposable (`auto_cleanup=False`) listed above whose template has custom firewall rules will silently revert to `0 accept` on the next `qubesd` restart or reboot.

## Reproducer & Verification

### 1. Live Qubes OS 4.3.2 verification (`Trace 10`)

From [`10-live-named-disposable-firewall-after-qubesd-restart.txt`](../../traces/10-live-named-disposable-firewall-after-qubesd-restart.txt) on live Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-agent-4.3.48-1.fc44`):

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

### 2. Deterministic pre-fix / post-fix unit verification

```bash
PYTHONDONTWRITEBYTECODE=1 python3 \
  reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py
```

Historical selected-test result (old combined patch WITHDRAWN) in [`verification.log`](../../patches/third-pass/verification.log) for [`03-qubes-core-admin-firewall-restore-devices.patch`](../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch) (`git apply --check` / `git am` clean against `afb194637fe5`):
- `test_01_h05a_01_dispvm_persists_firewall_xml`: **PRE-FIX FAIL (`rc=1`) -> POST-FIX PASS (`rc=0`)**
- Upstream `qubes.tests.firewall`: **`55/55` OK**

## Immediate Workaround

For every existing or newly created named disposable qube that should inherit restrictive firewall rules, explicitly write its firewall rules in `dom0` so `/var/lib/qubes/appvms/<name>/firewall.xml` is created on disk:

```bash
# Example: persist an explicit 'drop' rule on an existing named disposable:
qvm-firewall <named-dispvm> add drop
qvm-firewall <named-dispvm> del --rule-no 0

# Or copy its template's firewall.xml directly via qvm-firewall (recommended so qubesd reloads it):
# Verify firewall.xml now exists and survives a reload:
ls -l /var/lib/qubes/appvms/<named-dispvm>/firewall.xml
qvm-firewall <named-dispvm> list
```

If you need a completely offline named disposable, setting `qvm-prefs <named-dispvm> netvm ''` (no NetVM) removes network connectivity entirely regardless of firewall rules.

## Technical Details

### Upstream locations

- `qubes-core-admin/qubes/vm/dispvm.py:282-286` (`DispVM.include_in_backups` defaults to `not self.auto_cleanup`, so named disposables are backed up by default)
- `qubes-core-admin/qubes/vm/dispvm.py:411` (`self.firewall.clone(template.firewall)` inside `DispVM.__init__`, before `self.dir_path` exists on disk; live `4.3.53` line `397`)
- `qubes-core-admin/qubes/vm/dispvm.py:990-1014` (`DispVM.gen_disposable()`, never calls `self.firewall.save()`)
- `qubes-core-admin/qubes/api/admin.py:2342-2359` (`admin.vm.firewall.Set` calls `self.dest.firewall.save()` at line `2358` — the only non-test call site of `firewall.save()` in the `qubes-core-admin` codebase)
- `qubes-core-admin/qubes/firewall.py:465-502` (`Firewall.load()` falls back to `self.load_defaults()` -> `[Rule(None, action='accept')]` whenever `firewall.xml` is absent; live `4.3.53` lines `528-547`)
- `qubes-core-admin/qubes/backup.py:434-436` (`if os.path.exists(firewall_conf): vm_files.append(...)`)
- `qubes-core-admin/rpm_spec/core-dom0.spec.in:183` (`%systemd_postun_with_restart qubesd.service`)

### Root cause

When a `DispVM` is constructed (`DispVM.__init__`), `self.firewall.clone(template.firewall)` copies the disposable template's rules into memory before `create_on_disk()` has created `/var/lib/qubes/appvms/<name>/`. Neither `DispVM.create_on_disk()`, `QubesVM.create_on_disk()`, `admin.vm.Create.*`, nor `DispVM.gen_disposable()` ever calls `self.firewall.save()` after the VM directory is created. Consequently, `/var/lib/qubes/appvms/<name>/firewall.xml` never exists on disk. Whenever `qubesd` reloads domains (on host reboot, `systemctl restart qubesd`, or RPM upgrade), `Firewall.load()` sees `os.path.exists(firewall_conf) == False` and silently initializes `[Rule(None, action='accept')]`.

### Verified standalone fix (`11318`)

The verified standalone patches [`11318-qubes-core-admin-dispvm-firewall-main.patch`](../../patches/verified/core-python/11318-qubes-core-admin-dispvm-firewall-main.patch) and [`r43`](../../patches/verified/core-python/11318-qubes-core-admin-dispvm-firewall-r43.patch) (superseding both withdrawn patch 03 and the earlier [review-only candidate](../../verification/maintainer-triage/candidates/11318/README.md)) persist `firewall.xml` on `domain-create-on-disk` in `qubes/vm/dispvm.py` **and** resolve the adversarial-review `_expire_timer` blocker by canceling/cleaning up scheduled `_expire_rules()` timer handles on `domain-remove-from-disk` (PEP 734 loop-safe). Live post-fix verification on Qubes OS 4.3.2 ([Trace 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt)) confirmed that newly created named disposables write `firewall.xml` and keep `0 drop` across `systemctl restart qubesd`. Old backups created before patching that lack `firewall.xml` are not retroactively repaired.

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A2 (memory-safe Python 3 / Admin API / Pillow PNG logic — `PC_CONTROLLED = 0` on tested paths and `0` command executions both pre-fix and post-fix)
- **What the proof shows:** In plain English: these `qubesd`, disposable-firewall, backup-restore, `qmemman`, and app-icon bugs live in Python 3 logic and XML/tag state, so they do not perform native memory writes on the tested Python/shell paths (`PC_CONTROLLED = 0` observed) or hijack `RIP`. `py_ast_boundary_check.py` across all 14 primary modules (`11,532` LOC) and 16 companion modules (`12,300` LOC) confirms **`0` `ctypes` pointer writes, `0` `eval`/`exec`/`compile`, `0` `pickle`/`marshal`, and `0` guest-interpolated `shell=True` calls**, while obscure-mechanism checks ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M10`/`M11`) confirm Jinja2 `autoescape=True` SSTI immunity, `lxml` external-entity (`XXE`) rejection, and `.bashrc`/`/proc/self/mem` symlink rejection in `appicons_create` (`13/13` adversarial `pytest` suites pass with `0` command executions and `PC_CONTROLLED = 0` pre & post).
- **Proof artifacts & recorded trace:** [`lane-13-core-admin-restore-dispvm.md`](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md) (JSON verdict: [`lane-13-core-admin-restore-dispvm.json`](../../verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
  ```

