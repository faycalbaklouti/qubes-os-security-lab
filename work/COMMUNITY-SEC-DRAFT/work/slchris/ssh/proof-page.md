# qubes-air: a remote-work qube can call the SSH transport service on the relay directly

Setup, names and limits: [README.md](README.md).

## The rule

`dom0-scripts/policy.d/30-qubes-air.policy` at `0fc61e9`, [line 68](https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/dom0-scripts/policy.d/30-qubes-air.policy#L68):

```text
qubesair.SSHProxy       *   @tag:remote-work   @tag:relay         allow
```

The same file asks before `qubesair.Exec` and `qubesair.Deploy` addressed to a RemoteVM ([lines 51 and 54](https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/dom0-scripts/policy.d/30-qubes-air.policy#L51-L54)). It denies services that the preceding rules don't cover ([line 58](https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/dom0-scripts/policy.d/30-qubes-air.policy#L58)). Its last SSH rule denies every other call to the transport service ([line 71](https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/dom0-scripts/policy.d/30-qubes-air.policy#L71)), and the comment on [line 70](https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/dom0-scripts/policy.d/30-qubes-air.policy#L70) says it is for any other source.

## What the live run showed

The live run did not install this file. dom0 had a hand-written test policy with sections A and B of this file, with one change: the deny on line 71 had only `work` as source ([traces/test-policy.runs-1-and-3.txt](traces/test-policy.runs-1-and-3.txt)). The test policy also had rules from the gRPC policy of qubes-salt-config. The parser run in the next section uses the file itself.

Calls, lines 4-6, 17 and 18 of [traces/calls-in-order.txt](traces/calls-in-order.txt). Lines 4 and 6 ran in dom0 and switched the transport of `remote-dev1` for the Ping call:

```text
dom0$ qvm-prefs remote-dev1 transport_rpc qubesair.SSHProxy
work$ qrexec-client-vm remote-dev1 qubesair.Ping </dev/null
dom0$ qvm-prefs remote-dev1 transport_rpc qubesair.GrpcProxy
work$ qrexec-client-vm relay qubesair.SSHProxy+remote-dev1+qubesair.Exec </dev/null
work$ qrexec-client-vm relay qubesair.SSHProxy+remote-dev2+qubes.VMRootShell </dev/null
```

Run 1, with the first test policy ([traces/ssh.run-1-with-direct-allow.log](traces/ssh.run-1-with-direct-allow.log)):

```text
================ RUN 1: TEST POLICY WITH THE DIRECT ALLOW RULES ================
--- Ping addressed to remote-dev1, SSH transport ---
qubesair.SSHProxy: 转发: source=work target=remote-dev1(remote=dev1) service=qubesair.Ping+
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=work dev1 qubesair.Ping+
EXIT=0
--- Direct call: Exec on remote-dev1, SSH transport ---
qubesair.SSHProxy: 转发: source=work target=remote-dev1(remote=dev1) service=qubesair.Exec
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=work dev1 qubesair.Exec
EXIT=0
--- Direct call: qubes.VMRootShell on remote-dev2, SSH transport ---
qubesair.SSHProxy: 转发: source=work target=remote-dev2(remote=dev2) service=qubes.VMRootShell
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work ARGV=-F /home/user/.ssh/config dev2 qrexec-client-vm --source-qube=work dev2 qubes.VMRootShell
EXIT=0
```

Run 2, without the direct allow rules ([traces/ssh.run-2-without-direct-allow.log](traces/ssh.run-2-without-direct-allow.log), test policy in [traces/test-policy.run-2.txt](traces/test-policy.run-2.txt)):

```text
================ RUN 2: TEST POLICY WITHOUT THE DIRECT ALLOW RULES ================
--- Ping addressed to remote-dev1, SSH transport ---
qubesair.SSHProxy: 转发: source=work target=remote-dev1(remote=dev1) service=qubesair.Ping+
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=work dev1 qubesair.Ping+
EXIT=0
--- Direct call: Exec on remote-dev1, SSH transport ---
Request refused
EXIT=126
--- Direct call: qubes.VMRootShell on remote-dev2, SSH transport ---
Request refused
EXIT=126
```

Run 3, with the first test policy again ([traces/ssh.run-3-with-direct-allow-again.log](traces/ssh.run-3-with-direct-allow-again.log)):

```text
================ RUN 3: TEST POLICY WITH THE DIRECT ALLOW RULES AGAIN ================
--- Ping addressed to remote-dev1, SSH transport ---
qubesair.SSHProxy: 转发: source=work target=remote-dev1(remote=dev1) service=qubesair.Ping+
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=work dev1 qubesair.Ping+
EXIT=0
--- Direct call: Exec on remote-dev1, SSH transport ---
qubesair.SSHProxy: 转发: source=work target=remote-dev1(remote=dev1) service=qubesair.Exec
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=work dev1 qubesair.Exec
EXIT=0
--- Direct call: qubes.VMRootShell on remote-dev2, SSH transport ---
qubesair.SSHProxy: 转发: source=work target=remote-dev2(remote=dev2) service=qubes.VMRootShell
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work ARGV=-F /home/user/.ssh/config dev2 qrexec-client-vm --source-qube=work dev2 qubes.VMRootShell
EXIT=0
```

The stub that stood in for `ssh` prints `SSH_PROXY_REACHED` and its arguments. They show the command line that the transport script of the repository built: `ssh -F ... <remote name> qrexec-client-vm --source-qube=work <remote name> <service>`. In run 1 both direct calls got that far. In run 2 both were refused, and Ping addressed to `remote-dev1` still reached the transport. In run 3 both got through again.

## What the shipped file decides

[checks/policy-decisions-ssh.txt](checks/policy-decisions-ssh.txt) is the output of [checks/eval_policy.py](checks/eval_policy.py). It runs the policy parser of qrexec v4.3.15 offline, on the file at `0fc61e9` and on the same file without line 68:

```text
Qubes' policy parser (QubesOS/qubes-core-qrexec tag v4.3.15, commit 205db68abd6d89dff1bc03bce8ce0c88749b7248, qrexec/policy/parser.py) run offline on qubes-air 0fc61e9 dom0-scripts/policy.d/30-qubes-air.policy as shipped and on the same file without line 68; work carries the tag remote-work, relay the tag relay, both RemoteVMs the tag remote-zone.
Run 2026-12-14T15:26:02Z with checks/eval_policy.py. Qubes in the test input: work (the caller), other (a qube with no rights), relay, and two RemoteVMs,
remote-dev1 and remote-dev2, whose relayvm is relay and whose transport_rpc is qubesair.SSHProxy. No qube was started; this shows policy decisions only.

== policy as shipped
work -> remote-dev1  qubesair.Ping
    call through the RemoteVM, read-only service: allow -> runs on target=relay as service=qubesair.SSHProxy+remote-dev1+qubesair.Ping+
work -> remote-dev1  qubesair.Exec
    call through the RemoteVM, Exec: ask (targets offered: remote-dev1, remote-dev2)
work -> remote-dev1  qubes.VMRootShell
    call through the RemoteVM, a service the policy does not list: deny (denied by policy __main__[in-memory]:58)
work -> relay  qubesair.SSHProxy+remote-dev1+qubesair.Exec
    direct call to the relay, Exec: allow -> runs on target=relay
work -> relay  qubesair.SSHProxy+remote-dev2+qubes.VMRootShell
    direct call to the relay, a service the policy does not list: allow -> runs on target=relay
other -> relay  qubesair.SSHProxy+remote-dev1+qubesair.Exec
    direct call from a qube without the remote-work tag: deny (denied by policy __main__[in-memory]:71)

== policy without the direct qubesair.SSHProxy allow
work -> remote-dev1  qubesair.Ping
    call through the RemoteVM, read-only service: allow -> runs on target=relay as service=qubesair.SSHProxy+remote-dev1+qubesair.Ping+
work -> remote-dev1  qubesair.Exec
    call through the RemoteVM, Exec: ask (targets offered: remote-dev1, remote-dev2)
work -> remote-dev1  qubes.VMRootShell
    call through the RemoteVM, a service the policy does not list: deny (denied by policy __main__[in-memory]:58)
work -> relay  qubesair.SSHProxy+remote-dev1+qubesair.Exec
    direct call to the relay, Exec: deny (denied by policy __main__[in-memory]:70)
work -> relay  qubesair.SSHProxy+remote-dev2+qubes.VMRootShell
    direct call to the relay, a service the policy does not list: deny (denied by policy __main__[in-memory]:70)
other -> relay  qubesair.SSHProxy+remote-dev1+qubesair.Exec
    direct call from a qube without the remote-work tag: deny (denied by policy __main__[in-memory]:70)
```

Without line 68, the deny on line 71 of the shipped file refuses both direct calls. The parser reports it as line 70, because one line is gone.

This folder does not hold a copy of the policy file, because the repository states no license. To repeat the check, pass the file from a checkout and a copy made with `sed '68d'`.

## Why a legitimate call never needs the rule

qrexec 4.3 asks the policy once per call and runs the rewritten service on the relay without a second lookup. The references are on [grpc.md](grpc.md).

The comments in the file assume two layers of authorization: one for the call to the RemoteVM and one for the rewritten call on the relay ([lines 31-33](https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/dom0-scripts/policy.d/30-qubes-air.policy#L31-L33) and [62-65](https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/dom0-scripts/policy.d/30-qubes-air.policy#L62-L65)). Lines 27-30 describe the rewrite itself correctly.

The file marks one part of that assumption as unconfirmed, in its note `[C1]` ([lines 153-154](https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/dom0-scripts/policy.d/30-qubes-air.policy#L153-L154)). The note asks whether dom0 uses the original qube as the source of the second call, and says section B was written on that assumption.

## Who is affected

Installs that have this policy file in `/etc/qubes/policy.d` and the SSH transport service on the relay. A direct call names that service itself, so the transport setting of the RemoteVM plays no part.

- `dom0-scripts/init-qubes-air.sh` installs the file ([lines 66-87](https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/dom0-scripts/init-qubes-air.sh#L66-L87)). `dom0-scripts/create-remotevm.sh` defaults to the SSH transport ([line 29](https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/dom0-scripts/create-remotevm.sh#L29)).
- The readme says that `init-qubes-air.sh` is not the current install entry and points to qubes-salt-config ([readme.md lines 109-110](https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/readme.md?plain=1#L109-L110)).
- The RemoteVM policy that qubes-salt-config installs has no rule for the relay ([salt/mgmt/remotevm/policy.sls](https://github.com/slchris/qubes-salt-config/blob/08470ce01229f97eb4d4c247250c96f5aad9cf15/salt/mgmt/remotevm/policy.sls#L8-L10)).
- `docs/security-controls.md` lists the SSH transport as untested and says that deleting or hardening it is undecided ([line 641](https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/docs/security-controls.md?plain=1#L641)).

## Design documents that cite line 68

[`docs/grpc-transport-design.md` lines 158-160](https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/docs/grpc-transport-design.md?plain=1#L158-L160) and [`docs/architecture.md` lines 95-96](https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/docs/architecture.md?plain=1#L95-L96) both name lines 68 and 71 of the policy file.

## Not shown

Nothing ran on a remote host. The observation ends at the SSH transport of the relay, with a stub in place of `ssh`. A remote Qubes host applies its own policy to the forwarded call, so what the caller skips is the local decision.

Models used: live run by Gemini 4 Neon, review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, parser run and checks by Claude Fable 5.2, page by Claude Fable 5.2 and Claude Opus 5.5.
