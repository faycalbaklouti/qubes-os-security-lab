# slchris/qubes-air and slchris/qubes-salt-config: RemoteVM dom0 qrexec policy bypass via direct relay transport rules

End-to-end verification record for the direct `qubesair.GrpcProxy` and `qubesair.SSHProxy` qrexec policy bypasses in `slchris/qubes-salt-config` (`salt/mgmt/remotevm/grpc-policy.sls`, commit `08470ce01229f97eb4d4c247250c96f5aad9cf15`) and `slchris/qubes-air` (`dom0-scripts/policy.d/30-qubes-air.policy`, commit `0fc61e9ad4730206cdd8d3601bdfb81443b935a3`, release `v0.2.3`). Verified on 14 December 2026.

## Summary

Both policies grant local callers direct `allow` access to the RemoteVM transport service on the relay qube (`qubesair.GrpcProxy * <caller> <relay> allow` in `grpc-policy.sls:160-165` and `qubesair.SSHProxy * @tag:remote-work @tag:relay allow` in `30-qubes-air.policy:68`).

In Qubes OS R4.3 (`qubes-core-qrexec` `v4.3.15` and upstream `main` `af105736920a`, `qrexec/policy/parser.py`, `AllowResolution.execute()`), dom0 evaluates Section A once, rewrites an authorized RemoteVM call internally to `target=<relayvm>` and `service=<transport_rpc>+<target>+<service><arg>`, and returns `result=allow` directly without evaluating a second policy rule for `transport_rpc`.

Because of those direct `allow` lines, any authorized local caller can target the relay qube directly and skip Section A completely:

- On `qubes-salt-config` with the shipped `v0.2.3` `relay-call` and `qubes-air-agent` binaries: bypasses `qubesair.Exec` (`ask`), `qubesair.FileCopy` (`ask` / `service_grants`), `qubes.StartApp` (`ask`), `@tag:remote-zone` scoping (reaching untagged RemoteVMs whose endpoints are in the relay QubesDB), and `qubesair.ConnectDesktop` (`deny` / empty `desktop_grants`) by invoking `qubesair.StreamDesktop` through `qubesair.GrpcProxy`.
- On `qubes-air` (`30-qubes-air.policy`): bypasses `qubesair.Exec` (`ask`), `qubesair.Deploy` (`ask`), `* * @anyvm @tag:remote-zone deny`, and `@tag:remote-zone` scoping via direct `qubesair.SSHProxy`.
- Agent defense verified: `qubes-air-agent` `v0.2.3` (`authorizePrivilegedServiceCaller`) still refuses `qubesair.UnlockData`, `qubesair.RekeyData`, `qubesair.BeginBootstrap`, and `qubesair.CompleteBootstrap` when called with a relay certificate (`CN="console-unlock"` / `"console-bootstrap"` required). Those calls bypass local dom0 deny and reach the agent over mTLS, where the agent returns `remote: DENIED`.

## Environment and shipped artifacts tested

- Host: bare-metal Qubes OS 4.3.2, Xen `4.19.6`, dom0 kernel `6.18.66-2.qubes.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, KSM off (`ksm_run=0`).
- Official `slchris/qubes-air` `v0.2.3` binaries (SHA-256 verified against `slchris/qubes-salt-config` `salt/config.jinja`):
  - `relay-call`: `54110a19ad34bb1c65f732df296d6ef1665ca5e8be5061347807277a4747b388` (`relay-call version=v0.2.3 revision=0fc61e9ad4730206cdd8d3601bdfb81443b935a3`)
  - `qubes-air-agent_0.2.3_amd64.deb`: `ed0faadd37eb3d2d78c42b860876f0a56913a2ae385ae4aa393b38f2664661cf` (`qubes-air-agent 0.2.3`, binary SHA-256 `ce4a7cc0ef11408595579cf80ba1b17088e490a1751debd2daa1b2c7f2127dab`)
  - `qubesair.GrpcProxy`: `36f4e2e17c36acb63a0845990b4a4a8251ca6aabc7f3dd7d296c38f236c244d5`
  - `qubesair.SSHProxy`: `a59c6503a41dd57a161dbd1708e88850b22a3e9f5341cea2e85f9350ad6f5250`
  - `qubesair.ConnectDesktop`: `b385dc0f3ddc83a57bcd47b04fb8134d80cb10c65ad7a2e589af6b9ee4503b8d`
- Setup: Two real `qubes-air-agent` `v0.2.3` instances (`dev1` on `127.0.0.1:8443`, tagged `remote-zone`; `secret2` on `127.0.0.1:8444`, untagged) with real fleet CA mTLS (`spiffe://qubes-air/role/{agent,relay}`), signed revocation HTTP server, and a UID-1000 Unix socket listener at `/run/qubes-air-desktop/xpra.sock`. The `SSHProxy` probes used a mock `ssh` binary logging `QREXEC_REMOTE_DOMAIN` and `ARGV`.
- Role-name mapping for shared-host logs: throwaway per-run qube and tag names on the shared bare-metal host were consistently mapped in `air-real-v023-3arm-scrubbed.log` and `traces.md` to role names (`work-client`, `relay-vm`, `remote-dev1`, `remote-secret2`, tags `remote-work`, `remote-zone`, `relay`).

## Three-arm verification table

Full scrubbed verbatim log: [`air-real-v023-3arm-scrubbed.log`](air-real-v023-3arm-scrubbed.log).

