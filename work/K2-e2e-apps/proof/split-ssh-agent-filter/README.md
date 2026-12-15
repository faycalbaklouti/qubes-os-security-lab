# split-ssh: filtering proxy for qubes.SshAgent (end-to-end proof)

With the current package, `qubes.SshAgent` connects a client qube straight to the vault's `ssh-agent` with `socat`, so a client can send any agent request. The three patches replace `socat` with a small filter that forwards only key listing, signing and the `session-bind@openssh.com` extension. Tested live on bare-metal Qubes OS 4.3.2 with real `ssh` logins. This is hardening; no key disclosure is involved.

## Environment

- Qubes OS 4.3.2 on bare metal, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), `qubes-core-dom0-4.3.53-1.fc41` (both runs; the header of each log records it).
- RPMs built with the repo's own `rpm_spec/split-ssh.spec.in` in a Fedora 44 container (`scripts/build.sh`):
  - `qubes-split-ssh-1.1.0-1.k2a.main` from upstream main b7082e9
  - `qubes-split-ssh-1.1.0-1.k2b.filter` from main + `patch/0001..0003`
- One throwaway template clone of `fedora-44-xfce` with the RPM, `openssh-server` and `softhsm` installed offline. Four throwaway qubes on it, no network: a vault (agent `work`, started with `split-ssh-agent@work`), clients A and B (`split-ssh-forwarder@work`), and an ssh server qube (sshd on port 22 as host `target`, a second sshd on port 2022 with another host key as host `other`), reached from the clients with `qvm-connect-tcp`.
- One dom0 policy file naming only these qubes (`30-e2e-k2.policy`, shown in each log), removed afterwards.
- Vault keys: ed25519, RSA 3072 (loaded with `-t 3600`), and an ed25519 key constrained with `ssh-add -h target`.

## Result (`logs/live-main.log` vs `logs/live-filter.log`)

| Test | main b7082e9 (socat) | with the filter |
|---|---|---|
| T1 B lists the vault keys | 3 keys | 3 keys |
| T2/T3 B real `ssh` login, ed25519 / RSA | LOGIN-OK | LOGIN-OK |
| T4 B login to `target` with the destination-constrained key | LOGIN-OK | LOGIN-OK |
| T5 same key, login to `other` | refused | refused |
| T6 `scp` 100 kB and compare hashes | same hash | same hash |
| T7 8 parallel logins | 8/8 | 8/8 |
| T8 A adds its own key | `Identity added`, B sees A's key | `agent refused operation`, B sees 3 keys |
| T9 A: `ssh-add -s /usr/lib64/pkcs11/libsofthsm2.so` (module in the vault) | `Card added`, B sees the token key, `ssh-pkcs11-helper` runs in the vault | `agent refused operation`, no helper |
| T10 A: `ssh-add -D`, then B logs in | `All identities removed.`, B: Permission denied | `Failed to remove all identities.`, B: LOGIN-OK |
| T11 A: `ssh-add -x`, then B logs in | `Agent locked.`, B: Permission denied | `Failed to lock agent`, B: LOGIN-OK |
| T12 vault-side `split-ssh reload/add/list` | work | work |

With the filter, the vault journal shows one line per refused request (`split-SSH: refused request type 17/19/20/22/9`) and no tracebacks.

`logs/live-ab-stock-vs-filter.log` (same qubes, only the vault's `/etc/qubes-rpc/qubes.SshAgent` swapped):

- AB1: a filter without the `session-bind` extension (patch 1 alone) refuses the destination-constrained key everywhere, even for `target`. Patch 2 is what keeps such keys usable, and T5 shows the constraint is still enforced through the filter.
- AB2: 20 simultaneous logins from one client, alternating, 3 rounds each. Stock: 20, 19, 13 of 20. Filter: 13, 10, 13 of 20. Failed logins end with `Connection closed by 127.0.0.1 port 2222` (the `qvm-connect-tcp` side). 10 sequential logins took 3.4-5.9 s with stock and 4.3-5.6 s with the filter. Each login makes at least two qrexec calls from the same client; a likely cause is the per-qube qrexec concurrency limit (qubes-issues#11059), hit a bit more often because the Python filter keeps each agent call open slightly longer. Not investigated further.

`logs/harness-patch3-errors.log` (harness, not live): with patch 3 a missing agent socket gives one `split-SSH:` line instead of a 7-line traceback.

## Test setup note: `.ssh-add-option` files

In the Fedora 44 template (SELinux enforcing) the `split-ssh-agent@` service can't read `.ssh-add-option` files (AVC denial for `start-agent`), so keys are loaded without their options. The test scripts therefore run `split-ssh reload work` as the vault user after each agent start; that applies `-h` and `-t` correctly. This affects stock and filter equally. It is a separate bug, recorded in `../side-findings/selinux-ssh-add-option.log`, and not part of this proof.

## Not tested

- Debian templates and minimal templates (the filter needs `python3`; the RPM and deb now require it).
- The repo's dom0 integration tests (`tests/splitssh`), which need the test package installed in dom0.
- `git` over ssh (no `git` in the template); `scp` and plain `ssh` were run instead.

## Earlier runs

`logs/earlier-runs/` keeps superseded runs for completeness: v1 used `.pub` files as `IdentityFile` and did not yet work around the SELinux issue above (its T5 result is therefore meaningless) and had no token key in softhsm; v2 and v3 differ only in the parallel-login step; one filter run aborted because another test restarted qubesd. The tables above come only from `live-main.log`, `live-filter.log` and `live-ab-stock-vs-filter.log`.

## Files

- `patch/0001..0003`: the commits on b7082e9 (author faycalbaklouti, no Co-authored-by trailers; code identical to the tested RPM).
- `scripts/`: `build.sh`, `tplinstall.sh`, `ssh.sh` (dom0 test script), `ab.sh`, `patch3-harness.sh`.
- `comment.md`: the comment for qubes-issues#1962 (`<PROOF_URL>` points here).
