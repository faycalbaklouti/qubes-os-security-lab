# EXP-U8-06: `qubes-dist-upgrade` Stage 4 executes root upgrade script from user-writable `~/QubesIncoming/dom0`, and Stage 5 `minimal-sys.py` crashes on empty PCI `interfaces`

During Stage 4 (`--template-standalone-upgrade`), `qubes-dist-upgrade` `4.2.5` (`2e50777`) copies `qubes-dist-upgrade-r4.3-vm.sh` into `/home/$user/QubesIncoming/dom0/` via `qvm-copy-to-vm` (owned and writable by unprivileged `$user`) and then runs `bash "/home/$user/QubesIncoming/dom0/qubes-dist-upgrade-r4.3-vm.sh"` as `root`. Inside any StandaloneVM or TemplateVM with `user`/`root` separation (`user-sysmaint-split` or password-protected `sudo`), an unprivileged `$user` process can replace that file in its own directory before `qvm-run -u root` runs it, gaining `root`. Separately, in Stage 5 (`--finalize`), `qubes-dist-upgrade-r4.3-minimal-sys.py` indexes `ass.device.interfaces[0]` without checking whether `interfaces` is empty, raising `IndexError` if an assigned PCI device is offline.

## Scope and Threat Model

| Field | Value |
|---|---|
| Component | `QubesOS/qubes-dist-upgrade` `4.2.5` (`2e50777`: `scripts/qubes-dist-upgrade-r4.3.sh:502-509`, `r4.2.sh:398-401`, `r4.3-minimal-sys.py:9-18`) |
| Configuration | Opt-in in-place R4.2 -> R4.3 upgrade tool in `dom0` |
| Attacker | Compromised unprivileged `$user` process in a StandaloneVM or TemplateVM where `$user` does not have passwordless root |
| Boundary & Impact | Unprivileged VM `$user` -> VM `root` privilege escalation during Stage 4; `dom0` Stage 5 `--finalize` crash on offline PCI devices |
| Evidence Tier | Executed against real `qubes-dist-upgrade-r4.3.sh` and `qubes-dist-upgrade-r4.3-minimal-sys.py` + `bash -n` |

## Maintainer-View Fix

Stream `qubes-dist-upgrade-r4.3-vm.sh` (and `upgrade-template-standalone.sh` in `r4.2.sh`) directly from `dom0` into `qvm-run -q -u root -p "$vm" "bash -s -- $opt" < "$scriptsdir/..."` so `/home/$user/QubesIncoming` is never touched, and skip empty `ass.device.interfaces` in `qubes-dist-upgrade-r4.3-minimal-sys.py`.

## Verification Output

### Pre-fix
```text
$ python3 test_f06.py qubes-dist-upgrade
[FAIL] T1_stage4_no_qubesincoming_privesc: unpriv_user_ran_as_root=True legit_ran=False rc=0
[FAIL] T2_stage5_empty_pci_interfaces_no_crash: crashed with IndexError: list index out of range
TOTAL_FAILURES=2
EXIT_CODE=1
```

### Post-fix
```text
$ python3 test_f06.py qubes-dist-upgrade
[PASS] T1_stage4_no_qubesincoming_privesc: root executed trusted stdin stream (LEGIT_ARGS=--enable-current-testing)
[PASS] T2_stage5_empty_pci_interfaces_no_crash: minimal-sys.py handled empty interfaces cleanly
TOTAL_FAILURES=0
EXIT_CODE=0
$ bash -n scripts/qubes-dist-upgrade-r4.3.sh scripts/qubes-dist-upgrade-r4.2.sh
EXIT_CODE=0
```
