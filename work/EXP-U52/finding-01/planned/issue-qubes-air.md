# Title
policy: local AppVMs can bypass RemoteVM ask/deny rules by calling qubesair.SSHProxy directly on the relay [sec:mid]

# Body
A compromised local AppVM tagged `remote-work` can bypass every `ask` and `deny` rule in `dom0-scripts/policy.d/30-qubes-air.policy` and invoke arbitrary services on any RemoteVM registered on the relay without a dom0 prompt.

Why this is a security issue: the attacker is any local AppVM tagged `remote-work` (which controls the target and service name passed to `qrexec-client-vm`), the boundary crossed is the dom0 qrexec authorization gate separating local AppVMs from RemoteVMs (`ask` for `qubesair.Exec` and `qubesair.Deploy`, `deny` for everything else and for untagged RemoteVMs), the precondition is installing `dom0-scripts/policy.d/30-qubes-air.policy` as documented (commit `0fc61e9`), and live testing on Qubes OS 4.3.2 showed direct `qubesair.SSHProxy` calls to the relay executing `qubesair.Exec` and `qubes.VMRootShell` on both tagged and untagged RemoteVMs with exit code 0.

## Cause

Line 68 of `dom0-scripts/policy.d/30-qubes-air.policy` allows `@tag:remote-work` to call `qubesair.SSHProxy` directly on `@tag:relay` with wildcard argument `*`:

```
qubesair.SSHProxy       *   @tag:remote-work   @tag:relay         allow
```

The comments assume dom0 evaluates policy twice for a RemoteVM call (Section A on the RemoteVM, then Section B on the relay). On Qubes OS R4.3 (`qubes-core-qrexec` `qrexec/policy/parser.py`, `AllowResolution`), dom0 rewrites an allowed RemoteVM call to `target=<relayvm>` and `service=<transport_rpc>+<remote>+<service><arg>` internally without running a second policy lookup for `transport_rpc`.

Because of line 68, a local `@tag:remote-work` qube can skip the RemoteVM target and call the relay directly:

```sh
qrexec-client-vm sys-relay-pve qubesair.SSHProxy+remote-dev-1+qubesair.Exec
```

The same pattern affects `qubesair.GrpcProxy` in `slchris/qubes-salt-config` (`salt/mgmt/remotevm/grpc-policy.sls`), where `qubesair.GrpcProxy * <caller> <relay> allow` lets callers bypass `ask`/`deny` rules for `qubesair.Exec`, `qubesair.FileCopy`, `qubes.StartApp`, `qubesair.UnlockData`, and `qubesair.RekeyData`.

Separately, `relay/transport/qubesair.SSHProxy` does not validate `$target`, `$service`, `$remote_qube`, or `$source_qube` against an allowlist, does not pass `--` to `ssh` or `qrexec-client-vm`, and leaves the trailing `+` that Qubes appends on no-argument RemoteVM calls (`qubesair.Ping+`).

## Observed on Qubes OS 4.3.2

Tested on bare-metal Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, Xen 4.19.6, KSM off) using the verbatim `relay/transport/qubesair.SSHProxy` script and a mock `ssh` binary in a throwaway relay qube (no live remote host required because the bypass happens in local dom0 policy evaluation).

| Call from `remote-work` AppVM | Stock policy | Section B `allow` removed | Reverted to stock |
|---|---|---|---|
| `qrexec-client-vm remote-test-dev1 qubesair.Ping` (legit) | allowed (exit 0) | allowed (exit 0) | allowed (exit 0) |
| `qrexec-client-vm test-air-relay qubesair.SSHProxy+remote-test-dev1+qubesair.Exec` | bypassed (exit 0) | `Request refused` (exit 126) | bypassed (exit 0) |
| `qrexec-client-vm test-air-relay qubesair.SSHProxy+remote-test-secret2+qubes.VMRootShell` | bypassed (exit 0) | `Request refused` (exit 126) | bypassed (exit 0) |

Decisive lines before and after removing line 68:

```text
# Before (stock policy):
qubesair.SSHProxy: 转发: source=test-air-work target=remote-test-dev1(remote=dev1) service=qubesair.Exec
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=test-air-work ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=test-air-work dev1 qubesair.Exec
EXIT=0

# After (only `qubesair.SSHProxy * @anyvm @anyvm deny` kept):
Request refused
EXIT=126
```

## Fix

Remove the `allow` line for `qubesair.SSHProxy` in `dom0-scripts/policy.d/30-qubes-air.policy` so only `qubesair.SSHProxy * @anyvm @anyvm deny` remains. Legitimate RemoteVM calls through Section A continue to work because dom0 invokes the relay transport internally after Section A passes. Also validate `$target`, `$service`, `$remote_qube`, and `$source_qube` in `relay/transport/qubesair.SSHProxy`, strip a single trailing `+`, and pass `-T` and `--`.

I have a minimal patch and full three-arm proof ready if you would like a pull request.

<details><summary>Full proof reference</summary>

Full verbatim three-arm log and policy-matrix output: `<PROOF_URL>`

</details>

Reported with AI assistance.
