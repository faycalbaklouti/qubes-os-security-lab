<details><summary>Environment and versions</summary>

```text
date_utc: 2026-12-12T10:16:44Z
pr: reynir/qubes-mirage-ssh-agent#20
base_sha: d25eb2a709c2f07b19a43077f5610502f784e0a0
head_sha: 8fda120b1868131168acc32e71bce70971f9dd11
dom0_uname: 6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-hypervisor-4.19.6-7.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
openssh-clients-10.2p1-16.fc44.x86_64
qubes-core-qrexec-4.3.15-1.fc44.x86_64
python3-3.14.10-2.fc44.x86_64
```

</details>

<details><summary>Before: master d25eb2a7 (qubes-ssh-agent.xen 55e9580e...)</summary>

```text
================ PASS: base (e2e-l6-ssh-base) 2026-12-12T10:17:02Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-l6-ssh-base/vmlinuz",
55e9580e31f40cbe0836dcb5bb3dacbe907b43e6f792c463178f7102464a4097  /var/lib/qubes/vm-kernels/e2e-l6-ssh-base/vmlinuz
--- A. Qubes 4.3 client via systemd ssh-agent.socket (qubes.SshAgent+) ---
1_initial_ssh_add_l: rc=1 out='error fetching identities: communication with agent failed'
2a_ssh_add_ed25519: rc=1 out='Could not add identity "/tmp/tmp5q1oueeu/id_ed25519": communication with agent failed'
2b_ssh_add_rsa2048: rc=1 out='Could not add identity "/tmp/tmp5q1oueeu/id_rsa": communication with agent failed'
3_after_add_ssh_add_l: rc=1 out='error fetching identities: communication with agent failed'
4_ssh_keygen_sign_agent_only: rc=255 out="Couldn't find key in agent"
5_ssh_keygen_verify_sig: SKIPPED(sign failed)
6_oversized_256MiB_frame_q43: rc=0 stdout_len=0
7_post_oversize_ssh_add_l: rc=1 out='error fetching identities: communication with agent failed'
8_regression_ssh_add_d_rsa: rc=1 out='Could not remove identity "/tmp/tmp5q1oueeu/id_rsa.pub": communication with agent failed'
--- B. Legacy space-prefix oversized 25 MiB SSH-agent stream (OOM check on 32 MB unikernel) ---
legacy_oversize_25MiB_rc=255
alive_after_oversize: YES
--- C. Short command (< 24 bytes: user:id via qrexec-client) ---
short_cmd_rc=255 alive_after_short_cmd=YES
--- D. Final key persistence check from client ---
error fetching identities: communication with agent failed
--- E. Unikernel console ---
[2026-12-12 10:17:05] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 10:17:05] Solo5:       text @ (0x100000 - 0x332fff)
[2026-12-12 10:17:05] Solo5:     rodata @ (0x333000 - 0x3a0fff)
[2026-12-12 10:17:05] Solo5:       data @ (0x3a1000 - 0x4fefff)
[2026-12-12 10:17:05] Solo5:       heap >= 0x4ff000 < stack < 0x2000000
[2026-12-12 10:17:05] 2026-12-12 10:17:05 -00:00: INF [qubes.db] connecting to server...
[2026-12-12 10:17:05] 2026-12-12 10:17:05 -00:00: INF [qubes.db] connected
[2026-12-12 10:17:05] 2026-12-12 10:17:05 -00:00: INF [unikernel] Starting...
[2026-12-12 10:17:05] 2026-12-12 10:17:05 -00:00: INF [qubes.rexec] waiting for client...
[2026-12-12 10:17:05] 2026-12-12 10:17:05 -00:00: INF [qubes.gui] waiting for client...
[2026-12-12 10:17:05] 2026-12-12 10:17:05 -00:00: INF [qubes.rexec] client connected, using protocol version 3
[2026-12-12 10:17:05] 2026-12-12 10:17:05 -00:00: INF [unikernel] Ready to listen
[2026-12-12 10:17:07] 2026-12-12 10:17:07 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:07] 
[2026-12-12 10:17:07] 2026-12-12 10:17:07 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 10:17:07] 2026-12-12 10:17:07 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:07] 
[2026-12-12 10:17:07] 2026-12-12 10:17:07 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 10:17:07] 2026-12-12 10:17:07 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:07] 
[2026-12-12 10:17:07] 2026-12-12 10:17:07 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 10:17:07] 2026-12-12 10:17:07 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:07] 
[2026-12-12 10:17:07] 2026-12-12 10:17:07 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 10:17:07] 2026-12-12 10:17:07 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:07] 
[2026-12-12 10:17:07] 2026-12-12 10:17:07 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 10:17:07] 2026-12-12 10:17:07 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:07] 
[2026-12-12 10:17:07] 2026-12-12 10:17:07 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 10:17:07] 2026-12-12 10:17:07 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:07] 
[2026-12-12 10:17:07] 2026-12-12 10:17:07 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 10:17:07] 2026-12-12 10:17:07 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:07] 
[2026-12-12 10:17:07] 2026-12-12 10:17:07 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 10:17:08] 2026-12-12 10:17:08 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent dom0"
[2026-12-12 10:17:08] 
[2026-12-12 10:17:08] 2026-12-12 10:17:08 -00:00: WRN [qubes.rexec] uncaught exception: Out of memory
[2026-12-12 10:17:09] 2026-12-12 10:17:09 -00:00: INF [unikernel] Connection "user":"id"
[2026-12-12 10:17:09] 
[2026-12-12 10:17:09] 2026-12-12 10:17:09 -00:00: WRN [qubes.rexec] uncaught exception: Invalid_argument("String.sub / Bytes.sub")
[2026-12-12 10:17:10] 2026-12-12 10:17:10 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:10] 
[2026-12-12 10:17:10] 2026-12-12 10:17:10 -00:00: INF [unikernel] Wrong prefix
```

