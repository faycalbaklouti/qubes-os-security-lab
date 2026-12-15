Title: Allowed callers can bypass RemoteVM policy via the relay gRPC service [sec:mid]

A compromised qube that may call RemoteVMs can run Exec and FileCopy on a RemoteVM without the dom0 prompt. It can also reach the desktop socket of that RemoteVM without a desktop grant. The qube addresses its call to the relay instead of the RemoteVM and names the RemoteVM and the service in the argument. dom0 allows that call to the gRPC transport service of the relay (`qubesair.GrpcProxy`) without asking, so the rules for calls to a RemoteVM never apply. I reproduced a direct Exec, a FileCopy pull and a connection to the desktop socket on Qubes OS 4.3.2.

The bypass matters once a qube other than the console is an allowed caller. The remote must also have Exec or FileCopy enabled, or run the desktop. The default configuration isn't affected: the console is the only caller, and Exec and FileCopy are off on the agent. The [desktop guide](https://github.com/slchris/qubes-salt-config/blob/08470ce01229f97eb4d4c247250c96f5aad9cf15/docs/qubesair-desktop.md#L30-L33) adds a second caller and grants it the desktop of one RemoteVM. A direct call needs no grant, so that caller isn't limited to the granted desktop. The agent opens the desktop stream for any CA-signed relay certificate, without an entry in its service list. Exec stays limited to the programs on the allow list of the agent, and FileCopy to its allowed directories. The agent keeps UnlockData and RekeyData for the console.

The live run used qubes-core-qrexec 4.3.15 and the `relay-call` and agent of release v0.2.3. dom0 had a hand-written test policy with the rules of both Qubes Air policies. The test policy used tags for the caller and the relay. The qube `work` was an allowed caller. `remote-dev1` was a RemoteVM behind the relay qube `relay`. The test agent ran inside `relay`, with Exec enabled for `/usr/bin/id` and FileCopy for one test directory. A listener stood in for Xpra on the desktop socket. In `work`:

```
printf "[\"/usr/bin/id\"]\n" | qrexec-client-vm relay qubesair.GrpcProxy+remote-dev1+qubesair.Exec
```

I expected dom0 to refuse a call that names the relay itself, so that Exec reaches an agent only through the RemoteVM. There the policy defaults Exec to `ask` [because it runs a command on the remote](https://github.com/slchris/qubes-salt-config/blob/08470ce01229f97eb4d4c247250c96f5aad9cf15/salt/mgmt/remotevm/grpc-policy.sls#L121-L123). The call printed the following, and the test script added the `EXIT` line:

```
{{lines:traces/grpc.run-1-with-direct-allow.log:42-45}}
```

Without the direct allow rules in the test policy, the same call printed `Request refused` (exit 126). Ping addressed to `remote-dev1` still reached the agent. With the direct allow rules in place, direct UnlockData and RekeyData calls reached the agent, which refused them.

[Section B of the policy](https://github.com/slchris/qubes-salt-config/blob/08470ce01229f97eb4d4c247250c96f5aad9cf15/salt/mgmt/remotevm/grpc-policy.sls#L157-L162) expects dom0 to look up the rewritten call a second time. Note `[C1]` on line 158 assumes that second lookup and leaves open only which source qube it would see. qrexec 4.3 asks the policy once, for the call to the RemoteVM. The qrexec daemon takes the rewritten service name from [the answer](https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/qrexec/policy/parser.py#L836-L857) and [runs that service on the relay](https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/daemon/qrexec-daemon.c#L1203-L1277). So the allow rules on lines 160-162 match only a qube that names the relay itself.

Deleting the allow rules on lines 160-162 closes the bypass, and the deny on line 165 stays. On the rendered policy, the policy parser of qrexec 4.3.15 allows the direct call. Without those lines the parser refuses it, and calls addressed to a RemoteVM resolve the same either way. The existing tests pass with and without those rules, so they don't catch this bypass. Should I open a PR with the deletion and a regression case in the existing policy tests?

Setup, policies, parser checks and the three runs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/slchris__qubes-air__direct-transport-calls/grpc.md

<details>
<summary>Run 1, test policy with the direct allow rules: Exec, FileCopy and the desktop socket succeed</summary>

The calls of the test, in order. `work$` marks a command in the caller, `dom0$` one in dom0. `remote-dev2` is a second RemoteVM for which the test policy has no rule. In a real deployment every RemoteVM carries the `remote-zone` tag, so that case only shows that a direct call skips the rules for a target.

```text
{{lines:traces/calls-in-order.txt:1-3}}
{{lines:traces/calls-in-order.txt:5-14}}
```

The test policy of runs 1 and 3:

```text
{{file:traces/test-policy.runs-1-and-3.txt:}}
```

```text
{{file:traces/grpc.run-1-with-direct-allow.log:}}
```

</details>

<details>
<summary>Run 2, test policy without the direct allow rules: the direct calls are refused, calls addressed to a RemoteVM work as before</summary>

The test policy of run 2:

```text
{{file:traces/test-policy.run-2.txt:}}
```

```text
{{file:traces/grpc.run-2-without-direct-allow.log:}}
```

</details>

<details>
<summary>Run 3, the first test policy again: the same three results return</summary>

```text
{{file:traces/grpc.run-3-with-direct-allow-again.log:}}
```

</details>

Models used: finding by Gemini 4 Neon, verification by Gemini 4 Neon and Claude Fable 5.2, review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Opus 5.5.
Written with AI assistance.
