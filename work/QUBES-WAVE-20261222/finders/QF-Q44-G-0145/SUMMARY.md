# Audit Summary: Q44-G-0145

- **Chunk:** `Q44-G-0145` (`r44`, class `G`, 11 files, 485 lines, 16 functions; all 11 files byte-identical to `r43`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Verdict Counts
- **Total functions:** `16`
- **clean:** `12`
- **lead:** `4` (`qubes-iptables:start`, `qubes-ipv4.nft:<nft-ruleset>`, `qubes-ipv6.nft:<nft-ruleset>`, `qubes-setup-dnat-to-ns:install_firewall_rules`)
- **unreachable:** `0`
- **not-built:** `0`

## Leads Grouped by Confidence

### High Confidence (`4` leads; `1` new, `3` known duplicates still unfixed in `r44`/`r43`)
1. **LEAD Q44-G-0145-01 (NEW)** — `qubes-core-agent-linux/network/qubes-ipv4.nft:26` & `qubes-ipv6.nft:32` (with `qubesagent/firewall.py:661`): Unconditional `ct state related,established accept` ahead of `oifgroup 2 counter drop` allows forged ICMP/ICMPv6 error packets (whose outer `saddr`/`daddr` are unchecked by Linux `nf_conntrack`) to bypass inter-qube isolation (`AppVM A -> AppVM B` even under `policy drop`), bypass outbound `qubes-firewall` rules (`AppVM -> arbitrary blocked external IP` when any non-DNS destination is allowed), and let a compromised upstream `sys-net` reach firewalled downstream qubes via `sys-firewall`'s local un-NAT'd flows. Present identically in `r43` and `r44`.
2. **LEAD Q44-G-0145-02 (Known: `QubesOS/qubes-issues#11375`, PR `#710`)** — `qubes-core-agent-linux/network/qubes-iptables:38` (`start`): Stale `[ "$ipt" = "ip6tables" ]` comparison (caller passes `ipv6`) prevents `qubes-ipv6-disabled.nft` from ever loading; default IPv6-disabled qubes load `qubes-ipv6.nft` (`forward policy accept` and open ICMPv6/RA + DHCPv6 input on `eth0`). Present identically in `r43` and `r44`.
3. **LEAD Q44-G-0145-03 (Known: `QubesOS/qubes-issues#11320`, PR `#705`)** — `qubes-core-agent-linux/network/qubes-ipv4.nft:23` & `qubes-ipv6.nft:29`: Open `chain forward` (`policy accept`, only `oifgroup 2` dropped) lets a compromised upstream NetVM forward unsolicited IPv4/IPv6 traffic (and DNS via `dnat-dns` lacking `iifgroup 2`) into non-`vif` interfaces such as VPN tunnels, secondary NICs, or container bridges. Present identically in `r43` and `r44`.
4. **LEAD Q44-G-0145-04 (Known: `QubesOS/qubes-issues#11376`, PR `#711`)** — `qubes-core-agent-linux/network/qubes-setup-dnat-to-ns:112-151` (`install_firewall_rules`): Replacing `chain dnat-dns` without flushing port-53 `conntrack` entries allows downstream AppVMs reusing a UDP/53 socket or TCP/53 stream to keep reaching the previous upstream DNS server or bypass `drop` mode after a DNS change; also omits `iifgroup 2` on `dnat-dns`. Present identically in `r43` and `r44`.

### Medium Confidence (`0` leads)
- None.

### Low Confidence (`0` leads)
- None.

## Ledger Verification
- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0145 LEDGER.tsv` -> `OK Q44-G-0145 rows=16` (exit code `0`).