</details>

<details><summary>After: PR head 8fda120b (qubes-ssh-agent.xen 8f50c6c1...) + key load/sign/remove regression</summary>

```text
================ PASS: head (e2e-l6-ssh-head) 2026-12-12T10:17:10Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-l6-ssh-head/vmlinuz",
8f50c6c183c1ec9501d1802f1a744e21478e4566f8d5c0a1b7cb4a804f9aaa3b  /var/lib/qubes/vm-kernels/e2e-l6-ssh-head/vmlinuz
--- A. Qubes 4.3 client via systemd ssh-agent.socket (qubes.SshAgent+) ---
1_initial_ssh_add_l: rc=1 out='The agent has no identities.'
2a_ssh_add_ed25519: rc=0 out='Identity added: /tmp/tmphmyvmoen/id_ed25519 (e2e-ed25519)'
2b_ssh_add_rsa2048: rc=0 out='Identity added: /tmp/tmphmyvmoen/id_rsa (e2e-rsa)'
3_after_add_ssh_add_l: rc=0 out='2048 SHA256:J03wQVKxjQVHnz/IPAEXIdq3G2Qy+nGfoZB7R99xNJI e2e-rsa (RSA)\n256 SHA256:NcvsIqqsYG/HBpnvZCXCNH9kxRLqRePwJ+SXbKdDal8 e2e-ed25519 (ED25519)'
4_ssh_keygen_sign_agent_only: rc=0 out='Signing file /tmp/tmphmyvmoen/msg.txt\nWrite signature to /tmp/tmphmyvmoen/msg.txt.sig'
5_ssh_keygen_verify_sig: rc=0 out='Good "file" signature for tester with ED25519 key SHA256:NcvsIqqsYG/HBpnvZCXCNH9kxRLqRePwJ+SXbKdDal8'
6_oversized_256MiB_frame_q43: rc=1 stdout_len=0
7_post_oversize_ssh_add_l: rc=0 out='2048 SHA256:J03wQVKxjQVHnz/IPAEXIdq3G2Qy+nGfoZB7R99xNJI e2e-rsa (RSA)\n256 SHA256:NcvsIqqsYG/HBpnvZCXCNH9kxRLqRePwJ+SXbKdDal8 e2e-ed25519 (ED25519)'
8_regression_ssh_add_d_rsa: rc=0 out='Identity removed: /tmp/tmphmyvmoen/id_rsa.pub RSA (e2e-rsa)'
--- B. Legacy space-prefix oversized 25 MiB SSH-agent stream (OOM check on 32 MB unikernel) ---
legacy_oversize_25MiB_rc=1
alive_after_oversize: YES
--- C. Short command (< 24 bytes: user:id via qrexec-client) ---
short_cmd_rc=1 alive_after_short_cmd=YES
--- D. Final key persistence check from client ---
256 SHA256:NcvsIqqsYG/HBpnvZCXCNH9kxRLqRePwJ+SXbKdDal8 e2e-ed25519 (ED25519)
--- E. Unikernel console ---
[2026-12-12 10:17:15]             |      ___|
[2026-12-12 10:17:15]   __|  _ \  |  _ \ __ \
[2026-12-12 10:17:15] \__ \ (   | | (   |  ) |
[2026-12-12 10:17:15] ____/\___/ _|\___/____/
[2026-12-12 10:17:15] Solo5: Bindings version v0.7.5
[2026-12-12 10:17:15] Solo5: Memory map: 32 MB addressable:
[2026-12-12 10:17:15] Solo5:   reserved @ (0x0 - 0xfffff)
[2026-12-12 10:17:15] Solo5:       text @ (0x100000 - 0x332fff)
[2026-12-12 10:17:15] Solo5:     rodata @ (0x333000 - 0x3a0fff)
[2026-12-12 10:17:15] Solo5:       data @ (0x3a1000 - 0x4fefff)
[2026-12-12 10:17:15] Solo5:       heap >= 0x4ff000 < stack < 0x2000000
[2026-12-12 10:17:15] 2026-12-12 10:17:15 -00:00: INF [qubes.db] connecting to server...
[2026-12-12 10:17:15] 2026-12-12 10:17:15 -00:00: INF [qubes.db] connected
[2026-12-12 10:17:15] 2026-12-12 10:17:15 -00:00: INF [unikernel] Starting...
[2026-12-12 10:17:15] 2026-12-12 10:17:15 -00:00: INF [qubes.rexec] waiting for client...
[2026-12-12 10:17:15] 2026-12-12 10:17:15 -00:00: INF [qubes.gui] waiting for client...
[2026-12-12 10:17:15] 2026-12-12 10:17:15 -00:00: INF [qubes.rexec] client connected, using protocol version 3
[2026-12-12 10:17:15] 2026-12-12 10:17:15 -00:00: INF [unikernel] Ready to listen
2026-12-12 10:17:18 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:18] 
[2026-12-12 10:17:18] 2026-12-12 10:17:18 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:18] 
[2026-12-12 10:17:18] 2026-12-12 10:17:18 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:18] 
[2026-12-12 10:17:18] 2026-12-12 10:17:18 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:18] 
[2026-12-12 10:17:18] 2026-12-12 10:17:18 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:18] 
[2026-12-12 10:17:18] 2026-12-12 10:17:18 -00:00: INF [ssh-agent] Signing using key e2e-ed25519
[2026-12-12 10:17:18] 
[2026-12-12 10:17:18] 2026-12-12 10:17:18 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:18] 
[2026-12-12 10:17:18] 2026-12-12 10:17:18 -00:00: WRN [unikernel] SSH agent frame length out of bounds: 268435456
[2026-12-12 10:17:18] 2026-12-12 10:17:18 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:18] 
[2026-12-12 10:17:18] 2026-12-12 10:17:18 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:18] 
[2026-12-12 10:17:18] 2026-12-12 10:17:18 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent dom0"
[2026-12-12 10:17:18] 
[2026-12-12 10:17:18] 2026-12-12 10:17:18 -00:00: WRN [unikernel] SSH agent frame length out of bounds: 41943040
[2026-12-12 10:17:19] 2026-12-12 10:17:19 -00:00: INF [unikernel] Connection "user":"id"
[2026-12-12 10:17:19] 
[2026-12-12 10:17:19] 2026-12-12 10:17:19 -00:00: INF [unikernel] Wrong prefix
[2026-12-12 10:17:20] 2026-12-12 10:17:20 -00:00: INF [unikernel] Connection "user":"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"
[2026-12-12 10:17:20] 
```

