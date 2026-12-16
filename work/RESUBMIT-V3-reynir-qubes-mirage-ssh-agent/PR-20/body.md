`ssh-add` in a qube can't use the agent on Qubes 4.1 and later. It reports `communication with agent failed`, and the unikernel logs `Wrong prefix` for every call from a qube.

Since Qubes 4.1, qrexec sends `QUBESRPC qubes.SshAgent+ <source>` even without an argument (QubesOS/qubes-core-qrexec@8462c4cb). The handler required a space after `qubes.SshAgent`.

The handler now accepts `+` or a space after the service name. Raw `qrexec-client` calls from dom0 still use the space. The handler still rejects other services with the same prefix. Commands shorter than the prefix now get `Wrong prefix` instead of raising `Invalid_argument`.

#19 stays open for the missing message length check.

<details><summary><strong>Testing and verification</strong></summary>

I built master and this branch for Xen from the same lockfile (mirage 4.11.2, mirage-qubes 2.1.0, ssh-agent 0.5.0). I ran each one as the agent qube on Qubes OS 4.3.2 and called it from a Fedora 44 qube through the repository's socket and service units. On master, `ssh-add` failed, and `user:id` from dom0 raised `Invalid_argument`. This branch passed Ed25519 and RSA key addition, signing after key file deletion, `ssh-add -d`, a call with an argument and the old form from dom0. Both `qubes.SshAgentOther+` and `user:id` got `Wrong prefix`. I didn't run Qubes 4.1 or 4.2. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/reynir__qubes-mirage-ssh-agent__20-v3/README.md

</details>

<details><summary>master</summary>

```
2a_ssh_add_ed25519: rc=1 out='Could not add identity "/tmp/tmpymqva984/id_ed25519": communication with agent failed'
[2026-12-16 05:40:11] 2026-12-16T05:40:11-00:00: [INFO] [unikernel] Wrong prefix
[2026-12-16 05:40:11] 2026-12-16T05:40:11-00:00: [WARNING] [qubes.rexec] uncaught exception: Invalid_argument("String.sub / Bytes.sub")
```

</details>

<details><summary>this branch</summary>

```
2a_ssh_add_ed25519: rc=0 out='Identity added: /tmp/tmpbmiw5lip/id_ed25519 (e2e-ed25519)'
5_ssh_keygen_verify_sig: rc=0 out='Good "file" signature for tester with ED25519 key SHA256:hYOULtt5+NbrpcgV1O4Llrw3fOxq+cr0vxCdJFPKKCk'
7_ssh_add_d_rsa: rc=0 out='Identity removed: /tmp/tmpbmiw5lip/id_rsa.pub RSA (e2e-rsa)'
--- H. Other service sharing the prefix (qrexec-client 'user:QUBESRPC qubes.SshAgentOther+ dom0'): list identities
replies: none
```

</details>

Related to #19

Written with AI assistance: AI models found the bug, wrote and reviewed the patch and this text, and ran the builds and tests on Qubes OS 4.3.2, with no step done by hand.
