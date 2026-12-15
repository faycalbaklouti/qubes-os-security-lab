The agent doesn't work on Qubes 4.1 and later. For a call without an argument, qrexec appends an empty argument (`+`) to the service name, so the agent receives `QUBESRPC qubes.SshAgent+ <source>` ([qrexec-daemon.c](https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/daemon/qrexec-daemon.c#L1227-L1266), added for 4.1 in [QubesOS/qubes-core-qrexec@8462c4c](https://github.com/QubesOS/qubes-core-qrexec/commit/8462c4cb3cadd8bc39d601001f177758200b24e7)). That doesn't match the `qubes.SshAgent ` prefix, so every call from a qube is logged as `Wrong prefix` and `ssh-add` fails with `communication with agent failed`.

The check now uses `String.starts_with ~prefix:"QUBESRPC qubes.SshAgent"`. That accepts the new form and the old one, which a raw `qrexec-client` call from dom0 can still send. Without `String.sub`, a command shorter than the prefix (for example `user:id` from dom0) no longer raises `Invalid_argument`.

Refs #19. The length limit from #19 goes to ocaml-ssh-agent's parser instead.

### Tested

End to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, `qubes-core-qrexec-dom0-4.3.15`). The unikernel runs as a PVH qube with 32 MB and no network. A Fedora 44 qube (`openssh-clients-10.2p1`) uses it through this repository's `ssh-agent.socket` and `ssh-agent@.service`. Both images were built from this repository with mirage 4.11.2, mirage-qubes 2.1.0, ssh-agent 0.5.0 and OCaml 5.5.2, following qubes-mirage-firewall's Dockerfile.

| Test | `master` (`2ea4df8`) | this PR |
|---|---|---|
| `ssh-add` of an Ed25519 and an RSA key from a qube | `communication with agent failed` | both added, `ssh-add -l` lists both |
| `ssh-keygen -Y sign -U` with the key files deleted, then `-Y verify` | `Couldn't find key in agent` | `Good "file" signature` |
| list keys through `qubes.SshAgent+foo` | no reply | both keys |
| `ssh-add -d` | fails | removes the key |
| old form `qubes.SshAgent dom0` from dom0: list identities | works | works |
| `user:id` from dom0 | `uncaught exception: Invalid_argument("String.sub / Bytes.sub")` | `Wrong prefix`, exit code 0 as for any other wrong prefix |

On `master` the unikernel logs this for every call from the qube:

```text
[INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"
[INFO] [unikernel] Wrong prefix
```

Full record and scripts: PROOF_PERMALINK

<details><summary>master 2ea4df8 (qubes-ssh-agent.xen 2345246b...)</summary>

