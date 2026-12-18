# quBSD#13: harness tests fail on the reported commit and pass with the patch

Ten harness tests for the six bugs of the first quBSD#13 report fail on unpatched quBSD and pass with the audit's patch. Two more tests with the patch check that a multiline `/compat` name is refused and that valid commands still run. The harnesses are POSIX sh tests and a Clang ASan/UBSan test program, run on Linux, so quBSD was not booted on FreeBSD for these logs.

The `v0` logs cover the reported commit `7e92efc6`. The `v2` logs come from the same harnesses with the patch [`52-quBSD-host-command-and-clipboard-v2.diff`](../../patches/verified/ecosystem-xenstored-20261211/52-quBSD-host-command-and-clipboard-v2.diff).

Issue: [BawdyAnarchist/quBSD#13](https://github.com/BawdyAnarchist/quBSD/issues/13), open on 18 December 2026. Upstream fixed most of these bugs in its own commits on 12 December 2026, and the issue now describes only the clipboard bug, which [BawdyAnarchist/quBSD#14](https://github.com/BawdyAnarchist/quBSD/pull/14) fixes. The audit's [comment of 12 December](https://github.com/BawdyAnarchist/quBSD/issues/13#issuecomment-7655564174) gives the state of each item on `ff1a077`.

## Result

| Tests | Without the patch, `v0` | With the patch, `v2` |
|---|---|---|
| C harness, T1a to T1d | 4 of 4 fail | 4 of 4 pass |
| Shell tests, T2 to T5b | 6 of 6 fail | 6 of 6 pass |
| Multiline `/compat` name | not run | passes |
| Valid native and compat commands | not run | passes |

The failure messages without the patch name each bug. From [`qubsd-v0-c-test.log`](qubsd-v0-c-test.log):

```text
[FAIL] T1a_ctrl_release_resets_modifier: g_clip.ctrl_dn=1 after XI_RawKeyRelease (stuck at 1!)
[FAIL] T1b_plain_v_must_not_open_paste_gate: plain 'v' armed g_clip.t_paste=726483468 without Ctrl held!
[FAIL] T1c_shift_release_blocks_plain_insert: shift_dn=1 t_paste=726483468
[FAIL] T1d_genuine_ctrl_v_arms_paste_and_releases: t_paste=726483468 ctrl_dn=1
```

From [`qubsd-v0-original-shell-tests.log`](qubsd-v0-original-shell-tests.log):

```text
[FAIL] T2_exec_poststart_compat_no_host_eval_injection: untrusted jail /compat/$(...) directory executed command as host root!
[FAIL] T3_qb_cmd_passwd_shell_no_host_eval_injection: untrusted jail master.passwd shell broke out of jexec eval on host!
[FAIL] T4a_qb_cmd_rejects_xresources_symlink: _resolve_xresources accepted symlink pointing to host file!
[FAIL] T4b_qb_cmd_xrdb_uses_nocpp: qb-cmd invokes host xrdb without -nocpp (#include host file leak!)
[FAIL] T5a_exec_created_no_host_symlink_clobber: exec.created overwrote host file via jail /etc/resolvconf.conf symlink!
[FAIL] T5b_ops_vm_persist_mount_nosuid_noexec: op_mount_vm_persist mounts untrusted VM zvols rw without nosuid,noexec
```

With the patch, each of these lines reads `[PASS]` followed by the test name.

## Not covered

- A boot of quBSD on FreeBSD. These harnesses ran on Linux.
- The live FreeBSD 14.5 test of the clipboard fix. It is in the [rebased quBSD#14 record](../BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md).

## Files

The files are unchanged copies from the test run, with no lab host names, addresses or instance IDs in them.

| File | Bytes | What it holds |
|---|---|---|
| [`qubsd-v0-c-test.log`](qubsd-v0-c-test.log) | 354 | C harness, `v0` |
| [`qubsd-v0-original-shell-tests.log`](qubsd-v0-original-shell-tests.log) | 696 | shell tests, `v0` |
| [`qubsd-v2-c-test.log`](qubsd-v2-c-test.log) | 179 | C harness, `v2` |
| [`qubsd-v2-multiline.log`](qubsd-v2-multiline.log) | 59 | multiline name, `v2` |
| [`qubsd-v2-original-shell-tests.log`](qubsd-v2-original-shell-tests.log) | 281 | shell tests, `v2` |
| [`qubsd-v2-valid-commands.log`](qubsd-v2-valid-commands.log) | 81 | valid commands, `v2` |

Models used: test runs by a model that no record names, publication of the logs by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
