The agent doesn't work on Qubes 4.1 and later. qrexec now sends the command as `QUBESRPC qubes.SshAgent+ <source>`, which doesn't match the `qubes.SshAgent ` prefix, so every request is logged as `Wrong prefix` and `ssh-add` fails with `communication with agent failed`. The check now uses `String.starts_with ~prefix:"QUBESRPC qubes.SshAgent"`, which accepts both forms. It also never calls `String.sub`, so a command shorter than the prefix (for example `user:id` sent from dom0) no longer raises `Invalid_argument`. Fixes #19.

The same commit bounds the message length. The parser buffers whatever length a message header announces, so one large header from a qube that the policy lets use the agent makes it run out of memory, and loaded keys are lost. A message longer than OpenSSH's limit (`AGENT_MAX_LEN`, 256 KiB) is now rejected when its 4-byte header arrives. This is a 4-line wrapper around `Ssh_agent.Parse.ssh_agentc_message` in `unikernel.ml`. The check would fit better in ocaml-ssh-agent's parser, where the length is read; I can move it there if you prefer.

It conflicts with #18 on neighbouring lines of `unikernel.ml`. If you merge #18 first, I'll rebase this on it.

### Tested

End to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, `qubes-core-qrexec-dom0-4.3.15`). The unikernel runs as a PVH qube with 32 MB and no network. A Fedora 44 qube (`openssh-clients-10.2p1`) uses it through this repository's `ssh-agent.socket` and `ssh-agent@.service`.

| Test | `master` (`55e9580e...`) | this PR (`93d37a92...`) |
|---|---|---|
| `ssh-add` of an Ed25519 and an RSA key over Qubes 4.3 qrexec | `communication with agent failed` | both added, `ssh-add -l` lists both |
| `ssh-keygen -Y sign -U` with the key files deleted, then `-Y verify` | `Couldn't find key in agent` | `Good "file" signature` |
| `ssh-add -d` | fails | removes the key |
| old command form `qubes.SshAgent dom0`: list identities | works | works |
| add a key whose message is exactly 262,144 bytes | accepted | accepted |
| same with 262,145 bytes | accepted | rejected, connection closed, exit code 1 |
| 40 MiB length header, then 25 MiB of data | `uncaught exception: Out of memory` | rejected on the header, keys still loaded |
| `user:id` (command shorter than the prefix) | `uncaught exception: Invalid_argument("String.sub / Bytes.sub")` | `Wrong prefix`, exit code 0 as for any other wrong prefix |

Both images were built with the same pinned toolchain as before (Debian bookworm snapshot, opam-repository `e3ee7cd0`, OCaml 4.14.1, `make tar`). The `master` build gives `55e9580e...` again. Full record and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0dbef8665341b639fc1bbee240e1522edf7f7fbe/proofs/reynir__qubes-mirage-ssh-agent__20-mv2/README.md

<details><summary>master d25eb2a (55e9580e)</summary>