</details>

<details><summary>Mirage Xen build output</summary>

```text
binary ocamlfind: found in /tmp/myswitch/bin
OCaml's word size is 64
binary uname: found in /usr/bin
include gmp.h: found
library gmp: found
OCaml supports -bin-annot to produce documentation

detected configuration:

  native-code:          yes
  dynamic linking:      yes
  defines:              -DHAS_GMP 
  libraries:            -L/tmp/orb-build/_build/solo5/duniverse/Zarith/../../../install/solo5/lib/gmp/ -lgmp
  C options:            -I/tmp/orb-build/_build/solo5/duniverse/Zarith/../../../install/solo5/lib/gmp/
  installation path:    /tmp/myswitch/lib
  installation method   findlib

configuration successful!
now type "make" to build
then type "make install" or "sudo make install" to install
/usr/bin/ld: warning: /tmp/myswitch/bin/../lib/x86_64-solo5-none-static/solo5_xen.o: requires executable stack (because the .note.GNU-stack section is executable)
rm -rf _build/qubes-ssh-agent
mkdir _build/qubes-ssh-agent
cp dist/qubes-ssh-agent.xen dist/qubes-ssh-agent.xen.debug
strip dist/qubes-ssh-agent.xen
cp dist/qubes-ssh-agent.xen _build/qubes-ssh-agent/vmlinuz
touch _build/qubes-ssh-agent/modules.img
cat /dev/null | gzip > _build/qubes-ssh-agent/initramfs
tar cjf qubes-ssh-agent.tar.bz2 -C _build qubes-ssh-agent
55e9580e31f40cbe0836dcb5bb3dacbe907b43e6f792c463178f7102464a4097  /srv/e2e/L6-extra/kernels/sshagent-base.xen

---
binary ocamlfind: found in /tmp/myswitch/bin
OCaml's word size is 64
binary uname: found in /usr/bin
include gmp.h: found
library gmp: found
OCaml supports -bin-annot to produce documentation

detected configuration:

  native-code:          yes
  dynamic linking:      yes
  defines:              -DHAS_GMP 
  libraries:            -L/tmp/orb-build/_build/solo5/duniverse/Zarith/../../../install/solo5/lib/gmp/ -lgmp
  C options:            -I/tmp/orb-build/_build/solo5/duniverse/Zarith/../../../install/solo5/lib/gmp/
  installation path:    /tmp/myswitch/lib
  installation method   findlib

configuration successful!
now type "make" to build
then type "make install" or "sudo make install" to install
/usr/bin/ld: warning: /tmp/myswitch/bin/../lib/x86_64-solo5-none-static/solo5_xen.o: requires executable stack (because the .note.GNU-stack section is executable)
rm -rf _build/qubes-ssh-agent
mkdir _build/qubes-ssh-agent
cp dist/qubes-ssh-agent.xen dist/qubes-ssh-agent.xen.debug
strip dist/qubes-ssh-agent.xen
cp dist/qubes-ssh-agent.xen _build/qubes-ssh-agent/vmlinuz
touch _build/qubes-ssh-agent/modules.img
cat /dev/null | gzip > _build/qubes-ssh-agent/initramfs
tar cjf qubes-ssh-agent.tar.bz2 -C _build qubes-ssh-agent
8f50c6c183c1ec9501d1802f1a744e21478e4566f8d5c0a1b7cb4a804f9aaa3b  /srv/e2e/L6-extra/kernels/sshagent-head.xen
```

</details>
