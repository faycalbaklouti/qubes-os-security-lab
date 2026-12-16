BLOCKING: none

NON-BLOCKING:
- `vm-systemd/mount-dirs.sh:50` owns the boot reload. Removing it while retaining `exit 0` is the smallest fix, and the production diff does only that. | Keep the line. Without it, the false condition at line 47 would return failure to `vm-init.d/qubes-core-early:25`.
- `init/functions:290-298` owns the persistence flags. `vm-systemd/mount-dirs.sh:40,47` calls those helpers, and `home.mount:2` and `usr-local.mount:2` consume the flags. | No duplicated decision or scheduling logic. The context's reload count is incorrect: `vm-systemd/setup-minimal-vm:39` retains an unrelated reload for zram configuration.
- I searched `qubesagent/test_*.py` for command stubs, temporary directories and subprocess helpers. `test_tools.py:16-25,68-77` provides a temporary-directory pattern and subprocess diagnostics, but no reusable shell fixture. | Keep the shared fixture and the RPM entry at `rpm_spec/core-agent.spec.in:1110`, consistent with [#680](https://github.com/QubesOS/qubes-core-agent-linux/pull/680).
- `qubesagent/test_mount_dirs.py:36` pre-creates the call log. The setup scripts already append to it through the stub at line 9. | Delete the redundant initialization.
- `qubesagent/test_mount_dirs.py:53-64` tests observable behavior. The recorded runs show the reload test fails on base and after reversion. The SysV test passes throughout because it protects the existing exit status. | Keep both tests. Neither merely exercises a guard.
- Removing the reload also removes incidental discovery of template units linked into `/rw` after mounting. The commit message identifies this limitation. | Keep that qualification. No mount defaults, persistence conditions or existing tests change.

CHOICE: n/a
VERDICT: ship
