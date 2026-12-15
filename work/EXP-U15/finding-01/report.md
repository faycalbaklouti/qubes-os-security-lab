# EXP-U15-01: Non-atomic `firewall_lockdown()` in `enable-firewall` leaks clearnet packets and leaves stale `table ip6 nat`

When `whonix-firewall` fails to load or reload, `enable-firewall` tries to fail closed by replacing the nftables ruleset with drop-all chains, but it deletes `table inet filter` several separate `nft` invocations before recreating those chains. While `table inet filter` is absent, outbound packets from the gateway (and forwarded packets when IP forwarding is enabled) leave unfiltered over clearnet, and `table ip6 nat` is never removed.

## Affected versions and configuration

- Upstream: `Whonix/whonix-firewall` `main` at `919cbd6973baddadbe5de26a5b292d3c031c22db` (`usr/libexec/whonix-firewall/enable-firewall`, lines 53-69).
- Shipped Qubes OS 4.3.2 (`whonix-gateway-18` `sys-whonix`, Debian 13.5, verified read-only in `live-sys-whonix-readonly.txt`): `whonix-firewall 3:18.9-1` ships the same non-atomic `firewall_lockdown()` function.
- Configuration: default Qubes-Whonix `sys-whonix` and `anon-whonix` (triggered whenever `enable-firewall` runs `on_failure()` on a running VM, such as `systemctl restart whonix-firewall` failing due to an invalid drop-in in `/etc/whonix_firewall.d/` or `whonix-firewall-restarter` restarting after `sdwdate`).

## Root cause and live Qubes interaction

Normal reloads in `whonix-gateway-firewall`, `whonix-workstation-firewall`, and `whonix-host-firewall` generate `/var/lib/whonix-firewall/firewall.nft` and load it in a single atomic `nft --file` transaction (`usr/libexec/whonix-firewall/firewall-common`, lines 218-239).

`usr/libexec/whonix-firewall/enable-firewall` does not do that. Its `firewall_lockdown()` runs nine separate `nft` processes:

```bash
${nftables_cmd} add table inet nat
${nftables_cmd} add table inet filter
${nftables_cmd} delete table inet nat 2>/dev/null || true
${nftables_cmd} delete table inet filter 2>/dev/null || true
${nftables_cmd} add table inet nat
${nftables_cmd} add table inet filter
${nftables_cmd} "add chain inet filter input { type filter hook input priority 0; policy drop; }"
${nftables_cmd} "add chain inet filter forward { type filter hook forward priority 0; policy drop; }"
${nftables_cmd} "add chain inet filter output { type filter hook output priority 0; policy drop; }"
```

Between `delete table inet filter` and `add chain inet filter output` (five separate process forks later), no `inet filter` hook exists in the kernel, so netfilter defaults to accept.

On live Qubes OS 4.3.2 `sys-whonix` (read-only inspection in `live-sys-whonix-readonly.txt`):
- `qubes-iptables.service` is disabled by `40_qubes-whonix.conf` (`ConditionPathExists=!/usr/lib/qubes-whonix`).
- `table ip qubes` and `table ip6 qubes` contain only `prerouting` antispoof chains.
- `table ip qubes-firewall` and `table ip6 qubes-firewall` contain only `forward`, `prerouting`, and `postrouting` chains (no `output` hook).
- `net.ipv4.ip_forward = 0` (`qubes-whonix-network.service` aliases `qubes-network.service`), so workstation forwarding is off by default on Qubes `sys-whonix`.
- `table inet filter` is the sole `output` chain blocking non-Tor clearnet egress from `sys-whonix` itself, and `table ip6 nat` exists on live `sys-whonix` (created by `whonix-gateway-firewall`) yet is never cleared by `firewall_lockdown()`.

Any process inside `sys-whonix` (or inside a workstation during lockdown, or across `forward` on any gateway with `ip_forward=1`) can therefore transmit clearnet UDP/TCP/DNS packets directly out `eth0` during the lockdown gap.

