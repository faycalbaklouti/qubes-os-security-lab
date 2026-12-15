# Fact list for the two Qubes Air reports

Targets, both still the upstream heads on 14 Dec 2026 (`git ls-remote`, 14:17 UTC): slchris/qubes-salt-config `08470ce01229f97eb4d4c247250c96f5aad9cf15` and slchris/qubes-air `0fc61e9ad4730206cdd8d3601bdfb81443b935a3` (v0.2.3). One person maintains both.

Test behind every quoted line: bare-metal Qubes OS 4.3.2, KSM off, `qubes-core-qrexec-dom0` 4.3.15-1, `qubes-core-dom0` 4.3.53-1; the `relay-call` (sha256 `54110a19...`, the value pinned in `config.jinja:665`) and `qubes-air-agent` 0.2.3 binaries of the v0.2.3 release, and the transport scripts byte-identical to the repository's. Arms: stock policy, policy without the direct allow lines, stock again. Log: `air-real-v023-3arm-scrubbed.log` in the proof folder (probes L1-L4 legitimate, D1-D4 intended denies, B1-B4 gRPC, B6-B7 SSH). The cross-family review (VERDICTS.md) set kind and priority and listed the corrections applied here.

Placement: V visible, F fold, P proof page only, X dropped. Reason codes: S symptom, C cause, W why this fix, T verification, L limitation, R reference.

## Shared cause (both reports)

- V[C] The policies carry a section B that allows a caller to invoke the relay's transport service directly, because they assume dom0 checks the rewritten transport call against policy a second time. The SSH policy marks that assumption as unconfirmed (`30-qubes-air.policy:153-154`, note `[C1]`); the gRPC policy repeats it (`grpc-policy.sls:157-159`).
- V[C] In qrexec 4.3 dom0 asks the policy once, for the call to the RemoteVM (`qrexec-daemon.c:1203` at v4.3.15), takes the rewritten service name from the answer (`parser.py:836-857`) and runs it on the relay (`qrexec-daemon.c:1271`). No second lookup happens. So a section B allow never matches a legitimate call; it matches only a qube that names the relay as the target itself.
- V[W] The maintainer's own SSH policy state already says so: "dom0's policy engine sees the destination is a RemoteVM and routes the call through its relayvm using transport_rpc ... no relay name appears in these rules" (qubes-salt-config `salt/mgmt/remotevm/policy.sls:8-10`).
- V[S] Boundary, in the project's words: the local dom0 policy is "the only trusted authorization decision point" (`30-qubes-air.policy:22`, translated); "the normal RemoteVM path is authorized by the local dom0, and the agent allowlist is defence in depth" (`docs/grpc-transport-design.md:22-23`, translated); the agent opens the desktop stream for "Any CA-signed Relay ... reached through dom0 policy on the local side" (`server.go:847-849`).

## Report A: qubes-salt-config, `qubesair.GrpcProxy` (finding 01a, sec:mid)

- V[S] Every qube in `remotevm.grpc.csr.allowed_callers` can call `qubesair.GrpcProxy` on the relay directly and name any RemoteVM and any service in the argument. dom0 allows it with no prompt and outside the caller's `service_grants` and `desktop_grants`.
- V[S] Attacker: a compromised local qube that is listed in `allowed_callers`. It controls the target and service it passes to `qrexec-client-vm`.
- V[S] Precondition: the gRPC transport is deployed with `mgmt.remotevm.grpc-policy`, and an agent has Exec or FileCopy enabled or runs the remote desktop. The defaults list only `qubesair-console` as caller (`config.jinja:659`), leave `desktop_grants` and `agent_exec_allow` empty (`:660`, `:718`) and allow only Ping, UnlockData and RekeyData on agents (`:705`); with those defaults nothing is gained.
- V[T] Shown, stock policy (probes B1-B4): a direct call ran `/usr/bin/id` through Exec on a RemoteVM whose policy says `ask`; pulled a file through FileCopy; ran Exec on a second RemoteVM the policy gave this caller no access to; reached the agent's desktop socket with `desktop_grants: []`. Each returned exit 0 with no prompt.
- V[T] Without lines 160-162 each of those calls got `Request refused` (exit 126), while Ping through the RemoteVM still reached the agent and the policy still resolved an approved Exec and dom0's `qubes.GetAppmenus` to the relay (L1-L3). Stock again, the four calls succeeded again.
- V[T] The repository's test suite passes 141/141 with lines 160-162 removed (reviewer's run, `evidence/salt-config-tests-and-hashes.txt`).
- V[L] Not covered: Exec and FileCopy were enabled on the test agents (the defaults leave them off); the agents ran on loopback inside the relay qube; a test listener stood in for Xpra on the desktop socket; the policy was a hand-written equivalent of the rendered state; `qubes.StartApp` was not probed.
- V[W] Fix direction: delete the per-caller allow loop (`grpc-policy.sls:160-162`) and its comment, keep the deny (`:165`). Line 164 (`@adminvm`) is not needed for dom0's own calls either (L3 resolved without a direct call) but is harmless.
- V[R] The SSH policy in qubes-air has the same rule (`dom0-scripts/policy.d/30-qubes-air.policy:68`), reported there.
- P Agent-side limits seen in the run: `qubesair.UnlockData` and `qubesair.RekeyData` are refused by the agent for a relay certificate (probes B5a, B5b), so the bypass does not reach them.
- X The refuted claim that the bypass runs UnlockData or RekeyData; the ConnectTCP remark (intended design); "zone tags"; earlier patches.

## Report B: qubes-air, `qubesair.SSHProxy` (finding 01b, sec:low)

- V[S] Every qube tagged `remote-work` can call `qubesair.SSHProxy` on the relay directly; dom0 allows it with no prompt, and the relay's SSH transport forwards whatever service and RemoteVM the argument names.
- V[S] Attacker: a compromised local qube tagged `remote-work`. It controls the target and service it passes to `qrexec-client-vm`.
- V[S] What it skips: the `ask` for `qubesair.Exec` and `qubesair.Deploy` (`30-qubes-air.policy:51`, `:54`) and the deny for every other service to a RemoteVM (`:58`).
- V[S] Precondition: `30-qubes-air.policy` is installed and the RemoteVMs use the SSH transport (`create-remotevm.sh:29` default). The readme no longer lists `dom0-scripts/init-qubes-air.sh`, which installs this file, as the install entry; the gRPC transport deployed from qubes-salt-config is the current path.
- V[T] Shown, stock policy (probes B6, B7): direct calls for `qubesair.Exec` on a tagged RemoteVM and `qubes.VMRootShell` on an untagged one reached the relay's SSH transport, which ran `ssh ... qrexec-client-vm --source-qube=work-client <remote> <service>` (exit 0, no prompt). Without line 68 both got `Request refused` (exit 126) and Ping through the RemoteVM still reached the transport (L4).
- V[L] Not covered: the relay's `ssh` was a stub that printed its arguments, so nothing ran on a remote host; a remote Qubes host applies its own policy to the forwarded call.
- V[W] Fix direction: delete line 68 and the comments that describe a second authorization layer (`:31-33`, `:62-65`), and close note `[C1]`. `docs/grpc-transport-design.md:158-160` cites line 68.
- V[R] `docs/security-controls.md:641` already lists `qubesair.SSHProxy` as untested with "delete or harden" undecided; deleting the transport would remove this rule with it.
- X The hardening remarks about the SSHProxy script (no character checks, no `--`): not security, tracker only.
