Title: sshd: listen on localhost only

(Only if the judge overrides DO_NOT_SEND.)

Enabling `services.qubes.sshd` makes sshd reachable from the qube's netvm. The option only needs sshd for `qubes.Sshd`, which connects to `localhost:22`. But `services.openssh.enable = true` with NixOS defaults also opens port 22 in the firewall and listens on all addresses.

This makes sshd listen on 127.0.0.1 and ::1 and keeps the firewall closed. Both settings are `mkDefault`, so a config that wants network sshd can still turn it back on.

No login was possible with the defaults I checked: sshd refuses the empty `user` password, and there are no keys. So this only removes the exposed login prompt.

Checked with `nix eval` of `nixosConfigurations.nixos` with `services.qubes.sshd.enable = true`:

| | before | after |
|---|---|---|
| `networking.firewall.allowedTCPPorts` | `[22]` | `[]` |
| `services.openssh.listenAddresses` | `[]` (all) | `127.0.0.1:22`, `[::1]:22` |

I didn't boot the template or test `qubes.Sshd` end to end.

Written with AI assistance.
