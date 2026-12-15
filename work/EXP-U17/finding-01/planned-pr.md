Title: Validate or recreate disp-mgmt qube before granting policy [sec:mid]

`ManageVM.salt_call()` reuses `self.app.domains['disp-mgmt-' + self.vm.name][:31]` without checking whether that domain is actually an internal management `DispVM` based on `self.mgmt_template`. If an untrusted backup restored in `--paranoid-mode` (where `85-admin-backup-restore.policy` allows creating hidden `AppVM`s) includes or creates an `AppVM` named `disp-mgmt-<target>`, a later `qubesctl` run grants that `AppVM` `qubes.VMRootShell` (`user=root`) into `<target>`, copies `<target>`'s rendered Salt pillars into it, and runs `/usr/local/etc/qubes-rpc/qubes.SaltLinuxVM` from its persistent `private` volume.

Check any pre-existing `disp-mgmt-<target>` domain before writing `/run/qubes/policy.d/30-qubesctl-salt.policy`. Refuse domains that are not internal `DispVM`s matching `self.mgmt_template` or are already running, and delete stale halted internal management `DispVM`s from interrupted runs before creating a fresh `DispVM`.

### Verification
- Unit/regression tests (`finding-01/poc/test_finding_01.py`): verified pre-fix failure and post-fix pass on `f3619c8`.
- Pending before opening PR (Rule 6a): live Qubes OS 4.3.2 `dom0` `qubesctl` end-to-end run (`EXP-U17-ver`) + tracker proof permalink.

Written with AI assistance.
