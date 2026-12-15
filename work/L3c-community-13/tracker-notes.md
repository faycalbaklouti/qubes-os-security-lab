# Proposed "not sent upstream, and why" notes (lane L3c, 2026-12-12)

- Qubes-Community/Contents: not sent; repository read-only since Aug 2023 (README), content moved to the Qubes forum.
- 3hhh/qcrypt: not sent; dom0-local key-backup file mode and a spaces-in-mountpoint corner case, no user or security impact.
- Rudd-O/qubes-network-server: not sent; tidying with no observable effect (the shutdown typo path returns early anyway).
- raffaeleflorio/qubes-url-redirector: not sent; one-hop whitelist skip on Google redirect URLs, later requests still filtered, no impact demonstrated.
- hkbakke/qubes-wireguard: not sent; rule hygiene only, 0 leaked packets before the change.
- kushaldas/qubes_ansible: not sent; superseded by QubesOS/qubes-ansible, where the same put_file issue is handled (advisory 42).
- TommyTran732/QubesOS-Scripts: not sent; curl --fail robustness only, all 39 download URLs return 200 (2026-12-12).
- freedomofpress/securedrop-client: not sent; hardening bundle without demonstrated impact.
- QubesOS-contrib/securedrop-workstation-keyring: not sent; developer-only CI/Makefile issues in a fork; FPF tracks the branch-name bug (#52) and is moving CI (#54).
- maqp/tfc: not sent; Networked-Computer-side DoS, which TFC's threat model lists as out of scope.
- Rudd-O/git-remote-qubes: not sent; assert-based allow-list only weakens under python -O, which no shipped configuration uses.