```text
================ PASS: base (e2e-r19-ssh-base) 2026-12-14T10:26:45Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-r19-ssh-base/vmlinuz",
2345246b5997666be71b6a985782ccd4e1cc6854c406c3c0fac4ff2a8114a481  /var/lib/qubes/vm-kernels/e2e-r19-ssh-base/vmlinuz
--- A. Client qube through the repository's ssh-agent.socket (qrexec-client-vm ... qubes.SshAgent)
1_initial_ssh_add_l: rc=1 out='error fetching identities: communication with agent failed'
2a_ssh_add_ed25519: rc=1 out='Could not add identity "/tmp/tmpre9j0m3u/id_ed25519": communication with agent failed'
2b_ssh_add_rsa2048: rc=1 out='Could not add identity "/tmp/tmpre9j0m3u/id_rsa": communication with agent failed'
3_after_add_ssh_add_l: rc=1 out='error fetching identities: communication with agent failed'
4_ssh_keygen_sign_agent_only: rc=255 out="Couldn't find key in agent"
5_ssh_keygen_verify_sig: SKIPPED(sign failed)
6_list_with_argument_qubes.SshAgent+foo: rc=0 reply=b''
7_ssh_add_d_rsa: rc=1 out='Could not remove identity "/tmp/tmpre9j0m3u/id_rsa.pub": communication with agent failed'
8_final_ssh_add_l: rc=1 out='error fetching identities: communication with agent failed'
alive_after_A: YES
--- B. Old command form from dom0 (qrexec-client 'user:QUBESRPC qubes.SshAgent dom0'): list identities
replies: IDENTITIES_ANSWER keys=0 comment_lengths=[]
legacy_list_rc=0
--- E. Command shorter than the prefix (qrexec-client 'user:id')
short_cmd_rc=255 alive_after_short_cmd=YES
--- F. Keys still loaded after E (client ssh-add -l)
error fetching identities: communication with agent failed
--- G. Unikernel console (new lines)
[2026-12-14 10:26:46] Logfile Opened
[2026-12-14 10:26:46] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-14 10:26:46]             |      ___|
[2026-12-14 10:26:46]   __|  _ \  |  _ \ __ \
[2026-12-14 10:26:46] \__ \ (   | | (   |  ) |
[2026-12-14 10:26:46] ____/\___/ _|\___/____/
[2026-12-14 10:26:46] Solo5: Bindings version v0.12.1
[2026-12-14 10:26:46] Solo5: Memory map: 32 MB addressable:
[2026-12-14 10:26:46] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-14 10:26:46] Solo5:       text @ (0x100000 - 0x33afff)
[2026-12-14 10:26:46] Solo5:     rodata @ (0x33b000 - 0x3bbfff)
[2026-12-14 10:26:46] Solo5:       data @ (0x3bc000 - 0x5aefff)
[2026-12-14 10:26:46] Solo5:       heap >= 0x5af000 < stack < 0x2000000
[2026-12-14 10:26:46] 2026-12-14T10:26:46-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-14 10:26:46] 2026-12-14T10:26:46-00:00: [INFO] [qubes.db] connected
[2026-12-14 10:26:46] 2026-12-14T10:26:46-00:00: [INFO] [unikernel] Starting...
[2026-12-14 10:26:46] 2026-12-14T10:26:46-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-14 10:26:47] 2026-12-14T10:26:47-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-14 10:26:47] 2026-12-14T10:26:47-00:00: [INFO] [unikernel] Ready to listen
[2026-12-14 10:26:47] 2026-12-14T10:26:47-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SetMonitorLayout+ dom0"
[2026-12-14 10:26:47] 2026-12-14T10:26:47-00:00: [INFO] [unikernel] Wrong prefix
[2026-12-14 10:26:47] 2026-12-14T10:26:47-00:00: [INFO] [qubes.db] got update: "/qubes-keyboard" = "xkb_keymap {\n\txkb_keycodes  { include \"evdev+aliases(qwerty)\"\t};\n\txkb_types     { include \"complete\"\t};\n\txkb_compat    { include \"complete\"\t};\n\txkb_symbols   { include \"pc+us+inet(evdev)\"\t};\n\txkb_geometry  { include \"pc(pc105)\"\t};\n};"
[2026-12-14 10:26:47] 2026-12-14T10:26:47-00:00: [INFO] [qubes.gui] client connected (screen size: 1024x768 depth: 24 mem: 3073x)
[2026-12-14 10:26:47] 2026-12-14T10:26:47-00:00: [INFO] [unikernel] GUI agent connected
2026-12-14T10:26:50-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Wrong prefix
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Wrong prefix
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Wrong prefix
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Wrong prefix
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Wrong prefix
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+foo e2e-r19-sshcli"
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Wrong prefix
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Wrong prefix
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Wrong prefix
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent dom0"
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Connection "user":"id"
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [WARNING] [qubes.rexec] uncaught exception: Invalid_argument("String.sub / Bytes.sub")
2026-12-14T10:26:50-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"
[2026-12-14 10:26:50] 2026-12-14T10:26:50-00:00: [INFO] [unikernel] Wrong prefix
```

</details>

<details><summary>this branch (qubes-ssh-agent.xen bf2d7741...)</summary>

