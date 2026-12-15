### Qubes OS release

Qubes OS 4.3.2 (`qubes-mgmt-salt-admin-tools-4.2.4-1.fc41.noarch`; same code on `qubes-mgmt-salt` `main` `f3619c8`).

### Brief summary

`ManageVM.salt_call()` reuses any pre-existing qube named `disp-mgmt-<target>` (truncated to 31 characters) without checking its class, template, or network isolation. An untrusted backup restored with `qvm-backup-restore --paranoid-mode` can plant a hidden `AppVM` with that name and gain `root` execution inside `<target>` when `qubesctl` later configures `<target>`.

### Steps to reproduce

1. Restore an untrusted backup via `qvm-backup-restore --paranoid-mode` containing an `AppVM` named `disp-mgmt-<target>` with `internal=1` and a custom `/rw/usrlocal/etc/qubes-rpc/qubes.SaltLinuxVM` handler.
2. Run `sudo qubesctl --skip-dom0 --targets=<target> --show-output test.ping` in `dom0`.

### Expected behavior

`qubesctl` creates a fresh clean management `DispVM` based on `management_dispvm` and never grants temporary `qubes.VMRootShell` policy or Salt pillars to a pre-existing qube.

### Actual behavior

`qubesctl` starts the restored `AppVM`, grants it `qubes.VMRootShell` (`user=root`) to `<target>`, copies `<target>`'s rendered Salt pillars to it, and runs its `/usr/local/etc/qubes-rpc/qubes.SaltLinuxVM` handler, which executes commands as `uid=0(root)` inside `<target>`.

### Additional information

Fix PR: `<PR_URL>` (carries the full explanation and live before/after/regression traces). Raw proof logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/421e24923fd42a511140716eb4c1ef1099fa18d6/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md

Written with AI assistance.
