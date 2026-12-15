# Title
remotevm: callers can bypass RemoteVM ask/deny rules by calling qubesair.GrpcProxy directly on the relay [sec:mid]

# Body
Any qube listed in `remotevm.grpc.csr.allowed_callers` can bypass every `ask` and `deny` rule in `salt/mgmt/remotevm/grpc-policy.sls` (rendered as `/etc/qubes/policy.d/25-qubes-air-grpc.policy`) by calling `qubesair.GrpcProxy` directly on the relay qube.

Why this is a security issue: the attacker is a compromised caller qube in `allowed_callers` (which controls the target and service name passed to `qrexec-client-vm`), the boundary crossed is the dom0 qrexec authorization policy gating `qubesair.Exec`, `qubesair.FileCopy`, `qubes.StartApp` (`ask`), `qubesair.UnlockData` and `qubesair.RekeyData` (`deny`), per-target `service_grants`, and `@tag:remote-zone` membership, the precondition is deploying `mgmt.remotevm.grpc-policy` (commit `08470ce`), and live testing on Qubes OS 4.3.2 showed direct `qubesair.GrpcProxy` calls reaching `qubesair.Exec`, `qubesair.UnlockData`, and untagged RemoteVMs with exit code 0 and no dom0 prompt.

## Cause

Lines 160-165 of `salt/mgmt/remotevm/grpc-policy.sls` allow each caller to call `qubesair.GrpcProxy` directly on `{{ relay }}` with argument `*`:

```
qubesair.GrpcProxy * {{ c }} {{ relay }} allow
```

On Qubes OS R4.3 (`qubes-core-qrexec` `qrexec/policy/parser.py`, `AllowResolution`), dom0 rewrites an authorized RemoteVM call to `target=<relayvm>` and `service=qubesair.GrpcProxy+<remote>+<service><arg>` internally after Section A passes, without running a second policy lookup for `qubesair.GrpcProxy`. Keeping the direct `allow` lines is unnecessary for legitimate RemoteVM calls and lets any allowed caller skip Section A completely:

```sh
qrexec-client-vm mgmt-jump qubesair.GrpcProxy+remote-dev1+qubesair.Exec
qrexec-client-vm mgmt-jump qubesair.GrpcProxy+remote-dev1+qubesair.UnlockData
```

As a secondary note, line 154 (`qubesair.ConnectTCP * {{ c }} {{ relay }} allow`) also allows every caller in `allowed_callers` to open TCP tunnels to ports 5900-5910 and 10000-10010 (excluding 10005) on any RemoteVM even when `desktop_grants` is empty and `qubesair.ConnectDesktop` is denied.

## Observed on Qubes OS 4.3.2

Tested on bare-metal Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, Xen 4.19.6, KSM off) using the verbatim `qubesair.GrpcProxy` handler and a mock `relay-call` binary in a throwaway relay qube (no remote Proxmox host required because the bypass occurs in local dom0 policy evaluation).

| Call from allowed caller | Stock `25-qubes-air-grpc.policy` | Section B `allow` removed | Reverted to stock |
|---|---|---|---|
| `remote-test-dev1` `qubesair.Ping` (legit) | allowed (exit 0) | allowed (exit 0) | allowed (exit 0) |
| `remote-test-dev1` `qubesair.Status` (legit) | allowed (exit 0) | allowed (exit 0) | allowed (exit 0) |
| `remote-test-dev1` `qubes.GetAppmenus` (legit) | allowed (exit 0) | allowed (exit 0) | allowed (exit 0) |
| `relay` `qubesair.GrpcProxy+remote-test-dev1+qubesair.Exec` | bypassed (exit 0) | `Request refused` (exit 126) | bypassed (exit 0) |
| `relay` `qubesair.GrpcProxy+remote-test-dev1+qubesair.UnlockData` | bypassed (exit 0) | `Request refused` (exit 126) | bypassed (exit 0) |
| `relay` `qubesair.GrpcProxy+remote-test-secret2+qubesair.Exec` | bypassed (exit 0) | `Request refused` (exit 126) | bypassed (exit 0) |

Decisive lines before and after removing the Section B `allow` rules:

```text
# Before (stock policy):
qubesair.GrpcProxy: 转发: source=test-air-work target=remote-test-dev1 service=qubesair.UnlockData
RELAY_CALL_REACHED QREXEC_REMOTE_DOMAIN=test-air-work ARGV=-timeout 180s ... test-dev1 qubesair.UnlockData
EXIT=0

# After (only `qubesair.GrpcProxy * @anyvm @anyvm deny` kept):
Request refused
EXIT=126
```

## Fix

Remove the `qubesair.GrpcProxy * {{ c }} {{ relay }} allow` (and `@adminvm`) lines from `salt/mgmt/remotevm/grpc-policy.sls`, leaving only `qubesair.GrpcProxy * @anyvm @anyvm deny`. Legitimate RemoteVM calls (`qubesair.Ping`, `qubesair.Status`, `qubes.GetAppmenus`, and `ask`-approved `Exec`/`FileCopy`/`StartApp`) continue to reach `qubesair.GrpcProxy` through dom0's internal RemoteVM rewrite.

I have a minimal patch and full three-arm proof ready if you would like a pull request.

<details><summary>Full proof reference</summary>

Full verbatim three-arm log and policy-matrix output: `<PROOF_URL>`

</details>

Reported with AI assistance.
