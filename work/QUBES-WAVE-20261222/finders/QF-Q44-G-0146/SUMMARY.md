# Audit Summary: Q44-G-0146

- **Chunk**: `Q44-G-0146` (`r44`, class `G`, 592 lines across 3 files: `qubes-core-agent-linux/network/setup-ip`, `qubes-core-agent-linux/network/update-proxy-configs`, `qubes-core-agent-linux/network/vif-qubes-nat.sh`)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (`PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0146 LEDGER.tsv` -> `OK Q44-G-0146 rows=12` (exit 0)

## Exact Function Verdict Counts (`LEDGER.tsv`)
- **Total functions**: 12
- **clean**: 8
- **lead**: 4 (`setup-ip:<script-main>`, `setup-ip:configure_network`, `setup-ip:configure_network_nm`, `vif-qubes-nat.sh:<script-main>`, corresponding to 3 distinct leads in `FINDINGS.md`)
- **unreachable**: 0
- **not-built**: 0

## Leads Grouped by Confidence (`FINDINGS.md`)

### High (2)
1. **LEAD Q44-G-0146-01** (`qubes-core-agent-linux/network/vif-qubes-nat.sh:78`): Hidden real Qubes IP (`$netvm_ip`) leaked to a `net.fake-ip` AppVM via unrestricted ARP ingress (`arp daddr ip` unchecked) combined with `$netvm_ip` on `$netns_netvm_if` (line 91) and default `arp_ignore=0` inside `$netns`. Status: **new**, also present in `r43`.
2. **LEAD Q44-G-0146-02** (`qubes-core-agent-linux/network/vif-qubes-nat.sh:73`): Unvalidated `$appvm_ip` from QubesDB `/mapped-ip/$ip4/visible-ip` interpolated unquoted into `netns nft "..."` ruleset because `qubes-core-admin/qubes/vm/mix/net.py:686-711` registers dead `feature-pre-set:net.fake-*` handlers, enabling nftables rule injection in `sys-firewall` via `--paranoid-mode` restore or delegated `admin.vm.feature.Set`. Status: **duplicate of tracker `ADV:02-MEDIUM` (`XSW-02`)**, still unpatched upstream in both `r43` and `r44`.

### Medium (1)
3. **LEAD Q44-G-0146-03** (`qubes-core-agent-linux/network/setup-ip:42`): Uplink `eth0` (`iifgroup 1`) leaves IPv6 RA/SLAAC/redirects enabled (`accept_ra=1`, `autoconf=1`, `accept_redirects=1`, omitting `81-qubes.conf.optional`, and writing NM `[ipv6] method=ignore` at `setup-ip:162` when `$ip6` is empty). Combined with `qubes-ipv6.nft:29` allowing ICMPv6 on `iifgroup 1`, a compromised upstream NetVM can inject a global IPv6 address and `::/0` default route via ICMPv6 RA, bypassing `qsvc disable-default-route` and IPv4-only VPN tunnels. Status: **new**, also present in `r43`.

### Low (0)
- None.

## Notable Non-Lead Observations (recorded in `CHECKLIST.md`)
- `update-proxy-configs:122-134,153-168`: creates `/run/qubes/bin` inside `root:qubes 0775` `/run/qubes` (no sticky bit) and prepends it to `PATH` via `/etc/profile.d/qubes-proxy.sh` on Arch/Alpine templates (intra-VM `user -> root` hardening gap, outside the cross-qube threat model).
- `vif-qubes-nat.sh:51,61`: `echo 1 > .../disable_ipv6` runs before `ip link set ... netns "$netns"` (lines 53, 62), which resets `disable_ipv6` to `0` in `$netns` (mitigated on ingress by `table netdev antispoof` `policy drop`).
- `vif-qubes-nat.sh:47`: `run ip addr flush dev "$netns_appvm_if"` lacks an existence check or `|| :` under `set -e`, risking aborted `vif-route-qubes` `offline` cleanup if `$vif` is absent.
- `r43` vs `r44` delta: `setup-ip` and `vif-qubes-nat.sh` are identical; `update-proxy-configs` adds Arch `packagekit.service.d/30_qubes_proxy.conf` and Gnome Software `gnome-software.service.d/30_qubes.conf` user drop-in with no new cross-boundary security defects.
