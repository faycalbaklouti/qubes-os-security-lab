BLOCKING:
- `tests/splitssh/tests.py:294`, the NUL-byte case in `test_090` | The preceding iteration leaves a symlink to `/nonexistent`. The `printf` redirection follows it. Replaying the three setup commands locally as `nobody` returned 0, 0 and 2 (`Permission denied`). The assertion at line 297 fails before `reload` runs. | Remove this case from the shared sequence. Keep the mode-000 and dangling-link cases. The separate harness already exercises NUL rejection in both modes.

NON-BLOCKING:
- The smallest fix is to read existing option files as the vault user and reject the affected key on read failure, as [DemiMarie requested](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3#issuecomment-7707738891). The diff also changes option parsing and service diagnostics. | Keep the shared loader and its packaging.
- `src/load-keys:35-60` owns the scan and failure policy. `is_private_key()` at lines 13-20 filters candidates, `read_options()` at lines 23-32 reads options, and lines 45-56 invoke `ssh-add`. `src/split-ssh:78` and `src/start-agent:37-38` delegate to it. | No duplicate loading loop remains. The existing check at `src/split-ssh:48` validates enrollment input separately.
- I searched for `ssh-add-option`, `PRIVATE KEY-----`, `load_from_dir`, `runuser`, `wait_for` and `ssh_add`. The existing service uses `runuser` at `src/start-agent:28`. `SplitSSHBase` supplies the key, sockets and `ssh_add()` at `tests/splitssh/tests.py:37-61,127-134`. | Keep the single polling loop at lines 89-94, shared by the socket, key and journal waits at lines 97, 112 and 325.
- Tests 080, 090 and 100 check signing, reload failure and service continuation respectively. None merely exercises a guard. | Keep all three tests, subject to the setup correction above. Existing socket checks retain their timeout and failure message.
- `src/load-keys:29,45,51,57-59` replaces shell field splitting and pathname expansion with byte splitting and literal arguments, uses Python sorting, and reports an empty directory even in service mode. `src/start-agent:37-38` also exposes `ssh-add` diagnostics. | The CLI still stops at the first failure, and the service continues. No agent-name rule, policy default or existing test assertion changes.

CHOICE: n/a

VERDICT: shrink
