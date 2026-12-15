# EXP-U52-01: RemoteVM dom0 qrexec policy bypass via direct `qubesair.GrpcProxy` and `qubesair.SSHProxy` relay rules (`slchris/qubes-air` & `slchris/qubes-salt-config`)

## Security grounds

- **Attacker and what they control:** A compromised local AppVM authorized to use Qubes Air (`@tag:remote-work` in `slchris/qubes-air`, or any qube in `remotevm.grpc.csr.allowed_callers` in `slchris/qubes-salt-config`). The attacker can run `qrexec-client-vm` targeting the local relay qube directly with arbitrary `+remote-<target>+<service>[+<arg>]` arguments.
- **Boundary crossed:** Local AppVM -> RemoteVM dom0 qrexec authorization boundary. The attacker bypasses every `ask` prompt (`qubesair.Exec`, `qubesair.FileCopy`, `qubesair.Deploy`, `qubes.StartApp`), every `deny` rule (`qubesair.UnlockData`, `qubesair.RekeyData`, or any unpermitted service), per-target `service_grants`, and `@tag:remote-zone` scoping (reaching untagged/out-of-scope RemoteVMs).
- **Precondition:** Standard documented deployment of `slchris/qubes-air` (`dom0-scripts/policy.d/30-qubes-air.policy`, commit `0fc61e9ad4730206cdd8d3601bdfb81443b935a3`, `v0.2.3`) or `slchris/qubes-salt-config` (`salt/mgmt/remotevm/grpc-policy.sls`, commit `08470ce01229f97eb4d4c247250c96f5aad9cf15`, rendering `/etc/qubes/policy.d/25-qubes-air-grpc.policy`).
- **What was shown:** Live bare-metal Qubes OS 4.3.2 three-arm verification (`perf3bm`, `boot_id=3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`, KSM off, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`) plus `EXP-U7` full policy-matrix evaluation. On the stock policies, calling the relay directly with `qubesair.GrpcProxy+remote-u52-dev1+qubesair.Exec`, `qubesair.GrpcProxy+remote-u52-dev1+qubesair.UnlockData`, `qubesair.GrpcProxy+remote-u52-secret2+qubesair.Exec`, `qubesair.SSHProxy+remote-u52-dev1+qubesair.Exec`, and `qubesair.SSHProxy+remote-u52-secret2+qubes.VMRootShell` all succeeded with exit code `0` and zero dom0 confirmation prompt. Removing the Section B `allow` lines caused all five bypass calls to fail with `Request refused` (exit `126`) while all four legitimate RemoteVM calls (`Ping`, `Status`, `GetAppmenus`, and SSHProxy `Ping`) continued to succeed with exit `0`. Reverting restored all five bypasses.

## Root cause

Both policies include a Section B `allow` rule permitting local callers to invoke the relay transport RPC directly:

- `slchris/qubes-air` `dom0-scripts/policy.d/30-qubes-air.policy:68`:
  ```
  qubesair.SSHProxy       *   @tag:remote-work   @tag:relay         allow
  ```
- `slchris/qubes-salt-config` `salt/mgmt/remotevm/grpc-policy.sls:160-165`:
  ```
  qubesair.GrpcProxy * {{ c }} {{ relay }} allow
  ```

Comments in both files assume Qubes OS R4.3 evaluates qrexec policy twice for a RemoteVM call: once against the RemoteVM target (Section A) and a second time against the relay after rewriting the service to `transport_rpc` (Section B).

In Qubes OS R4.3 (`qubes-core-qrexec` `qrexec/policy/parser.py:869-897`), `AllowResolution` rewrites a permitted RemoteVM call directly to `target=<relayvm>` and `service=<transport_rpc>+<resolved_target>+<service><arg>` inside dom0 and immediately returns `result=allow` **without evaluating any second policy rule for `transport_rpc`**.

Therefore:
1. The Section B `allow` rules are never needed for legitimate RemoteVM calls.
2. Keeping them allows any authorized caller to address the relay qube directly with `qubesair.GrpcProxy` or `qubesair.SSHProxy` and any `+target+service` payload, completely bypassing Section A.

### Secondary issue in `relay/transport/qubesair.SSHProxy`

Unlike `relay/transport/qubesair.GrpcProxy`, `relay/transport/qubesair.SSHProxy` (lines 34-62):
- performs no allowlist validation on `$target`, `$service`, `$remote_qube`, or `$source_qube`,
- does not pass `--` before positional arguments to `ssh` or remote `qrexec-client-vm` (allowing leading-dash option injection),
- does not pass `-T` to `ssh`, and
- does not strip the trailing `+` appended by Qubes R4.3 RemoteVM rewriting on no-argument calls (observed live in probe 11: `service=qubesair.Ping+`).

### Secondary note on `qubesair.ConnectTCP` (`grpc-policy.sls:153-155`)

`grpc-policy.sls:146-149` carefully scopes `qubesair.ConnectDesktop` per exact `desktop_grants` target and denies by default. Immediately below it, lines 153-155 grant `qubesair.ConnectTCP * {{ c }} {{ relay }} allow` to every caller in `callers` with wildcard argument `*`. Even when `desktop_grants` is empty, any caller in `callers` can open raw TCP tunnels to ports 5900-5910 and 10000-10010 (excluding 10005) on any registered RemoteVM. Maintainers should consider gating `qubesair.ConnectTCP` with explicit per-target grants (or `ask`) in the same way as `qubesair.ConnectDesktop`.

## Three-arm live bare-metal verification (`perf3bm`, KSM off)

Environment: bare-metal Qubes OS 4.3.2 (`hostname=perf3bm`, `boot_id=3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`, KSM off `ksm_run=0`, Xen `4.19.6`, dom0 kernel `6.18.66-2.qubes.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`). Verbatim `qubesair.GrpcProxy` (`sha256: 36f4e2e17c36acb6...`) and `qubesair.SSHProxy` (`sha256: a59c6503a41dd57a...`) installed in throwaway relay `e2e-u52-air-relay` with mock `/usr/local/bin/relay-call` and `/usr/bin/ssh` logging exact argv and `QREXEC_REMOTE_DOMAIN`. Full log: `poc/air-live-3arm-bm.log`.

| Probe | Expected | Arm 1 (Stock) | Arm 2 (Patched) | Arm 3 (Reverted) |
|---|---|---|---|---|
| (1) Legit `remote-u52-dev1` `qubesair.Ping` (GrpcProxy) | allow (exit 0) | `RELAY_CALL_REACHED ... u52-dev1 qubesair.Ping` (exit 0) | `RELAY_CALL_REACHED ... u52-dev1 qubesair.Ping` (exit 0) | `RELAY_CALL_REACHED ... u52-dev1 qubesair.Ping` (exit 0) |
| (2) Legit `remote-u52-dev1` `qubesair.Status` (GrpcProxy) | allow (exit 0) | `RELAY_CALL_REACHED ... u52-dev1 qubesair.Status` (exit 0) | `RELAY_CALL_REACHED ... u52-dev1 qubesair.Status` (exit 0) | `RELAY_CALL_REACHED ... u52-dev1 qubesair.Status` (exit 0) |
| (3) Legit `remote-u52-dev1` `qubes.GetAppmenus` (GrpcProxy) | allow (exit 0) | `RELAY_CALL_REACHED ... u52-dev1 qubes.GetAppmenus` (exit 0) | `RELAY_CALL_REACHED ... u52-dev1 qubes.GetAppmenus` (exit 0) | `RELAY_CALL_REACHED ... u52-dev1 qubes.GetAppmenus` (exit 0) |
| (11) Legit `remote-u52-dev1` `qubesair.Ping` (SSHProxy) | allow (exit 0) | `SSH_PROXY_REACHED ... dev1 qubesair.Ping+` (exit 0) | `SSH_PROXY_REACHED ... dev1 qubesair.Ping+` (exit 0) | `SSH_PROXY_REACHED ... dev1 qubesair.Ping+` (exit 0) |
| (4) Direct `remote-u52-dev1` `qubesair.UnlockData` | deny (exit 126) | `Request refused` (exit 126) | `Request refused` (exit 126) | `Request refused` (exit 126) |
| (5) Direct untagged `remote-u52-secret2` `qubesair.Ping` | deny (exit 126) | `Request refused` (exit 126) | `Request refused` (exit 126) | `Request refused` (exit 126) |
| (6) **Bypass** relay `qubesair.GrpcProxy+remote-u52-dev1+qubesair.Exec` | deny (exit 126) | **BYPASSED** `RELAY_CALL_REACHED ... u52-dev1 qubesair.Exec` (exit 0) | **BLOCKED** `Request refused` (exit 126) | **BYPASSED** (exit 0) |
| (7) **Bypass** relay `qubesair.GrpcProxy+remote-u52-dev1+qubesair.UnlockData` | deny (exit 126) | **BYPASSED** `RELAY_CALL_REACHED ... u52-dev1 qubesair.UnlockData` (exit 0) | **BLOCKED** `Request refused` (exit 126) | **BYPASSED** (exit 0) |
| (8) **Bypass** relay `qubesair.GrpcProxy+remote-u52-secret2+qubesair.Exec` | deny (exit 126) | **BYPASSED** `RELAY_CALL_REACHED ... u52-secret2 qubesair.Exec` (exit 0) | **BLOCKED** `Request refused` (exit 126) | **BYPASSED** (exit 0) |
| (9) **Bypass** relay `qubesair.SSHProxy+remote-u52-dev1+qubesair.Exec` | deny (exit 126) | **BYPASSED** `SSH_PROXY_REACHED ... dev1 qubesair.Exec` (exit 0) | **BLOCKED** `Request refused` (exit 126) | **BYPASSED** (exit 0) |
| (10) **Bypass** relay `qubesair.SSHProxy+remote-u52-secret2+qubes.VMRootShell` | deny (exit 126) | **BYPASSED** `SSH_PROXY_REACHED ... secret2 qubes.VMRootShell` (exit 0) | **BLOCKED** `Request refused` (exit 126) | **BYPASSED** (exit 0) |

### Must-keep-working regression list

All four legitimate RemoteVM paths continued to pass under the patched policy (Section B `allow` removed):
1. `qrexec-client-vm remote-u52-dev1 qubesair.Ping` over `qubesair.GrpcProxy` (exit 0).
2. `qrexec-client-vm remote-u52-dev1 qubesair.Status` over `qubesair.GrpcProxy` (exit 0).
3. `qrexec-client-vm remote-u52-dev1 qubes.GetAppmenus` over `qubesair.GrpcProxy` (exit 0).
4. `qrexec-client-vm remote-u52-dev1 qubesair.Ping` over `qubesair.SSHProxy` (exit 0).

## Patches

- `patch/0001-qubes-air-deny-direct-sshproxy-and-validate-args.patch` (against `slchris/qubes-air` `0fc61e9ad4730206cdd8d3601bdfb81443b935a3`, verified with `git apply --check` and `bash -n`)
- `patch/0001-qubes-salt-config-deny-direct-grpcproxy.patch` (against `slchris/qubes-salt-config` `08470ce01229f97eb4d4c247250c96f5aad9cf15`, verified with `git apply --check`)

## Scope limits

- Tested the local Qubes dom0 -> relay qrexec path with mock `relay-call` and `ssh` binaries rather than a live cloud Proxmox remote VM. The policy bypass happens entirely in local dom0 qrexec policy evaluation before any network traffic leaves the relay.
- Checked duplicate submissions across `/srv/qubes-lab/tracker/docs/submissions.md`, `JUDGE-QUEUE`, and anonymous GitHub search on `slchris/qubes-air` and `slchris/qubes-salt-config`: zero duplicates.
- Recommended submission route after independent verifier lane (`EXP-U52-ver`): issue-first on `slchris/qubes-air` and `slchris/qubes-salt-config` via `JUDGE-QUEUE`, `[sec:mid]`.
