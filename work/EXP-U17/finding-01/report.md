# EXP-U17-01: `qubessalt` reuses any pre-existing domain named `disp-mgmt-<target>` without checking class, template, or network isolation

`ManageVM.salt_call()` in `qubessalt/__init__.py` looks up `self.app.domains['disp-mgmt-' + self.vm.name][:31]` and reuses whatever domain already has that name without checking that it is an internal `DispVM` based on `self.mgmt_template`. An untrusted backup archive restored with `qvm-backup-restore --paranoid-mode` (where `85-admin-backup-restore.policy` permits creating hidden `internal=1`, networked `AppVM`s with untrusted `/rw/usrlocal/etc/qubes-rpc/qubes.SaltLinuxVM` handlers) can plant `disp-mgmt-<target>` so a later `qubesctl` run hands it `<target>`'s unmasked Salt pillars and `qubes.VMRootShell` (`user=root`) access into `<target>`.

| Field | Value |
|---|---|
| Repository | `QubesOS/qubes-mgmt-salt` (`main` `f3619c8a669cc76961f551fae64ed618b0d6e4bb`) |
| Shipped R4.3.2 package | `qubes-mgmt-salt-4.2.4-1.fc41.noarch` (`qubessalt/__init__.py:143-159`; `main` `150-166`) |
| Boundary crossed | Untrusted backup archive / `backup-restore-mgmt` disposable -> `qubesctl` target qubes (including `vault` and templates) |
| Configuration | Opt-in (`qubesctl` VM targeting after `qvm-backup-restore --paranoid-mode` or delegated `admin.vm.Create.AppVM`) |
| Severity / proposed tag | **MEDIUM** (`[sec:mid]`, non-QSB opt-in cross-boundary isolation break) |
| Upstream disposition | Security finding (exempt from non-security hold; needs live `dom0` `qubesctl` E2E verification lane before PR/issue submission) |
| Evidence | `poc/test_finding_01.py`, `poc/before.txt`, `poc/after.txt`, `patch/0001-Validate-or-recreate-disp-mgmt-qube-before-granting-.patch` |

## Mechanics

1. On Qubes OS 4.3.2 (`aws3-lab-dom0`, `/etc/qubes/policy.d/85-admin-backup-restore.policy`), `@tag:backup-restore-mgmt` is granted `admin.vm.Create.{AppVM,StandaloneVM,TemplateVM}`, `admin.vm.feature.Set` (`internal=1`), `admin.vm.property.Set` (`netvm`), and `admin.vm.volume.Import` on newly created domains, and `RestoreInDisposableVM` (`qubesadmin/backup/dispvm.py`) leaves all created VMs in place when stripping `backup-restore-in-progress`. Even without compromising `disp-backup-restore`, an untrusted backup archive can contain a normal `AppVM` named `disp-mgmt-vault`.
2. In an `AppVM`, `/usr/local` symlinks to `/rw/usrlocal` on the `private` volume, and `/usr/lib/qubes/qubes-rpc-multiplexer` (`line 6`) searches `/usr/local/etc/qubes-rpc` before `/etc/qubes-rpc`.
3. When `qubesctl` later configures `vault`, `ManageVM.salt_call()` (`qubessalt/__init__.py:150`) finds `self.app.domains['disp-mgmt-vault']`, skips `add_new_vm('DispVM', ...)`, writes `qubes.Filecopy`, `qubes.VMShell`, and `qubes.VMRootShell` (`allow user=root`) from `disp-mgmt-vault` to `vault` into `/run/qubes/policy.d/30-qubesctl-salt.policy`, copies `vault`'s rendered pillar tree into `disp-mgmt-vault`, and runs `qubes.SaltLinuxVM` as `root` inside `disp-mgmt-vault`. Because `auto_cleanup` is `False` on an `AppVM`, `dispvm.kill()` in `finally:` only halts it, leaving it persistent.

## Fix & Verification

`patch/0001-Validate-or-recreate-disp-mgmt-qube-before-granting-.patch` checks any pre-existing `self.app.domains[name]` before writing `qrexec_policy`: if it is not a `DispVM`, does not match `appvmtpl`, lacks `features['internal']`, or is already running, `salt_call()` raises `QubesException` without touching `qrexec_policy`. If it is a stale halted internal management `DispVM` from an interrupted earlier run, `salt_call()` deletes it and creates a fresh clean `DispVM` (`netvm=None`, `gui=False`, `internal=True`, `auto_cleanup=True`).

- Pre-fix (`poc/before.txt`): `test_finding_01.py` FAILS (`DID NOT RAISE QubesException`; rogue `AppVM` receives `qrexec_policy` and `qubes.SaltLinuxVM` execution, and stale halted `DispVM` is reused in place).
- Post-fix (`poc/after.txt`): `2 passed in 0.03s`, `git apply --check --whitespace=error` exit `0`.