## Defensive reproduction and fix verification

Evidence tier: isolated Linux kernel `ip netns` harness (`finding-01/poc/repro_lockdown.py`) against upstream `enable-firewall` at `919cbd69`, paired with read-only live Qubes OS 4.3.2 `sys-whonix` inspection (`live-sys-whonix-readonly.txt`). Not executed destructively on live `sys-whonix`.

| Metric (25 `firewall_lockdown()` cycles) | Pre-fix (`919cbd69`) | Post-fix (`0001-...patch`) |
|---|---|---|
| Phase 1 `OUTPUT` leak (`ip_forward=0`, matches Qubes `sys-whonix`) | `1301` / `3500` leaked (`sendto_ok=1301`) | `0` / `3546` leaked (`sendto_ok=0`) |
| Phase 2 `FORWARD` leak (`ip_forward=1`) | `1044` / `3497` leaked | `0` / `3510` leaked |
| Stale `table ip6 nat` after lockdown | Present (`True`) | Removed (`False`) |
| Clean-slate lockdown (no pre-existing tables or `ip6 nat`) | `rc=0`, `drop_ok=True` | `rc=0`, `drop_ok=True` |
| Duration for 25 lockdowns | `1.384s` / `1.357s` | `0.462s` / `0.485s` |

The patch (`finding-01/patch/0001-enable-firewall-load-firewall_lockdown-atomically.patch`) replaces the nine separate `nft` calls with one atomic `${nftables_cmd} -f -` batch and conditionally adds `delete table ip6 nat` when `table ip6 nat` exists (preserving compatibility on kernels with `ipv6.disable=1`). `git apply --check`, `bash -n`, `shellcheck -x`, and upstream `tests/test_reloadfirewall_errexit.sh` all pass cleanly.

### Verbatim pre-fix output (`finding-01/poc/before.txt`)

```text
=== [PRE-FIX] Script: /srv/qubes-lab/runs/completion-20261212/EXP-U15/src/whonix-firewall/usr/libexec/whonix-firewall/enable-firewall ===
  Phase 1 (OUTPUT, ip_forward=0, 25 lockdowns in 1.384s): attempts=3500 sendto_ok=1301 leaked_to_ext=1301 stale_ip6_nat=True drop_ok=True
  Phase 2 (FORWARD, ip_forward=1, 25 lockdowns in 1.357s): attempts=3497 sendto_ok=3497 leaked_to_ext=1044 stale_ip6_nat=True drop_ok=True
  Tables remaining after lockdown: ['table ip6 nat', 'table inet nat', 'table inet filter']
  Phase 3 (clean-slate lockdown regression, no pre-existing ip6 nat): rc=0 drop_ok=True
RESULT: FAIL (output_leaked=1301, forward_leaked=1044, stale_ip6_nat=True)
```

### Verbatim post-fix output (`finding-01/poc/after.txt`)

```text
=== [POST-FIX] Script: /srv/qubes-lab/runs/completion-20261212/EXP-U15/work/patched/whonix-firewall/usr/libexec/whonix-firewall/enable-firewall ===
  Phase 1 (OUTPUT, ip_forward=0, 25 lockdowns in 0.462s): attempts=3546 sendto_ok=0 leaked_to_ext=0 stale_ip6_nat=False drop_ok=True
  Phase 2 (FORWARD, ip_forward=1, 25 lockdowns in 0.485s): attempts=3510 sendto_ok=3510 leaked_to_ext=0 stale_ip6_nat=False drop_ok=True
  Tables remaining after lockdown: ['table inet nat', 'table inet filter']
  Phase 3 (clean-slate lockdown regression, no pre-existing ip6 nat): rc=0 drop_ok=True
RESULT: PASS (0 packets leaked on OUTPUT and FORWARD, stale ip6 nat removed, clean-slate policy drop intact)
```
