# Qubes Air: direct calls to the transport service on the relay, test record for two reports

Targets:

- [slchris/qubes-salt-config](https://github.com/slchris/qubes-salt-config) `08470ce01229f97eb4d4c247250c96f5aad9cf15`, `salt/mgmt/remotevm/grpc-policy.sls`: [grpc.md](grpc.md)
- [slchris/qubes-air](https://github.com/slchris/qubes-air) `0fc61e9ad4730206cdd8d3601bdfb81443b935a3` (v0.2.3), `dom0-scripts/policy.d/30-qubes-air.policy`: [ssh.md](ssh.md)

qubes-air `0fc61e9` was still the head of its default branch on 14 Dec 2026. qubes-salt-config was tested at `08470ce`. Its head moved to `44d565d` later that day with a CLI pin bump that leaves every file cited here unchanged.

## Three kinds of evidence

| Kind | What it is | Files |
|---|---|---|
| Live run | Real qrexec calls on a bare-metal Qubes OS 4.3.2 machine, under a hand-written policy. The gRPC calls went through the released v0.2.3 `relay-call` and `qubes-air-agent`. The SSH calls ended at a stub `ssh` that printed its arguments. | [traces/](traces/) |
| Policy decisions | The policy parser of qrexec 4.3.15, run offline on the policy that the Salt state renders and on the shipped SSH policy file | [checks/policy-decisions-grpc.txt](checks/policy-decisions-grpc.txt), [checks/policy-decisions-ssh.txt](checks/policy-decisions-ssh.txt) |
| Source reading | The qrexec lines that make one policy lookup per call | links on [grpc.md](grpc.md) |

The live run shows what a direct call reaches. The parser run shows that the real policy text of the two repositories agrees with the hand-written test policy on the cases compared. Neither replaces the other.

## The live run

Machine: bare-metal Qubes OS 4.3.2, 14 Dec 2026, Xen 4.19.6, `qubes-core-dom0` 4.3.53-1, `qubes-core-qrexec-dom0` 4.3.15-1. KSM was off (`ksm_run=0`), and no claim on these pages depends on memory or timing. These values are in [traces/environment-and-setup.log](traces/environment-and-setup.log).

Qubes:

| Name in the traces | Role |
|---|---|
| `work` | the calling qube, tagged `remote-work` |
| `relay` | the relay qube, tagged `relay`; it also ran both agents |
| `remote-dev1` | a RemoteVM whose relay is `relay`, tagged `remote-zone`; remote name `dev1`; on the gRPC transport, which the test switched to SSH for one Ping call in each run |
| `remote-dev2` | a second RemoteVM on the same relay with no tag, so the test policy has no rule for it; remote name `dev2` |

Software in `relay`:

- `relay-call` and `qubes-air-agent` from release v0.2.3. The log has their sha256 values. [checks/release-binaries.txt](checks/release-binaries.txt) compares them with the release: `relay-call` has the hash that qubes-salt-config pins, and the agent is the file inside the pinned release package.
- The transport scripts `qubesair.GrpcProxy`, `qubesair.SSHProxy` and `qubesair.ConnectDesktop` as they are in qubes-air at `0fc61e9`.
- Two agents on loopback ports, one per RemoteVM. Each was started with Exec limited to `/usr/bin/id` and FileCopy limited to one test directory. Both service lists had Ping, Exec, FileCopy and UnlockData, and the first also had RekeyData. Neither list had a desktop entry.
- A listener on the desktop socket path of the agent that answers with a fixed line. It stood in for Xpra.
- For the SSH calls only: a stub named `ssh` that prints its arguments. No remote host was involved.

Policy: one hand-written file with rules from both policies, using tags for the caller and the relay. [traces/test-policy.runs-1-and-3.txt](traces/test-policy.runs-1-and-3.txt) is the form with the direct allow rules. [traces/test-policy.run-2.txt](traces/test-policy.run-2.txt) has no allow for a direct call to either transport service.

The script ran the commands in [traces/calls-in-order.txt](traces/calls-in-order.txt) three times: with the first test policy, with the second, and with the first again. A line that starts with `work$` is a command run in `work`. A line that starts with `dom0$` is one run in dom0. The commands are the ones the script ran, with the role names in place of the unique names.

## Trace files

| File | Content |
|---|---|
| [traces/three-runs.full.log](traces/three-runs.full.log) | the whole log of the script |
| [traces/environment-and-setup.log](traces/environment-and-setup.log) | versions, hashes and the start of the agents |
| `traces/grpc.run-*.log` | the gRPC sections of each run |
| `traces/ssh.run-*.log` | the SSH sections of each run |
| [traces/agent-journals.log](traces/agent-journals.log) | the journals of the two agents and the log of the desktop listener |

## Names and edits

The machine is shared, so the run used unique names. The traces replace them with the role names above, replace the staging path with `<stage>`, and remove the boot ID. The UUID of the relay qube is left as printed.

The script printed a label line before each call. Those labels named the result the author of the script expected. They are replaced by a plain description of the call, and the three run titles say which test policy was active. Apart from these replacements and the removed boot ID, the output of every command is unchanged, including the marker strings that the test itself sent (`HELLO_XPRA_BYPASS`, `SECRET_FROM_DEV1_REMOTE_AGENT`).

## Limits

- The agents ran inside the relay qube, not on a remote machine, and with Exec and FileCopy enabled. The repository defaults leave both off.
- The desktop call reached a test listener on the socket path, not an Xpra server.
- The SSH calls ended at the stub. A remote Qubes host applies its own policy to a forwarded call.
- `qubes.StartApp`, `qubesair.Deploy` and the bootstrap services were not called.
- No dom0 prompt was captured on screen. The parser run shows that `qubesair.Exec` addressed to a RemoteVM asks first.

Models used: live run by Gemini 4 Neon, review by Claude Opus 5.5, Claude Fable 5.2, Claude Fable 5.1, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, parser run and checks by Claude Fable 5.2, pages by Claude Fable 5.2 and Claude Opus 5.5.
