# Title
policy: remote-work qubes bypass RemoteVM ask/deny via SSHProxy [sec:mid]

# Body
Any local app qube tagged `remote-work` can bypass every RemoteVM confirmation prompt, deny fallback, and `remote-zone` tag check by calling the relay SSH transport service directly.

Security grounds: a compromised local qube tagged `remote-work` controls the target and service passed to `qrexec-client-vm` and crosses the dom0 qrexec boundary protecting RemoteVMs (where `qubesair.Exec` and `qubesair.Deploy` require confirmation and other services or untagged RemoteVMs are denied). Precondition: installing `dom0-scripts/policy.d/30-qubes-air.policy` (`0fc61e9`, `v0.2.3`). Shown: on Qubes OS 4.3.2, a tagged caller invoked `qubesair.Exec` on a tagged RemoteVM and `qubes.VMRootShell` on an untagged RemoteVM directly through `qubesair.SSHProxy` with exit code 0 and no dom0 prompt.

Line 68 of `dom0-scripts/policy.d/30-qubes-air.policy` allows `@tag:remote-work` to call `qubesair.SSHProxy` directly on `@tag:relay`. In Qubes OS R4.3, `qubes-core-qrexec` (`AllowResolution.execute()`) rewrites an authorized RemoteVM call to the relay internally after Section A passes, without a second policy lookup, so line 68 is unused by normal calls and lets callers skip Section A.

```text
# Before (stock policy, line 68 present):
$ qrexec-client-vm relay-vm qubesair.SSHProxy+remote-dev1+qubesair.Exec
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work-client ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=work-client dev1 qubesair.Exec
$ qrexec-client-vm relay-vm qubesair.SSHProxy+remote-secret2+qubes.VMRootShell
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work-client ARGV=-F /home/user/.ssh/config secret2 qrexec-client-vm --source-qube=work-client secret2 qubes.VMRootShell
# After (only 'qubesair.SSHProxy * @anyvm @anyvm deny' kept): Request refused (exit 126)
```

Removing line 68 (and updating `docs/grpc-transport-design.md:159`), keeping only `qubesair.SSHProxy * @anyvm @anyvm deny`, blocks direct relay calls while legitimate RemoteVM calls (`qubesair.Ping`) keep working. The companion policy in `slchris/qubes-salt-config` (`grpc-policy.sls:160-165`) has the same issue for `qubesair.GrpcProxy` (reported separately).

Tested on Qubes OS 4.3.2 (`qubes-core-qrexec-dom0-4.3.15-1.fc41`) using verbatim `relay/transport/qubesair.SSHProxy` and a mock `ssh` binary in the relay qube rather than a remote host. Full proof: <PROOF_URL>

<details><summary>Observed before, after, and reverted trace on Qubes OS 4.3.2</summary>

```text
--- Before (stock policy, line 68 present) ---
Legit remote-dev1 qubesair.Ping -> SSH_PROXY_REACHED ... dev1 qubesair.Ping+ (EXIT=0)
Direct relay-vm qubesair.SSHProxy+remote-dev1+qubesair.Exec -> SSH_PROXY_REACHED ... dev1 qubesair.Exec (EXIT=0)
Direct relay-vm qubesair.SSHProxy+remote-secret2+qubes.VMRootShell -> SSH_PROXY_REACHED ... secret2 qubes.VMRootShell (EXIT=0)

--- After (line 68 removed; only qubesair.SSHProxy * @anyvm @anyvm deny kept) ---
Legit remote-dev1 qubesair.Ping -> SSH_PROXY_REACHED ... dev1 qubesair.Ping+ (EXIT=0)
Direct relay-vm qubesair.SSHProxy+remote-dev1+qubesair.Exec -> Request refused (EXIT=126)
Direct relay-vm qubesair.SSHProxy+remote-secret2+qubes.VMRootShell -> Request refused (EXIT=126)

--- Reverted to stock policy ---
Both direct SSHProxy bypasses succeeded again (EXIT=0).
```

</details>

Written with AI assistance.
