# L3a: community VPN / hardening / NixOS submission kits (12 Dec 2026)

Nothing was posted. The kits are under `kits/<id>/` (VERDICT.md, texts, patch, tests, logs). The Mirage items and the Qubes Forum guides (folder 03) were skipped as instructed.

| Item | Still present (SHA) | Duplicate? | Who is affected | Tier | Recommendation | Kit |
|---|---|---|---|---|---|---|
| Rudd-O/qubes-vpn: client IPv6 bypasses tunnel | yes, `843fe1f` (no commits since 2017) | no | users of this unmaintained package with IPv6 enabled on the VPN qube (off by default) | harness netns + tcpdump: 6/6 IPv6 leaked in all 3 states pre, 0 post | ISSUE_ONLY (7-line diff inline; PR optional, repo has no license) | `kits/rudd-o-qubes-vpn-ipv6/` |
| tasket/Qubes-vpn-support: boot window on templates without `iptables` | yes, `c1012e0` | symptom of #72; fixed by open PR #71 | master on Qubes 4.2/4.3 with no `iptables` binary; a few seconds per VPN-qube boot, then the VPN doesn't work at all | harness netns + tcpdump: 6/6 v4 + 6/6 v6 leaked on master, 0 with iptables-nft, 0 with PR #71 | COMMENT_ON_EXISTING on #71 (or DO_NOT_SEND); no new PR | `kits/tasket-qubes-vpn-support-boot-window/` |
| tasket/Qubes-VM-hardening: vm-boot-protect symlink/immutable bypass | yes, `b85fac0` (repo archived) | n/a | root in the same qube persisting across reboot (the tool's own model; not a Qubes boundary) | earlier ext4 loopback harness (not re-run) | DO_NOT_SEND: archived, read-only | `kits/tasket-qubes-vm-hardening/` |
| evq/qubes-nixos-template: `services.qubes.sshd` listens on network, opens port 22 | yes, `ae2692c` | no | opt-in sshd users; the netvm can reach sshd's login prompt; no login possible with defaults | real NixOS module eval (pre `[22]`/all addresses, post `[]`/loopback) | DO_NOT_SEND (hardening only; maintainer has 12 unreviewed PRs). PR text ready if overridden | `kits/evq-nixos-sshd-exposed/` |
| CertainLach/nixos-qubes: dom0 `qubes.GetDate` arg handling | yes, `d50ecf2` | no | NixOS-as-dom0 users: Windows qubes get no clock sync, Linux qubes get seconds only | harness: real script run as qrexec calls it, FAIL 2/2 pre, PASS 2/2 post | SUBMIT, PR only (2 lines). Note: AGENTS.md asks for a model-name trailer, which conflicts with our no-model-names rule | `kits/certainlach-nixos-qubes-getdate/` |

## Notes
- Live lab: `dom0-exec-locked.sh` timed out (rc=124 after 100 s) on 12 Dec. No live Qubes test was run, and live package freshness is unverified. All packet results are netns harness runs using the pristine Qubes nft rules from `qubes-core-agent-linux` `origin/main` `573c5c05`.
- Shared topology and probe: `common/topo.sh`, `common/probe.sh` (copied into each leak kit's `tests/`).
- Proposed tracker note (not applied): in advisory 54, add a "submission status" line per item with the recommendations above. Mark Qubes-VM-hardening "not sent: repository archived", and the evq sshd item "hardening; no login possible with defaults (PAM auth has no nullok, PermitEmptyPasswords no)".
- Own clones: `src/` (3.3 MB). Shared `community-repos/` working trees were only fetched.
