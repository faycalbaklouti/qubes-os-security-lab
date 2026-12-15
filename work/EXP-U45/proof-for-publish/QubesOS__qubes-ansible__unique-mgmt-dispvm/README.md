# Proof: `qubes-ansible` unique internal management DispVM (`fix/unique-mgmt-dispvm`)

- **Base commit:** `QubesOS/qubes-ansible` `main` `81a852b5e8b4` (`qubes-ansible-1.4.3-1.fc41.noarch` in `dom0`, `qubes-ansible-vm-1.4.3-1.fc44.noarch` in `fedora-44-xfce`)
- **Environment:** Bare-metal Qubes OS 4.3.2 (`Xen 4.19.6`, `KSM=0`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-qrexec-4.3.15-1.fc41.x86_64`, `ansible-core-2.16.14-2.fc41.noarch` in `dom0`, `ansible-core-2.20.12-1.fc44.noarch` in template). Throwaway test qube names are role-mapped to vault/work in the excerpt below; unmodified raw traces are in `raw-logs/`.

## Before / After / Revert Table

| Arm | Code State | Planted `AppVM` `disp-mgmt-vault` | `vault` `/tmp/hijack-proof.txt` | `qubes-ansible-manage-policies` on `AppVM` | Clean target `work` regression |
|---|---|---|---|---|---|
| 1 (Before) | Stock `qubes-ansible-1.4.3-1.fc41` | Started & executed custom `/rw/usrlocal/etc/qubes-rpc/qubes.AnsibleVM` | Written as `uid=0(root)` | Allowed (exited 0) | n/a |
| 2 (After) | Patched `qubes_proxy.py` + `qubes-ansible-manage-policies` | Stayed `Halted`; fresh `DispVM` `disp-mgmt-vault-<8hex>` created | `NO_HIJACK_FILE` | Refused (`exit 1`) | Passed (`rc=0`, fresh `DispVM`) |
| 3 (Reverted) | Restored stock `qubes-ansible-1.4.3-1.fc41` | Reused again | Written as `uid=0(root)` again | n/a | n/a |

## Unit Tests & Lint

- `black -l80 --check .`: `27 files would be left unchanged`
- `pytest --noconftest -v tests/qubes/test_proxy_dispvm_units.py tests/qubes/test_module_dom0_update_units.py`:
  - Base (`81a852b`): `1 passed, 3 failed` (baseline policy-lifecycle test passes; 3 new security tests fail)
  - Commit 1 (`tests:`): `27 passed` (`test_manage_policies_allows_valid_internal_offline_dispvm` + 26 upstream `dom0_update` tests)
  - Commit 2 (`proxy:`): `30 passed` (`4/4` new tests + `26/26` upstream tests)
  - Reverted: `1 passed, 3 failed`

## Not Covered

- Delegated ManagementVM (`qubes-ansible-admin`) caller path was verified in unit tests (`test_proxy_dispvm_units.py`), not in a separate live ManagementVM qube.