```text
================ PASS: new (e2e-r19-ssh-new) 2026-12-14T10:26:51Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-r19-ssh-new/vmlinuz",
bf2d7741342134e86184d73a311f2bbd2f5c079d53b7be6cfcd1d19bd3b9595e  /var/lib/qubes/vm-kernels/e2e-r19-ssh-new/vmlinuz
--- A. Client qube through the repository's ssh-agent.socket (qrexec-client-vm ... qubes.SshAgent)
1_initial_ssh_add_l: rc=1 out='The agent has no identities.'
2a_ssh_add_ed25519: rc=0 out='Identity added: /tmp/tmpep20cfs5/id_ed25519 (e2e-ed25519)'
2b_ssh_add_rsa2048: rc=0 out='Identity added: /tmp/tmpep20cfs5/id_rsa (e2e-rsa)'
3_after_add_ssh_add_l: rc=0 out='2048 SHA256:Tkqksf1KgCIFtFNf/eZxEhfjXTUWhEtrvaPBiPlOVXc e2e-rsa (RSA)\n256 SHA256:aRh4hxtQQazanTgNzf1dAPorgRq1ArRycYjvTyMNReQ e2e-ed25519 (ED25519)'
4_ssh_keygen_sign_agent_only: rc=0 out='Signing file /tmp/tmpep20cfs5/msg.txt\nWrite signature to /tmp/tmpep20cfs5/msg.txt.sig'
5_ssh_keygen_verify_sig: rc=0 out='Good "file" signature for tester with ED25519 key SHA256:aRh4hxtQQazanTgNzf1dAPorgRq1ArRycYjvTyMNReQ'
6_list_with_argument_qubes.SshAgent+foo: rc=0 IDENTITIES_ANSWER keys=2
7_ssh_add_d_rsa: rc=0 out='Identity removed: /tmp/tmpep20cfs5/id_rsa.pub RSA (e2e-rsa)'
8_final_ssh_add_l: rc=0 out='256 SHA256:aRh4hxtQQazanTgNzf1dAPorgRq1ArRycYjvTyMNReQ e2e-ed25519 (ED25519)'
alive_after_A: YES
--- B. Old command form from dom0 (qrexec-client 'user:QUBESRPC qubes.SshAgent dom0'): list identities
replies: IDENTITIES_ANSWER keys=1 comment_lengths=[11]
legacy_list_rc=0
--- E. Command shorter than the prefix (qrexec-client 'user:id')
short_cmd_rc=0 alive_after_short_cmd=YES
--- F. Keys still loaded after E (client ssh-add -l)
256 SHA256:aRh4hxtQQazanTgNzf1dAPorgRq1ArRycYjvTyMNReQ e2e-ed25519 (ED25519)
--- G. Unikernel console (new lines)
[2026-12-14 10:26:54] Logfile Opened
[2026-12-14 10:26:54] Solo5: Xen console: port 0x2, ring @0x00000000FEFFF000
[2026-12-14 10:26:54]             |      ___|
[2026-12-14 10:26:54]   __|  _ \  |  _ \ __ \
[2026-12-14 10:26:54] \__ \ (   | | (   |  ) |
[2026-12-14 10:26:54] ____/\___/ _|\___/____/
[2026-12-14 10:26:54] Solo5: Bindings version v0.12.1
[2026-12-14 10:26:54] Solo5: Memory map: 32 MB addressable:
[2026-12-14 10:26:54] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-14 10:26:54] Solo5:       text @ (0x100000 - 0x33afff)
[2026-12-14 10:26:54] Solo5:     rodata @ (0x33b000 - 0x3bbfff)
[2026-12-14 10:26:54] Solo5:       data @ (0x3bc000 - 0x5aefff)
[2026-12-14 10:26:54] Solo5:       heap >= 0x5af000 < stack < 0x2000000
[2026-12-14 10:26:54] 2026-12-14T10:26:54-00:00: [INFO] [qubes.db] connecting to server...
[2026-12-14 10:26:54] 2026-12-14T10:26:54-00:00: [INFO] [qubes.db] connected
[2026-12-14 10:26:54] 2026-12-14T10:26:54-00:00: [INFO] [unikernel] Starting...
[2026-12-14 10:26:54] 2026-12-14T10:26:54-00:00: [INFO] [qubes.gui] waiting for client...
[2026-12-14 10:26:54] 2026-12-14T10:26:54-00:00: [INFO] [qubes.rexec] client connected, using protocol version 4
[2026-12-14 10:26:54] 2026-12-14T10:26:54-00:00: [INFO] [unikernel] Ready to listen
[2026-12-14 10:26:54] 2026-12-14T10:26:54-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SetMonitorLayout+ dom0"
[2026-12-14 10:26:54] 2026-12-14T10:26:54-00:00: [INFO] [unikernel] Wrong prefix
[2026-12-14 10:26:54] 2026-12-14T10:26:54-00:00: [INFO] [qubes.db] got update: "/qubes-keyboard" = "xkb_keymap {\n\txkb_keycodes  { include \"evdev+aliases(qwerty)\"\t};\n\txkb_types     { include \"complete\"\t};\n\txkb_compat    { include \"complete\"\t};\n\txkb_symbols   { include \"pc+us+inet(evdev)\"\t};\n\txkb_geometry  { include \"pc(pc105)\"\t};\n};"
[2026-12-14 10:26:54] 2026-12-14T10:26:54-00:00: [INFO] [qubes.gui] client connected (screen size: 1024x768 depth: 24 mem: 3073x)
[2026-12-14 10:26:54] 2026-12-14T10:26:54-00:00: [INFO] [unikernel] GUI agent connected
[2026-12-14 10:26:57] 2026-12-14T10:26:57-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"
[2026-12-14 10:26:57] 2026-12-14T10:26:57-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"
[2026-12-14 10:26:57] 2026-12-14T10:26:57-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"
[2026-12-14 10:26:57] 2026-12-14T10:26:57-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"
[2026-12-14 10:26:57] 2026-12-14T10:26:57-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"
[2026-12-14 10:26:57] 2026-12-14T10:26:57-00:00: [INFO] [ssh-agent] Signing using key e2e-ed25519
[2026-12-14 10:26:57] 2026-12-14T10:26:57-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+foo e2e-r19-sshcli"
[2026-12-14 10:26:57] 2026-12-14T10:26:57-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"
[2026-12-14 10:26:57] 2026-12-14T10:26:57-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"
[2026-12-14 10:26:58] 2026-12-14T10:26:58-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent dom0"
[2026-12-14 10:26:58] 2026-12-14T10:26:58-00:00: [INFO] [unikernel] Connection "user":"id"
[2026-12-14 10:26:58] 2026-12-14T10:26:58-00:00: [INFO] [unikernel] Wrong prefix
[2026-12-14 10:26:58] 2026-12-14T10:26:58-00:00: [INFO] [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"
```

</details>

Written with AI assistance.