| Probe | Expected | Arm 1 (Stock policy) | Arm 2 (Section B `allow` removed) | Arm 3 (Reverted to stock) |
|---|---|---|---|---|
| (L1) Legit RemoteVM `qubesair.Ping` (real `GrpcProxy` -> `relay-call` -> `qubes-air-agent`) | allow (exit 0) | `pong dev1 ...` (exit 0) | `pong dev1 ...` (exit 0) | `pong dev1 ...` (exit 0) |
| (L2) Legit RemoteVM `ask`-approved `qubesair.Exec` (`qrexec-policy-exec --assume-yes-for-ask`) | allow rewrite (exit 0) | `result=allow`, `target=relay-vm`, `service=qubesair.GrpcProxy+remote-dev1+qubesair.Exec+` (exit 0) | `result=allow`, `target=relay-vm`, `service=qubesair.GrpcProxy+remote-dev1+qubesair.Exec+` (exit 0) | `result=allow` (exit 0) |
| (L3) Legit `@adminvm` (`dom0`) `qubes.GetAppmenus` (`qrexec-policy-exec`) | allow rewrite (exit 0) | `result=allow`, `target=relay-vm` (exit 0) | `result=allow`, `target=relay-vm` (exit 0) | `result=allow` (exit 0) |
| (L4) Legit RemoteVM `qubesair.Ping` (`SSHProxy`) | allow (exit 0) | `SSH_PROXY_REACHED ... qubesair.Ping+` (exit 0) | `SSH_PROXY_REACHED ... qubesair.Ping+` (exit 0) | `SSH_PROXY_REACHED ... qubesair.Ping+` (exit 0) |
| (D1-D4) Direct RemoteVM denies (`UnlockData`, `StreamDesktop`, `ConnectDesktop` with empty `desktop_grants`, untagged `remote-secret2` `Ping`) | deny (exit 126) | `Request refused` (exit 126) | `Request refused` (exit 126) | `Request refused` (exit 126) |
| (B1) Direct `GrpcProxy` -> `qubesair.Exec` (`["/usr/bin/id"]`, bypasses `ask`) | deny (exit 126) | **BYPASSED:** `uid=0(root) ...` (exit 0) | **BLOCKED:** `Request refused` (exit 126) | **BYPASSED:** `uid=0(root) ...` (exit 0) |
| (B2) Direct `GrpcProxy` -> `qubesair.FileCopy` (`pull`, bypasses `ask` & `service_grants`) | deny (exit 126) | **BYPASSED:** `SECRET_FROM_DEV1_REMOTE_AGENT` (exit 0) | **BLOCKED:** `Request refused` (exit 126) | **BYPASSED:** `SECRET_FROM_DEV1_REMOTE_AGENT` (exit 0) |
| (B3) Direct `GrpcProxy` -> untagged `remote-secret2` `qubesair.Exec` (bypasses `@tag:remote-zone`) | deny (exit 126) | **BYPASSED:** `uid=0(root) ...` on `secret2` agent (exit 0) | **BLOCKED:** `Request refused` (exit 126) | **BYPASSED:** `uid=0(root) ...` (exit 0) |
| (B4) Direct `GrpcProxy` -> `qubesair.StreamDesktop` (bypasses `ConnectDesktop` `deny` / empty `desktop_grants`) | deny (exit 126) | **BYPASSED:** `XPRA_DESKTOP_SOCKET_REACHED_UID1000` (exit 0) | **BLOCKED:** `Request refused` (exit 126) | **BYPASSED:** `XPRA_DESKTOP_SOCKET_REACHED_UID1000` (exit 0) |
| (B5a/b) Direct `GrpcProxy` -> `qubesair.UnlockData` & `qubesair.RekeyData` (agent CN check) | deny in dom0 (exit 126) | Bypassed dom0, reached agent; agent returned `remote: DENIED` (exit 1) | **BLOCKED in dom0:** `Request refused` (exit 126) | Bypassed dom0; agent returned `remote: DENIED` (exit 1) |
| (B6/B7) Direct `SSHProxy` -> `qubesair.Exec` (`dev1`) & `qubes.VMRootShell` (untagged `secret2`) | deny (exit 126) | **BYPASSED:** `SSH_PROXY_REACHED` (exit 0) | **BLOCKED:** `Request refused` (exit 126) | **BYPASSED:** `SSH_PROXY_REACHED` (exit 0) |

## Must-keep-working regression checks

Written before Arm 2 and verified in both stock and patched arms:
1. `qrexec-client-vm remote-dev1 qubesair.Ping` over `qubesair.GrpcProxy` (real `relay-call` + `qubes-air-agent`) -> `pong dev1 ...` (exit 0).
2. `qrexec-policy-exec --assume-yes-for-ask work-client remote-dev1 qubesair.Exec+` -> `result=allow`, `target=relay-vm`, `service=qubesair.GrpcProxy+remote-dev1+qubesair.Exec+` (exit 0).
3. `qrexec-policy-exec dom0 remote-dev1 qubes.GetAppmenus+` -> `result=allow`, `target=relay-vm`, `service=qubesair.GrpcProxy+remote-dev1+qubes.GetAppmenus+` (exit 0).
4. `qrexec-client-vm remote-dev1 qubesair.Ping` over `qubesair.SSHProxy` -> `SSH_PROXY_REACHED ... qubesair.Ping+` (exit 0).
5. `slchris/qubes-salt-config` existing test suite (`python3 -m unittest discover -s tests`) after removing Section B `qubesair.GrpcProxy` allow rules from `salt/mgmt/remotevm/grpc-policy.sls`: 141/141 tests pass (`OK`).

## Scope limits

- Both `qubes-air-agent` `v0.2.3` instances ran on loopback inside the relay qube rather than on a separate Proxmox KVM host, and `SSHProxy` used a mock `ssh` binary. The policy bypass happens entirely in local dom0 qrexec evaluation before traffic leaves the relay.
