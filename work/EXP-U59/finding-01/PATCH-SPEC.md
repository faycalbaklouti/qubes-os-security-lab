# PATCH-SPEC for EXP-U59-01 (Internal Spec — For Claude Fable 5.2 Writer Only)

Note: This lane ran on Gemini 4 Neon, which never writes submitted patches or user-facing prose. This internal specification records the technical design and caveats for a future Claude Fable 5.2 writer lane if this non-security fail-closed improvement is ever prioritized.

## Target Repository

- `Whonix/qubes-whonix` (checked at `a5f1775`, shipped `1:25.0-1`)

## Problem

On Qubes-Whonix (`sys-whonix` and `whonix-workstation`), `qubes-iptables.service` is disabled by `usr/lib/systemd/system/qubes-iptables.service.d/40_qubes-whonix.conf` (`ConditionPathExists=!/usr/lib/qubes-whonix`). When `whonix-firewall.service` fails at boot without `firewall_lockdown()` succeeding (e.g., `nft` failure), `qubes-whonix-network.service` stays inactive (because it sets `Requires=whonix-firewall.service`), yet `qubes-network-uplink@.service` (invoked by `/etc/udev/rules.d/99-qubes-network.rules` and `qubes-network-uplink.service`) still runs `/usr/lib/qubes/setup-ip add eth0` and brings up `eth0` with its IP and default route.

## Minimal Fix Options to Evaluate in Submission Council

1. **Systemd drop-in on `qubes-network-uplink@.service`** (`usr/lib/systemd/system/qubes-network-uplink@.service.d/40_qubes-whonix.conf`):
   - Add `ConditionPathExists=!/run/anon-firewall/failed.status` (and `After=whonix-firewall.service`) OR `Requires=whonix-firewall.service` + `After=whonix-firewall.service` (guarded for non-TemplateVM, since `whonix-firewall.service` is a no-op / skipped or runs workstation rules in templates).
   - **Important caveat from Whonix forum topic `18563`:** Upstream disabled `Requires=whonix-firewall.service` on `networking.service` because package upgrades restarting `whonix-firewall.service` can tear down/block networking if `Requires=` propagates stop/restart unexpectedly.
   - Using `After=whonix-firewall.service` + `ConditionPathExists=!/run/anon-firewall/failed.status` (or an `ExecCondition=` checking `systemctl is-active --quiet whonix-firewall.service` on non-TemplateVMs when `whonix-firewall.service` is enabled, analogous to `EXP-U27-ver`'s reworked `qubes-network` check in `ad4c56c4`) avoids tearing down `eth0` during a package upgrade while still keeping `eth0` down if `whonix-firewall.service` failed at boot!
2. **Must-keep-working list (for any future three-arm live proof):**
   - Normal `sys-whonix` boot: `whonix-firewall` active -> `eth0` and `eth1` up, Tor bootstraps 100%, `anon-whonix` reaches `check.torproject.org/api/ip` (`IsTor: true`).
   - Normal `whonix-workstation-18` AppVM boot: `eth0` comes up and connects to `sys-whonix`.
   - `whonix-gateway-18` and `whonix-workstation-18` TemplateVM boot (`sysmaint` mode): template boots and updates proxy works (`127.0.0.1:8082`).
   - Package upgrade / `systemctl reload` or `systemctl restart whonix-firewall` (`whonix-firewall-restarter` switching from `timesync-fail-closed` to `full`): `eth0` stays up and Tor stays connected.
   - `W2a` (config error) and `W2b` (`nft` failure preventing `firewall_lockdown()`): `eth0` stays down (no IP, no default route), `0` gateway-local packets and `0` workstation packets reach the uplink.
   - Recovery after fixing config/nft and restarting `whonix-firewall` + `qubes-network-uplink@eth0`: networking comes back cleanly.
