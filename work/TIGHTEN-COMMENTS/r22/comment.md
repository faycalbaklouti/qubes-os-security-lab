The [qrexec documentation](https://doc.qubes-os.org/projects/core-qrexec/en/latest/execution.html#qubes-rpc-service-execution) says: "VM => VM calls insert an empty argument if no argument is provided." Today [qrexec-daemon](https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/daemon/qrexec-daemon.c#L1227-L1275) appends `+` to the service name when a call has no argument, and sends `user:QUBESRPC qubes.SshAgent+ <source>`. mirage-qubes hands the `QUBESRPC ...` part to the handler unchanged.

In Qubes 4.1 the policy engine built that command, and [QubesOS/qubes-core-qrexec@8462c4c](https://github.com/QubesOS/qubes-core-qrexec/commit/8462c4cb3cadd8bc39d601001f177758200b24e7) added the argument to it. At that commit, [the policy tool](https://github.com/QubesOS/qubes-core-qrexec/blob/8462c4cb3cadd8bc39d601001f177758200b24e7/qrexec/tools/qrexec_policy_exec.py#L131-L135) already set the argument of a call without one to `+`.

One correction to the issue: the prefix check rejects every call from a qube, not every call. A raw `qrexec-client` call from dom0 can still arrive without `+`, which is why #20 accepts both forms.

Should I move the length check into ocaml-ssh-agent's `ssh_agentc_message` and drop it from #20, or keep it in #20?

Written with AI assistance (code analysis by Claude Opus 5.5, documentation reference by Gemini 4 Neon, text by Claude Opus 5.5 and Claude Fable 5.2, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2).
