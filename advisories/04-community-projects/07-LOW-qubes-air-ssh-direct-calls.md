# qubes-air: a remote-work qube can skip the RemoteVM prompts by calling the relay's SSH transport directly

A compromised qube that may call RemoteVMs under the policy of slchris/qubes-air can send any qrexec service to any RemoteVM over the SSH transport, without the dom0 prompt. The policy identifies such qubes by the tag `remote-work`. The qube addresses its call to the relay instead of the RemoteVM, and names the RemoteVM and the service in the argument of the call. Line 68 of the dom0 policy of qubes-air allows that direct call to the SSH transport service on the relay. So the call skips the prompt that the same file sets for Exec and Deploy, and the deny for every other service. The file itself [calls local dom0 the only trusted decision point][policy-22]. On bare-metal Qubes OS 4.3.2, dom0 let two direct calls through to the SSH transport with no prompt: Exec on a tagged RemoteVM and `qubes.VMRootShell` on an untagged one. It refused both once line 68 was gone. The transport handed the calls to a stub in place of `ssh`, so nothing ran on a remote host.

This needs the policy file in dom0, which `dom0-scripts/init-qubes-air.sh` installs, and the SSH transport service on the relay.

Rating: low. No effect on a remote host was shown. The remote Qubes host applies its own policy to the call. The readme of qubes-air also recommends installing through qubes-salt-config rather than this script.

[slchris/qubes-air](https://github.com/slchris/qubes-air) is a community project that runs the RemoteVMs of Qubes OS 4.3 on remote hosts, through a relay qube. It is not part of Qubes OS, and this page is not a Qubes Security Bulletin. The audit covered commit `0fc61e9`, v0.2.3, which was still the head on 16 December 2026. The same mistake in the gRPC policy of qubes-salt-config has [its own page](06-MEDIUM-qubes-salt-config-grpc-direct-calls.md), also rated low.

## Why the rule is there

qrexec 4.3 looks up the policy once per call. For a RemoteVM it runs the rewritten call, `<transport>+<RemoteVM>+<service>`, on the relay without a second lookup. The comments of the policy file assume a second lookup of the rewritten call ([lines 31-33][policy-31] and [62-65][policy-62]), and line 68 was written for it. A legitimate call never needs the rule. The [gRPC page](06-MEDIUM-qubes-salt-config-grpc-direct-calls.md#why-the-rule-is-there) links the qrexec code.

## Am I affected?

In dom0, list the rules for the SSH transport service:

```sh
grep -n '^qubesair.SSHProxy' /etc/qubes/policy.d/30-qubes-air.policy
```

You may be affected if the output includes this line:

```text
qubesair.SSHProxy       *   @tag:remote-work   @tag:relay         allow
```

The `grep` was not run on an installed system. The line is quoted from the file at `0fc61e9`.

## Workaround

Delete line 68 and keep the deny on line 71.

qrexec's policy parser, version 4.3.15, shows the effect on the shipped file. Without line 68 the deny refuses both direct calls, and the calls addressed to a RemoteVM resolve as before. In the live run, a test policy without the direct allow refused both direct calls, and Ping addressed to the RemoteVM still reached the SSH transport.

## How to check a fix

After the change, the `grep` above should print only the deny line. From a qube with the tag `remote-work`, a direct call to the relay should now print `Request refused`. Ping is the harmless form of that call:

```sh
qrexec-client-vm <relay> qubesair.SSHProxy+<RemoteVM>+qubesair.Ping </dev/null
```

The run made the same direct call with Exec and `qubes.VMRootShell`, not with Ping.

## Fix state

On 16 December 2026 slchris/qubes-air had no issue or pull request about this. This audit reported it on 17 December 2026 as [slchris/qubes-air#123](https://github.com/slchris/qubes-air/issues/123), and there is no reply yet. The project's [security controls page][controls] lists the SSH transport as untested and says that deleting or hardening it is still open.

## Evidence

The two direct calls with the direct allow rule, from [run 1][run1]. The transport script logs in Chinese: 转发 means forwarding. The stub printed `SSH_PROXY_REACHED` and the command line that the transport built.

```text
--- Direct call: Exec on remote-dev1, SSH transport ---
qubesair.SSHProxy: 转发: source=work target=remote-dev1(remote=dev1) service=qubesair.Exec
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=work dev1 qubesair.Exec
EXIT=0
--- Direct call: qubes.VMRootShell on remote-dev2, SSH transport ---
qubesair.SSHProxy: 转发: source=work target=remote-dev2(remote=dev2) service=qubes.VMRootShell
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work ARGV=-F /home/user/.ssh/config dev2 qrexec-client-vm --source-qube=work dev2 qubes.VMRootShell
EXIT=0
```

The same calls without it, from [run 2][run2]:

```text
--- Direct call: Exec on remote-dev1, SSH transport ---
Request refused
EXIT=126
--- Direct call: qubes.VMRootShell on remote-dev2, SSH transport ---
Request refused
EXIT=126
```

The [proof page][ssh-proof] has the three runs and the parser's decisions on the shipped file. Its [README][proof-readme] lists the setup, the names and the limits. The live run used a hand-written test policy with sections A and B of this file, and the deny of line 71 had only the test caller as its source.

[policy-22]: https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/dom0-scripts/policy.d/30-qubes-air.policy#L22
[policy-31]: https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/dom0-scripts/policy.d/30-qubes-air.policy#L31-L33
[policy-62]: https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/dom0-scripts/policy.d/30-qubes-air.policy#L62-L65
[controls]: https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/docs/security-controls.md?plain=1#L641
[run1]: ../../proofs/slchris__qubes-air__direct-transport-calls/traces/ssh.run-1-with-direct-allow.log
[run2]: ../../proofs/slchris__qubes-air__direct-transport-calls/traces/ssh.run-2-without-direct-allow.log
[ssh-proof]: ../../proofs/slchris__qubes-air__direct-transport-calls/ssh.md
[proof-readme]: ../../proofs/slchris__qubes-air__direct-transport-calls/README.md

Models used: finding and first runs by Gemini 4 Neon, verification by Gemini 4 Neon, review by Claude Opus 5.5, parser run and checks by Claude Fable 5.2, proof pages by Claude Fable 5.2 and Claude Opus 5.5, this page by Claude Opus 5.5.

Written with AI assistance.
