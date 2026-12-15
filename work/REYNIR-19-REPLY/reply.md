There's no doc page that spells it out, so the reference is the qrexec code. Since Qubes 4.1, a call without an argument is handled as a call with an empty one. qrexec appends `+` to the service name, so the target gets `user:QUBESRPC qubes.SshAgent+ <source>`. Today that's in [qrexec-daemon.c](https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/daemon/qrexec-daemon.c#L1227-L1266), and it came in for 4.1 with [QubesOS/qubes-core-qrexec@8462c4c](https://github.com/QubesOS/qubes-core-qrexec/commit/8462c4cb3cadd8bc39d601001f177758200b24e7). mirage-qubes hands the `QUBESRPC ...` part to the handler unchanged.

One correction to the issue: it rejects every call from a qube, not every call. A raw `qrexec-client` call from dom0 can still use the old form, which is why the PR accepts both.

I'll send the length check to ocaml-ssh-agent's `ssh_agentc_message` instead, and rebase #20 on master without it, so #20 only carries the prefix fix.

Written with AI assistance.
