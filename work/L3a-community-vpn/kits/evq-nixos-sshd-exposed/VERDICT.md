# evq/qubes-nixos-template: `services.qubes.sshd` exposes sshd on the network

Recommendation: DO_NOT_SEND. This is a hardening change with no demonstrated breach, on an opt-in option, for a maintainer with 12 unreviewed PRs since June 2026. If the judge wants it anyway: a single PR (text in `pr.md`), no separate issue, low priority. Title tag: no (the project uses no tags).

## Facts
- Upstream: https://github.com/evq/qubes-nixos-template, `main` HEAD `ae2692c333e43a6aa678ea682c53f234c1c23601` (6 May 2026), same as the 9 Dec audit. `modules/qubes/sshd.nix` hasn't changed since.
- Maintenance: evq's last commit was 6 May 2026. Since June 2026, 12 PRs by others (besendorf, conorsch, eaon, starius, GilbertGoonz) are open, all without a maintainer reply. The last maintainer issue activity was in May 2026.
- Duplicates: none. Searched all 27 issues/PRs: nothing about sshd, port 22 or the firewall.
- Contribution rules: no CONTRIBUTING, DCO or AI policy in the repo.

## Bug
`services.qubes.sshd.enable` exists so `qubes.Sshd` can reach sshd (`pkgs/qubes-sshd`: `socat STDIO TCP:localhost:22`). It only sets `services.openssh.enable = true`. With NixOS defaults, that opens TCP 22 in the NixOS firewall and makes sshd listen on all addresses.

## Who is affected, threat model
Users of this template who set `services.qubes.sshd.enable = true`. The qube's netvm (normally sys-firewall) can reach the sshd login prompt. Other qubes can't, because Qubes' forward rules drop qube-to-qube and inbound traffic by default. No login is possible with the template defaults. The `user` account has an empty password, but sshd refuses it (`PermitEmptyPasswords` defaults to no, and the PAM `auth` line for sshd has no `nullok`). There are no keys by default.

So the only effect is pre-auth sshd attack surface exposed to the netvm, which makes this hardening, not a vulnerability. If a user adds an authorized key or a password, the netvm could log in with it. That's still the user's own credential.

## Evidence (tier: real NixOS module evaluation; nothing booted)
`nix eval` of the repo's own `nixosConfigurations.nixos` with `services.qubes.sshd.enable = true` (container `docker.io/nixos/nix`, Nix 2.36.0; flake.lock nixpkgs `26.05.20260204.bf922a5`, OpenSSH 10.2p1, linux-pam 1.7.1):

| Option | Pre-fix | Post-fix |
|---|---|---|
| `networking.firewall.allowedTCPPorts` | `[22]` | `[]` |
| `services.openssh.listenAddresses` | `[]` (all addresses) | `127.0.0.1:22`, `[::1]:22` |
| `PasswordAuthentication` / `KbdInteractiveAuthentication` | true / true | unchanged |
| `users.users.user.password` | `""` | unchanged |
| PAM sshd `auth` line | `pam_unix.so likeauth try_first_pass` (no `nullok`) | unchanged |

Logs: `logs/eval-pre-post.log`, `logs/pam-sshd-and-settings.txt`. Scripts: `tests/eval_sshd.sh`, `tests/pam_text.sh`. The `pam_sshd_has_nullok: true` in the eval log comes from the `password` (change-password) line, not `auth`, as the full PAM text shows.

Not tested: booting the template, connecting from a netvm, or `qubes.Sshd` working after the change. The socat target is `localhost`, and both 127.0.0.1 and ::1 listen, but that wasn't run.

## Patch
`patch/0001-sshd-listen-on-localhost-only.patch`: `openFirewall = mkDefault false` plus `listenAddresses = mkDefault [127.0.0.1:22 [::1]:22]` in `modules/qubes/sshd.nix`. Both are `mkDefault`, so user configs can override them.

The audit's 5-part patch also had `escapeShellArgs` for update flags (admin-controlled input), `nosuid,nodev` on `/usr/local` (intra-qube hardening), `DEVICE_MAIN=""` in `tools/iso.nix` (installer error path; the ISO installer is also touched by open PR #18) and `update.sh` quoting (maintainer script). Those are left out as low value and one-problem-per-PR.
