# End-to-End Proof: `QubesOS/qubes-core-qrexec` `ValidateParser` override include containment (revised)

- **Classification**: Defense-in-depth hardening bug (`[bug:low]`; no security impact demonstrated under default or common Qubes OS configurations, since neither default R4.3.2 nor `sys-gui`/`sys-gui-gpu`/`sys-gui-vnc` delegates `policy.Replace` or `policy.include.Replace` to a qube and `include/admin-policy-rwx` documents that policy write access grants full control).
- **Upstream base (`main`)**: `af105736920a03d5ad1baa4c0406c67578404d20`
- **Revised patch commit (unsigned, ready to sign)**: `2148ad7ff66428a5c7e8fe6dd71a64521836cf33` (tree `216dfb255e655c13b7e59957e37b337631c8b53d`)
- **Shipped R4.3.2 package tested live**: `qubes-core-qrexec-4.3.15-1.fc41.x86_64` / `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64` (`parser.py` stock sha256 `15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e` -> revised patched sha256 `dab1c63dc4cb5400c6e8b39455dfc98cb35a5e0b5bb84a27510eecb11411e371`, restored cleanly afterwards with `rpm -V` exit `0`)
- **Environment**: Nested Qubes OS 4.3.2 lab (`KSM on at L0`; `hostname=dom0`, `boot_id=501e4570-4dcf-4fbd-89b4-dc52cd64d32c`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`, `qubes-desktop-linux-manager-4.3.26-1.fc41.noarch`, AppVM `e2e-u17-polclient` based on `fedora-44-xfce`).

Note on privilege level verified live: `qubes-policy-admin` runs in `dom0` as the desktop user (`user`, group `qubes`), not `root`.

## Summary of Results

| Check | Stock (`4.3.15-1.fc41`) | Previous Draft (`aa6f9c8`) | Revised Patch (`2148ad7`) | Raw Log |
|---|---|---|---|---|
| Custom-delegated `policy.include.Replace+e2e-u17-demo` with `!include /home/user/u17_dom0_secret.txt`, `/var/lib/qubes/qubes.xml`, `/etc/fstab` | Opened all three; leaked `DOM0_USER_SECRET_8822` and `ext4` on stderr | Rejected | Rejected all three before open (`only paths inside /etc/qubes/policy.d are allowed`, `EXIT=1`) | [before-stock-4.3.15-1.txt](before-stock-4.3.15-1.txt), [after-patched-4.3.15-1.txt](after-patched-4.3.15-1.txt) |
| `!include-dir /tmp/e2e-u17-outside`, `!include-dir .`, and symlink `include/e2e-u17-symlink` -> `/home/user/u17_dom0_secret.txt` | Accepted `!include-dir /tmp/e2e-u17-outside` (`EXIT=0`, wrote `30-e2e-u17-dir.policy`) | Rejected | Rejected all three (`EXIT=1`, `CONFIRMED_NOT_CREATED`) | [before-stock-4.3.15-1.txt](before-stock-4.3.15-1.txt), [after-patched-4.3.15-1.txt](after-patched-4.3.15-1.txt) |
| Valid `!include include/e2e-u17-demo2` | Works | Works | `EXIT=0`, `qubes-policy-lint /etc/qubes/policy.d/50-e2e-u17-demo.policy` `LINT_RC=0` | [after-patched-4.3.15-1.txt](after-patched-4.3.15-1.txt) |
| Local `dom0` regression with pre-existing `!include /tmp/...`, `!include-dir /tmp/...`, `!include-dir custom.d`, and symlinked `.policy` file (`qubes-global-config` `PolicyManager.save_rules`, `PolicyClientWrapper.policy_replace` for unrelated file and `!include-dir custom.d`, `policy.GetFiles`) | `ALL_OK` (4/4 pass) | `3_FAILED` (broke all three save paths) | `ALL_OK` (4/4 pass), while delegated AppVM out-of-bounds `!include` / `!include-dir` remain rejected | [regression-dom0-tools-4.3.15-1.txt](regression-dom0-tools-4.3.15-1.txt) |
| Unit tests & CI checks (Fedora 41 container on `main` `2148ad7`) | `test_api_replace_rejects_out_of_bounds_includes` fails; `test_api_replace_preserves_existing_external_includes` passes | N/A | `219 passed` (`12/12` in `admin.py`), `black -l 80 --check` clean, `pylint --rcfile=.pylintrc` `10.00/10` | [unit-pytest-219.txt](unit-pytest-219.txt), [unit-pytest-admin.txt](unit-pytest-admin.txt), [unit-prefix-fail.txt](unit-prefix-fail.txt), [lint-black-pylint.txt](lint-black-pylint.txt) |

## Untested Scope

- `parser.py` was patched in place on `qubes-core-qrexec-4.3.15-1.fc41.x86_64` (stock/patched sha256 recorded and restored cleanly with `rpm -V` exit `0`) rather than rebuilding the C+Python x86_64 RPM.
- Local `dom0` policy-tool regressions exercised the real Python APIs (`PolicyManager.save_rules()` and `PolicyClientWrapper.policy_replace()`) as `dom0` `user` over `PolicyClient` -> `qubes-policy-admin`, without driving GTK windows over X11.
- By design, editing an existing file that itself contains an external `!include` through the Policy Admin API puts that file in `self.overrides` and rejects the external include; editing any unrelated policy file continues to work.
