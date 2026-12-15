# Live thread as read from the GitHub snapshot (taken 2026-12-15T13:08Z)

URL: https://github.com/BawdyAnarchist/quBSD/issues/13
Title: Jail-controlled /compat names and master.passwd shell reach host-root eval, plus stuck modifier paste gate in xephyr-xclip [sec:high]
State: OPEN
Linked items: [{"source":{"url":"https://github.com/BawdyAnarchist/quBSD/pull/14","state":"OPEN"}}]

## Current body (verbatim)

Six cross-boundary host-isolation bugs in `quBSD` (`7e92efc6`):

1. `qb-cmd` (`query_cell_shell`) passes the jail's `/etc/master.passwd` shell field to host-root `eval`.
2. `exec.poststart` passes jail-controlled `/compat/*` directory names (including multiline names) to host-root `eval` and runs `chflags` without `-h`.
3. `c_code/xephyr-xclip.c:769-774` sets `ctrl_dn = 1` and `shift_dn = 1` on `XI_RawKeyRelease`, leaving the paste gate stuck open so a plain `'v'` or `Insert` in an untrusted jail can trigger paste.
4. `qb-cmd` runs host `xrdb -merge` without `-nocpp` or symlink rejection on jail `~/.Xresources`.
5. `exec.created` writes `$_r_mnt/etc/resolvconf.conf` outside `chroot` (symlink clobber on host).
6. `ops.sh` mounts untrusted VM zvols `-o rw` without `nosuid,noexec`.

Tested patch (FreeBSD POSIX `sh` + Clang ASan/UBSan `4/4` + shell `6/6` + multiline `/compat` tests pass; not booted on FreeBSD):
- [52-quBSD-host-command-and-clipboard-v2.diff](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f3f90a5/patches/verified/ecosystem-xenstored-20261211/52-quBSD-host-command-and-clipboard-v2.diff)

Full output of the tests mentioned above (verbatim; only lab host names removed):

<details><summary>C harness, current</summary>

POSIX sh and Clang ASan/UBSan harnesses on Linux; not booted on FreeBSD.

```text
[FAIL] T1a_ctrl_release_resets_modifier: g_clip.ctrl_dn=1 after XI_RawKeyRelease (stuck at 1!)
[FAIL] T1b_plain_v_must_not_open_paste_gate: plain 'v' armed g_clip.t_paste=726483468 without Ctrl held!
[FAIL] T1c_shift_release_blocks_plain_insert: shift_dn=1 t_paste=726483468
[FAIL] T1d_genuine_ctrl_v_arms_paste_and_releases: t_paste=726483468 ctrl_dn=1
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/BawdyAnarchist__quBSD__issue-13/qubsd-v0-c-test.log

</details>

<details><summary>Shell tests, current</summary>

```text
[FAIL] T2_exec_poststart_compat_no_host_eval_injection: untrusted jail /compat/$(...) directory executed command as host root!
[FAIL] T3_qb_cmd_passwd_shell_no_host_eval_injection: untrusted jail master.passwd shell broke out of jexec eval on host!
[FAIL] T4a_qb_cmd_rejects_xresources_symlink: _resolve_xresources accepted symlink pointing to host file!
[FAIL] T4b_qb_cmd_xrdb_uses_nocpp: qb-cmd invokes host xrdb without -nocpp (#include host file leak!)
[FAIL] T5a_exec_created_no_host_symlink_clobber: exec.created overwrote host file via jail /etc/resolvconf.conf symlink!
[FAIL] T5b_ops_vm_persist_mount_nosuid_noexec: op_mount_vm_persist mounts untrusted VM zvols rw without nosuid,noexec
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/BawdyAnarchist__quBSD__issue-13/qubsd-v0-original-shell-tests.log

</details>

<details><summary>C harness, with the fix</summary>

```text
[PASS] T1a_ctrl_release_resets_modifier
[PASS] T1b_plain_v_must_not_open_paste_gate
[PASS] T1c_shift_release_blocks_plain_insert
[PASS] T1d_genuine_ctrl_v_arms_paste_and_releases
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/BawdyAnarchist__quBSD__issue-13/qubsd-v2-c-test.log

</details>

<details><summary>Multiline /compat, with the fix</summary>

```text
PASS: multiline /compat name was rejected before host eval
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/BawdyAnarchist__quBSD__issue-13/qubsd-v2-multiline.log

</details>

<details><summary>Shell tests, with the fix</summary>

```text
[PASS] T2_exec_poststart_compat_no_host_eval_injection
[PASS] T3_qb_cmd_passwd_shell_no_host_eval_injection
[PASS] T4a_qb_cmd_rejects_xresources_symlink
[PASS] T4b_qb_cmd_xrdb_uses_nocpp
[PASS] T5a_exec_created_no_host_symlink_clobber
[PASS] T5b_ops_vm_persist_mount_nosuid_noexec
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/BawdyAnarchist__quBSD__issue-13/qubsd-v2-original-shell-tests.log

</details>

Written with AI assistance.


## Comments

### Comment by faycalbaklouti at 2026-12-12T16:28:12Z

Thanks for the fixes on 12 Dec. I checked each item against `main` at `ff1a077` on FreeBSD 14.5:

| # | Item | Status on `ff1a077` |
|---|---|---|
| 1 | `master.passwd` shell reaches host `eval` | fixed (`assert_shell`, b934f99..ead4e21) |
| 2 | `/compat` names reach host `eval` | names fixed (`ff1a077`); see the question below |
| 3 | `xephyr-xclip` Ctrl/Shift stuck after release | still open, #14 is now just this two-line fix |
| 4 | host `xrdb` reads the jail's `.Xresources` | fixed (`jexec ... cat` + `-nocpp`, 2f23ecd) |
| 5 | `exec.created` writes `resolvconf.conf` from the host | fixed (`jexec`, e1a07c9) |
| 6 | VM zvols mounted without `nosuid,noexec` | unchanged; only hardening, your call |

The host `eval` items that made this `[sec:high]` are fixed. What's left here is low priority.

One question about item 2. `exec.poststart` still runs `chflags -fR schg` on the host through paths inside the jail root. `-R` doesn't follow a symlink at the end of the path, but it does follow one in the middle. If root in a rootjail replaces `/compat` or `/usr/local` with an absolute symlink, appjails cloned from it make the host flag host directories. Here 0base pointed `/compat` and `/usr/local` at `/var/q14host/...`, and then `work` was started:

```text
$ qb cmd -y -r 0base "rm -rf /compat /usr/local; ln -s /var/q14host/compatroot /compat; ln -s /var/q14host/native /usr/local"
$ qb cmd -y -r work "sysctl -n security.jail.jailed"
drwxr-xr-x  2 root wheel schg,uarch 3 Dec 12 16:10 /var/q14host/compatroot/x/bin
drwxr-xr-x  2 root wheel schg,uarch 3 Dec 12 16:10 /var/q14host/native/lib
$ echo change >> /var/q14host/native/lib/hostfile   (as host root)
cannot create /var/q14host/native/lib/hostfile: Operation not permitted
```

The only effect I saw is host files becoming immutable until host root clears the flag. There was no code execution and nothing was read. A check like `[ -L "$R_MNT/compat" ]` would close the `/compat` case. The native paths, and a running jail swapping a symlink between the check and `chflags`, need a different approach. That could mean setting the flags before `/etc/rc` starts the jail's processes, or from inside the jail. Which direction would you prefer? Or is this acceptable for rootjails, since they're trusted templates anyway?

Record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/05c121f10b0fbd61e8dc7a9573707b7250bbc657/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md

Written with AI assistance.

