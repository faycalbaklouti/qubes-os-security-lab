# qubes-salt-config: an allowed caller can skip the RemoteVM prompts by calling the relay directly

A compromised qube that slchris/qubes-salt-config lists as a caller of RemoteVMs can run Exec and FileCopy on any RemoteVM without the dom0 prompt. It can also reach the desktop socket of a RemoteVM without a desktop grant. The qube addresses its call to the relay instead of the RemoteVM, and names the RemoteVM and the service in the argument of the call. The dom0 policy that the Salt state writes allows that direct call to the relay's gRPC transport service, so the rules for calls to a RemoteVM never apply. Qubes Air treats this policy as the only check per caller: the policy file of qubes-air [calls local dom0 the only trusted decision point][air-policy-22]. The bypass worked on bare-metal Qubes OS 4.3.2 with the v0.2.3 release binaries. Four direct calls did what the policy says needs a prompt or is denied. dom0 refused all four once the direct allow rule was gone.

This needs a qube other than the console in the list of callers, and an agent that allows Exec or FileCopy or runs the remote desktop. The defaults have neither. Their only caller is `qubesair-console`, and their agents allow only Ping, UnlockData and RekeyData ([config.jinja][config-defaults]). The [desktop guide][desktop-guide] adds a work qube to the callers.

Rating: low. The bypass defeats the prompt and the grants for each target that the project relies on, but only in a setup that changes the defaults as above. A priority review lowered the rating from medium before the report was filed: the setup is opt-in, almost nobody uses it, and the caller already holds most of the access. The file name keeps the old rating to preserve links.