```text
$ run_ssh.sh   # pass base
================ PASS: base (e2e-mv2-ssh-base) 2026-12-12T14:41:21Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2-ssh-base/vmlinuz",
55e9580e31f40cbe0836dcb5bb3dacbe907b43e6f792c463178f7102464a4097  /var/lib/qubes/vm-kernels/e2e-mv2-ssh-base/vmlinuz
--- A. Qubes 4.3 client via systemd ssh-agent.socket (qubes.SshAgent+)
1_initial_ssh_add_l: rc=1 out='error fetching identities: communication with agent failed'
2a_ssh_add_ed25519: rc=1 out='Could not add identity "/tmp/tmpfx6n4zt8/id_ed25519": communication with agent failed'
2b_ssh_add_rsa2048: rc=1 out='Could not add identity "/tmp/tmpfx6n4zt8/id_rsa": communication with agent failed'
3_after_add_ssh_add_l: rc=1 out='error fetching identities: communication with agent failed'
4_ssh_keygen_sign_agent_only: rc=255 out="Couldn't find key in agent"
5_ssh_keygen_verify_sig: SKIPPED(sign failed)
6_oversized_256MiB_frame_q43: rc=0 stdout_len=0
7_post_oversize_ssh_add_l: rc=1 out='error fetching identities: communication with agent failed'
8_regression_ssh_add_d_rsa: rc=1 out='Could not remove identity "/tmp/tmpfx6n4zt8/id_rsa.pub": communication with agent failed'
alive_after_A: YES
--- B. Legacy prefix (qubes.SshAgent dom0): list identities still works
 00 00 00 05 0c 00 00 00 00
legacy_list_rc=0
--- C. Legacy prefix, 40 MiB length header + 25 MiB streamed
oversize_rc=255 alive_after_oversize: YES
--- E. Short command (user:id)
short_cmd_rc=255 alive_after_short_cmd=YES
--- F. Keys still loaded (client ssh-add -l)
error fetching identities: communication with agent failed
--- D. Add a key whose ADD_IDENTITY message is exactly 262144 bytes (the limit), then 262145 bytes
replies: SUCCESS, IDENTITIES_ANSWER keys=1 comment_lengths=[262020]
len=262144 rc=0 alive=YES
replies: SUCCESS, IDENTITIES_ANSWER keys=2 comment_lengths=[262021, 262020]
len=262145 rc=0 alive=YES
--- G. Unikernel console (new lines)
Logfile Opened
Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 14:41:22]             |      ___|
[2026-12-12 14:41:22]   __|  _ \  |  _ \ __ \
[2026-12-12 14:41:22] \__ \ (   | | (   |  ) |
[2026-12-12 14:41:22] ____/\___/ _|\___/____/
[2026-12-12 14:41:22] Solo5: Bindings version v0.7.5
[2026-12-12 14:41:22] Solo5: Memory map: 32 MB addressable:
[2026-12-12 14:41:22] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 14:41:22] Solo5:       text @ (0x100000 - 0x332fff)
[2026-12-12 14:41:22] Solo5:     rodata @ (0x333000 - 0x3a0fff)
[2026-12-12 14:41:22] Solo5:       data @ (0x3a1000 - 0x4fefff)
[2026-12-12 14:41:22] Solo5:       heap >= 0x4ff000 < stack < 0x2000000
[2026-12-12 14:41:22] 2026-12-12 14:41:22 -00:00: INF [qubes.db] connecting to server...
[2026-12-12 14:41:22] 2026-12-12 14:41:22 -00:00: INF [qubes.db] connected
[2026-12-12 14:41:22] 2026-12-12 14:41:22 -00:00: INF [unikernel] Starting...
[2026-12-12 14:41:22] 2026-12-12 14:41:22 -00:00: INF [qubes.rexec] waiting for client...
[2026-12-12 14:41:22] 2026-12-12 14:41:22 -00:00: INF [qubes.gui] waiting for client...
[2026-12-12 14:41:22] 2026-12-12 14:41:22 -00:00: INF [qubes.rexec] client connected, using protocol version 3
[2026-12-12 14:41:22] 2026-12-12 14:41:22 -00:00: INF [unikernel] Ready to listen
[2026-12-12 14:41:25] 2026-12-12 14:41:25 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:25] 2026-12-12 14:41:25 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 14:41:25] 2026-12-12 14:41:25 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:25] 2026-12-12 14:41:25 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 14:41:25] 2026-12-12 14:41:25 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:25] 2026-12-12 14:41:25 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 14:41:25] 2026-12-12 14:41:25 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:25] 2026-12-12 14:41:25 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 14:41:25] 2026-12-12 14:41:25 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:25] 2026-12-12 14:41:25 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 14:41:25] 2026-12-12 14:41:25 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:25] 2026-12-12 14:41:25 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 14:41:26] 2026-12-12 14:41:26 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:26] 2026-12-12 14:41:26 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 14:41:26] 2026-12-12 14:41:26 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:26] 2026-12-12 14:41:26 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 14:41:26] 2026-12-12 14:41:26 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent dom0"
[2026-12-12 14:41:26] 2026-12-12 14:41:26 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent dom0"
[2026-12-12 14:41:26] 2026-12-12 14:41:26 -00:00: WRN [qubes.rexec] uncaught exception: Out of memory
[2026-12-12 14:41:26] 2026-12-12 14:41:26 -00:00: INF [unikernel] Connection "user":"id"
[2026-12-12 14:41:26] 2026-12-12 14:41:26 -00:00: WRN [qubes.rexec] uncaught exception: Invalid_argument("String.sub / Bytes.sub")
[2026-12-12 14:41:26] 2026-12-12 14:41:26 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:26] 2026-12-12 14:41:26 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 14:41:26] 2026-12-12 14:41:26 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent dom0"
[2026-12-12 14:41:29] 2026-12-12 14:41:29 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent dom0"
```

</details>

<details><summary>this branch 4ca0c4d (93d37a92)</summary>

