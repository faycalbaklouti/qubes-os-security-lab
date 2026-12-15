# Proof: `slchris/qubes-air` & `slchris/qubes-salt-config` RemoteVM Direct-to-Relay qrexec Policy Bypass

## Tested revisions and environment

- `slchris/qubes-air`: `main` `0fc61e9ad4730206cdd8d3601bdfb81443b935a3` (`v0.2.3`), files `dom0-scripts/policy.d/30-qubes-air.policy` and `relay/transport/qubesair.SSHProxy` (SHA-256 `a59c6503a41dd57a161dbd1708e88850b22a3e9f5341cea2e85f9350ad6f5250`) and `relay/transport/qubesair.GrpcProxy` (SHA-256 `36f4e2e17c36acb63a0845990b4a4a8251ca6aabc7f3dd7d296c38f236c244d5`).
- `slchris/qubes-salt-config`: `main` `08470ce01229f97eb4d4c247250c96f5aad9cf15`, file `salt/mgmt/remotevm/grpc-policy.sls`.
- Live test environment: bare-metal Qubes OS 4.3.2, KSM off (`ksm_run=0`), Xen `4.19.6`, dom0 kernel `6.18.66-2.qubes.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`.
- Policy matrix environment: nested Qubes OS 4.3.2 lab (`KSM on at L0`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`), evaluating full policy matrices via `qrexec.policy.parser.FilePolicy`.

## Three-arm before/after/revert results

| Scenario | Arm 1 (Stock) | Arm 2 (Patched) | Arm 3 (Reverted) |
|---|---|---|---|
| Legit `remote-test-dev1` `qubesair.Ping` (GrpcProxy) | exit 0 (`RELAY_CALL_REACHED`) | exit 0 (`RELAY_CALL_REACHED`) | exit 0 (`RELAY_CALL_REACHED`) |
| Legit `remote-test-dev1` `qubesair.Status` (GrpcProxy) | exit 0 (`RELAY_CALL_REACHED`) | exit 0 (`RELAY_CALL_REACHED`) | exit 0 (`RELAY_CALL_REACHED`) |
| Legit `remote-test-dev1` `qubes.GetAppmenus` (GrpcProxy) | exit 0 (`RELAY_CALL_REACHED`) | exit 0 (`RELAY_CALL_REACHED`) | exit 0 (`RELAY_CALL_REACHED`) |
| Legit `remote-test-dev1` `qubesair.Ping` (SSHProxy) | exit 0 (`SSH_PROXY_REACHED`) | exit 0 (`SSH_PROXY_REACHED`) | exit 0 (`SSH_PROXY_REACHED`) |
| Bypass `relay` `qubesair.GrpcProxy+remote-test-dev1+qubesair.Exec` (`ask`) | **exit 0 (bypassed)** | `Request refused` (exit 126) | **exit 0 (bypassed)** |
| Bypass `relay` `qubesair.GrpcProxy+remote-test-dev1+qubesair.UnlockData` (`deny`) | **exit 0 (bypassed)** | `Request refused` (exit 126) | **exit 0 (bypassed)** |
| Bypass `relay` `qubesair.GrpcProxy+remote-test-secret2+qubesair.Exec` (untagged) | **exit 0 (bypassed)** | `Request refused` (exit 126) | **exit 0 (bypassed)** |
| Bypass `relay` `qubesair.SSHProxy+remote-test-dev1+qubesair.Exec` (`ask`) | **exit 0 (bypassed)** | `Request refused` (exit 126) | **exit 0 (bypassed)** |
| Bypass `relay` `qubesair.SSHProxy+remote-test-secret2+qubes.VMRootShell` (untagged) | **exit 0 (bypassed)** | `Request refused` (exit 126) | **exit 0 (bypassed)** |

## Must-keep-working regression list

1. Local caller -> tagged RemoteVM `qubesair.Ping` over `qubesair.GrpcProxy` (passed under patch, exit 0).
2. Local caller -> tagged RemoteVM `qubesair.Status` over `qubesair.GrpcProxy` (passed under patch, exit 0).
3. Local caller -> tagged RemoteVM `qubes.GetAppmenus` over `qubesair.GrpcProxy` (passed under patch, exit 0).
4. Local caller -> tagged RemoteVM `qubesair.Ping` over `qubesair.SSHProxy` (passed under patch, exit 0).

## What was not covered

- End-to-end execution against a cloud Proxmox host was replaced by mock `relay-call` and `ssh` binaries inside the throwaway relay qube, because the bypass and fix take place entirely inside local dom0 qrexec policy evaluation before traffic leaves the relay.

## Files

- `air-live-3arm-bm.log`: full verbatim bare-metal 3-arm trace.
- `policy-matrix-results.json`: full `qrexec.policy.parser.FilePolicy` matrix evaluation.
- `0001-qubes-air-deny-direct-sshproxy-and-validate-args.patch`: minimal patch for `slchris/qubes-air`.
- `0001-qubes-salt-config-deny-direct-grpcproxy.patch`: minimal patch for `slchris/qubes-salt-config`.