[slchris/qubes-salt-config](https://github.com/slchris/qubes-salt-config) deploys [slchris/qubes-air](https://github.com/slchris/qubes-air), a community project that runs the RemoteVMs of Qubes OS 4.3 on remote hosts, through a relay qube. Neither is part of Qubes OS, and this page is not a Qubes Security Bulletin. The audit covered qubes-salt-config at commit `08470ce` and qubes-air at `0fc61e9`, v0.2.3. The head of qubes-salt-config moved to `69a2063` later, with no change to the files cited here. The [same mistake in qubes-air's own policy file](07-LOW-qubes-air-ssh-direct-calls.md), for the SSH transport, is rated low.

## What the caller gains, and what it doesn't

| Direct call through the relay | The same call addressed to the RemoteVM | With the direct allow | Without it |
|---|---|---|---|
| Exec on `remote-dev1` | asks first | ran `/usr/bin/id`, exit 0, no prompt | `Request refused`, exit 126 |
| FileCopy pull on `remote-dev1` | asks first | returned the test file, exit 0 | `Request refused`, exit 126 |
| Exec on `remote-dev2` | no rule in the test policy; Ping addressed to it was refused | ran `/usr/bin/id`, exit 0 | `Request refused`, exit 126 |
| Desktop stream on `remote-dev1` | refused, no desktop grant | the listener on the desktop socket answered, exit 0 | `Request refused`, exit 126 |

`remote-dev2` has no tag in the test, so the test policy has no rule for it. In a real setup every RemoteVM carries the tag `remote-zone`. So a direct call skips the prompt and the grants for each target, not a tag.

Exec runs only programs on the agent's allow list, and FileCopy works only in its allowed directories. The agent refused UnlockData and RekeyData for the relay's certificate, with "restricted to the console-unlock console identity". The agent opens the desktop stream for any relay certificate, because [its code relies on dom0's policy][agent-stream] for that check.

## Why the rule is there

qrexec 4.3 looks up the policy once per call. For a RemoteVM the decision names the relay as the target and `<transport>+<RemoteVM>+<service>` as the service. dom0 then runs that service on the relay [without a second lookup][qrexec-one-lookup]. The policy assumed a second lookup of the rewritten call, in [its note `[C1]`][salt-c1], and so it allows the rewritten form for every caller. A legitimate call never needs that rule.

## Am I affected?

In dom0, list the rules for the transport service:

```sh
grep -n '^qubesair.GrpcProxy' /etc/qubes/policy.d/25-qubes-air-grpc.policy
```

You may be affected if a line allows a source other than `@adminvm`, and an agent allows Exec or FileCopy or runs the remote desktop. For a caller named `work` and a relay named `relay`, the [rendered policy][rendered] has these lines:

```text
qubesair.GrpcProxy * work relay allow
qubesair.GrpcProxy * @adminvm relay allow
qubesair.GrpcProxy * @anyvm @anyvm deny
```

The first line is the problem. The callers come from the setting `remotevm.grpc.csr.allowed_callers`. The `grep` was not run on an installed system.

## Workaround

Remove the rule for each caller, which is [lines 160-162 of `salt/mgmt/remotevm/grpc-policy.sls`][salt-rule], and apply the state again. Keep line 164, which allows dom0's own call, and the deny on line 165. A change made only in `/etc/qubes/policy.d/25-qubes-air-grpc.policy` lasts until the state runs the next time.

The change was tested as a policy change:

- In the live run, a test policy without the direct allow refused the four direct calls. Ping addressed to a RemoteVM still worked. An approved Exec and dom0's menu request still resolved to the relay, checked with `qrexec-policy-exec`.
- On the rendered policy without lines 160-162, qrexec's policy parser, version 4.3.15, denies the direct calls and resolves the calls addressed to a RemoteVM as before.
- All 141 tests of qubes-salt-config pass with and without those lines.

A full menu sync with `qvm-sync-appmenus` was not run.

## How to check a fix

After the change, the `grep` above should print only the `@adminvm` line and the deny line. From a qube in the list of callers, a direct call to the relay should now print `Request refused`. Ping is the harmless form of that call:

```sh
qrexec-client-vm <relay> qubesair.GrpcProxy+<RemoteVM>+qubesair.Ping </dev/null
```

The run made the same direct call with Exec, FileCopy and the desktop stream, not with Ping.

## Fix state

On 16 December 2026 neither slchris/qubes-salt-config nor slchris/qubes-air had an issue or pull request about this. Neither repository has a `SECURITY.md`, and on 14 December GitHub showed private vulnerability reporting as off for both. This audit reported it publicly on 17 December 2026 as [slchris/qubes-salt-config#98](https://github.com/slchris/qubes-salt-config/issues/98), tagged `[sec:low]`, and there is no reply yet.

## Evidence

The direct Exec call with the direct allow rule in place, from [run 1][run1]. The transport script logs in Chinese: 转发 means forwarding.

```text
--- Direct call: Exec on remote-dev1 ---
qubesair.GrpcProxy: 转发: source=work target=remote-dev1 service=qubesair.Exec
relay-call: target=dev1 service="qubesair.Exec" endpoint=127.0.0.1:8443 stream=false
uid=0(root) gid=0(root) groups=0(root) context=system_u:system_r:unconfined_service_t:s0
EXIT=0
```

The same call without it, from [run 2][run2]:

```text
--- Direct call: Exec on remote-dev1 ---
Request refused
EXIT=126
```

The [proof page][grpc-proof] has the four calls in all three runs, the decisions of the parser and the results of the project's tests. Its [README][proof-readme] lists the setup, the names and the limits. The agents ran inside the relay qube, with Exec and FileCopy enabled. A listener stood in for Xpra on the desktop socket. The live run used a hand-written test policy, and `qubes.StartApp` was not called.

[air-policy-22]: https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/dom0-scripts/policy.d/30-qubes-air.policy#L22
[config-defaults]: https://github.com/slchris/qubes-salt-config/blob/08470ce01229f97eb4d4c247250c96f5aad9cf15/salt/config.jinja#L659-L719
[desktop-guide]: https://github.com/slchris/qubes-salt-config/blob/08470ce01229f97eb4d4c247250c96f5aad9cf15/docs/qubesair-desktop.md?plain=1#L30-L33
[agent-stream]: https://github.com/slchris/qubes-air/blob/0fc61e9ad4730206cdd8d3601bdfb81443b935a3/console/backend/internal/transport/grpc/server.go#L847-L849
[qrexec-one-lookup]: https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/daemon/qrexec-daemon.c#L1203-L1219
[salt-c1]: https://github.com/slchris/qubes-salt-config/blob/08470ce01229f97eb4d4c247250c96f5aad9cf15/salt/mgmt/remotevm/grpc-policy.sls#L157-L159
[salt-rule]: https://github.com/slchris/qubes-salt-config/blob/08470ce01229f97eb4d4c247250c96f5aad9cf15/salt/mgmt/remotevm/grpc-policy.sls#L157-L165
[rendered]: ../../proofs/slchris__qubes-air__direct-transport-calls/checks/rendered-policy-stock.txt
[run1]: ../../proofs/slchris__qubes-air__direct-transport-calls/traces/grpc.run-1-with-direct-allow.log
[run2]: ../../proofs/slchris__qubes-air__direct-transport-calls/traces/grpc.run-2-without-direct-allow.log
[grpc-proof]: ../../proofs/slchris__qubes-air__direct-transport-calls/grpc.md
[proof-readme]: ../../proofs/slchris__qubes-air__direct-transport-calls/README.md

Models used: finding and first runs by Gemini 4 Neon, verification with the released binaries by Gemini 4 Neon, review by Claude Opus 5.5, parser run and checks by Claude Fable 5.2, proof pages by Claude Fable 5.2 and Claude Opus 5.5, this page by Claude Opus 5.5.

Written with AI assistance.
