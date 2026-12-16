`ssh-add` in a qube can't use the agent on Qubes 4.1 and later. It reports `communication with agent failed`, and the unikernel logs `Wrong prefix` for every call from a qube.

Since Qubes 4.1, qrexec passes a call without an argument as if it had an empty one. The command the unikernel gets is then `QUBESRPC qubes.SshAgent+ <source>` (QubesOS/qubes-core-qrexec@8462c4cb). The handler only accepted `QUBESRPC qubes.SshAgent ` with a space, so it refused all of them.

With this change the handler accepts the service name followed by `+` or by a space, so the old form that a raw `qrexec-client` call from dom0 sends still works. Other services that share the prefix, such as `qubes.SshAgentOther`, are still refused. Because it uses `String.starts_with`, a command shorter than the prefix now gets `Wrong prefix`. Before, `String.sub` raised `Invalid_argument` on it.

This doesn't include the message length check from #19, so #19 stays open for that.

<details><summary><strong>Testing and verification</strong></summary>

I built master and this branch for Xen from the same lockfile (mirage 4.11.2, mirage-qubes 2.1.0, ssh-agent 0.5.0). I ran each one as the agent qube on Qubes OS 4.3.2 and called it from a Fedora 44 qube through the repository's socket and service units. On master, `ssh-add` failed, and `user:id` from dom0 raised `Invalid_argument`. On this branch, adding Ed25519 and RSA keys, signing after the key files were deleted, `ssh-add -d` and a call with an argument all worked, and the old form from dom0 still got an answer, while `qubes.SshAgentOther+` and `user:id` got `Wrong prefix`. I didn't run Qubes 4.1 or 4.2. Full logs are on the proof page: PROOF_URL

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
