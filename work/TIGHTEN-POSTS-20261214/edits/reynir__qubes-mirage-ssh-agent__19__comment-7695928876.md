No doc page covers it, so the reference is the code: qrexec appends `+` to a service called without an argument, so the target gets `QUBESRPC qubes.SshAgent+ <source>` ([qrexec-daemon.c](https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/daemon/qrexec-daemon.c#L1227-L1266)). One correction to the issue: only calls from qubes are rejected, since dom0's raw `qrexec-client` can still use the old form. Should the length check move into ocaml-ssh-agent, or stay in #20?

Written with AI assistance.