```text
$ run_ssh.sh   # pass new
================ PASS: new (e2e-mv2-ssh-new) 2026-12-12T14:41:33Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-mv2-ssh-new/vmlinuz",
93d37a92efb9360da6f59f80fb85908a5461b5c642a81862e36b4a74ba2c7005  /var/lib/qubes/vm-kernels/e2e-mv2-ssh-new/vmlinuz
--- A. Qubes 4.3 client via systemd ssh-agent.socket (qubes.SshAgent+)
1_initial_ssh_add_l: rc=1 out='The agent has no identities.'
2a_ssh_add_ed25519: rc=0 out='Identity added: /tmp/tmprxe2n9pe/id_ed25519 (e2e-ed25519)'
2b_ssh_add_rsa2048: rc=0 out='Identity added: /tmp/tmprxe2n9pe/id_rsa (e2e-rsa)'
3_after_add_ssh_add_l: rc=0 out='2048 SHA256:BusYQcz5p0CB/4w6ppj73cHifk0NdfmHwHniuMFL6+w e2e-rsa (RSA)\n256 SHA256:oD4rAgbyIiLyiIXUDJ2YGy24gR8QoMp89g3BkxOKmV8 e2e-ed25519 (ED25519)'
4_ssh_keygen_sign_agent_only: rc=0 out='Signing file /tmp/tmprxe2n9pe/msg.txt\nWrite signature to /tmp/tmprxe2n9pe/msg.txt.sig'
5_ssh_keygen_verify_sig: rc=0 out='Good "file" signature for tester with ED25519 key SHA256:oD4rAgbyIiLyiIXUDJ2YGy24gR8QoMp89g3BkxOKmV8'
6_oversized_256MiB_frame_q43: rc=1 stdout_len=0
7_post_oversize_ssh_add_l: rc=0 out='2048 SHA256:BusYQcz5p0CB/4w6ppj73cHifk0NdfmHwHniuMFL6+w e2e-rsa (RSA)\n256 SHA256:oD4rAgbyIiLyiIXUDJ2YGy24gR8QoMp89g3BkxOKmV8 e2e-ed25519 (ED25519)'
8_regression_ssh_add_d_rsa: rc=0 out='Identity removed: /tmp/tmprxe2n9pe/id_rsa.pub RSA (e2e-rsa)'
alive_after_A: YES
--- B. Legacy prefix (qubes.SshAgent dom0): list identities still works
 00 00 00 4b 0c 00 00 00 01 00 00 00 33 00 00 00
 0b 73 73 68 2d 65 64 32 35 35 31 39 00 00 00 20
legacy_list_rc=0
--- C. Legacy prefix, 40 MiB length header + 25 MiB streamed
oversize_rc=1 alive_after_oversize: YES
--- E. Short command (user:id)
short_cmd_rc=0 alive_after_short_cmd=YES
--- F. Keys still loaded (client ssh-add -l)
256 SHA256:oD4rAgbyIiLyiIXUDJ2YGy24gR8QoMp89g3BkxOKmV8 e2e-ed25519 (ED25519)
--- D. Add a key whose ADD_IDENTITY message is exactly 262144 bytes (the limit), then 262145 bytes
replies: SUCCESS, IDENTITIES_ANSWER keys=2 comment_lengths=[262020, 11]
len=262144 rc=0 alive=YES
replies: none
len=262145 rc=1 alive=YES
--- G. Unikernel console (new lines)
[2026-12-12 14:41:35] Logfile Opened
[2026-12-12 14:41:35] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-12 14:41:35]             |      ___|
[2026-12-12 14:41:35]   __|  _ \  |  _ \ __ \
[2026-12-12 14:41:35] \__ \ (   | | (   |  ) |
[2026-12-12 14:41:35] ____/\___/ _|\___/____/
[2026-12-12 14:41:35] Solo5: Bindings version v0.7.5
[2026-12-12 14:41:35] Solo5: Memory map: 32 MB addressable:
[2026-12-12 14:41:35] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 14:41:35] Solo5:       text @ (0x100000 - 0x332fff)
[2026-12-12 14:41:35] Solo5:     rodata @ (0x333000 - 0x3a0fff)
[2026-12-12 14:41:35] Solo5:       data @ (0x3a1000 - 0x4fefff)
[2026-12-12 14:41:35] Solo5:       heap >= 0x4ff000 < stack < 0x2000000
[2026-12-12 14:41:35] 2026-12-12 14:41:35 -00:00: INF [qubes.db] connecting to server...
[2026-12-12 14:41:35] 2026-12-12 14:41:35 -00:00: INF [qubes.db] connected
[2026-12-12 14:41:35] 2026-12-12 14:41:35 -00:00: INF [unikernel] Starting...
[2026-12-12 14:41:35] 2026-12-12 14:41:35 -00:00: INF [qubes.rexec] waiting for client...
[2026-12-12 14:41:35] 2026-12-12 14:41:35 -00:00: INF [qubes.gui] waiting for client...
[2026-12-12 14:41:35] 2026-12-12 14:41:35 -00:00: INF [qubes.rexec] client connected, using protocol version 3
[2026-12-12 14:41:35] 2026-12-12 14:41:35 -00:00: INF [unikernel] Ready to listen
[2026-12-12 14:41:38] 2026-12-12 14:41:38 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:38] 2026-12-12 14:41:38 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:38] 2026-12-12 14:41:38 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:38] 2026-12-12 14:41:38 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:38] 2026-12-12 14:41:38 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:38] 2026-12-12 14:41:38 -00:00: INF [ssh-agent] Signing using key e2e-ed25519
[2026-12-12 14:41:38] 2026-12-12 14:41:38 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:38] 2026-12-12 14:41:38 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:38] 2026-12-12 14:41:38 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:38] 2026-12-12 14:41:38 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent dom0"
[2026-12-12 14:41:38] 2026-12-12 14:41:38 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent dom0"
[2026-12-12 14:41:38] 2026-12-12 14:41:38 -00:00: INF [unikernel] Connection "user":"id"
[2026-12-12 14:41:38] 2026-12-12 14:41:38 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 14:41:38] 2026-12-12 14:41:38 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"
[2026-12-12 14:41:38] 2026-12-12 14:41:38 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent dom0"
[2026-12-12 14:41:41] 2026-12-12 14:41:41 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent dom0"
```

</details>

Written with AI assistance.
