# Bug-Class Sweep Checklist: Q44-G-0147

Target chunk: `qubes-core-agent-linux/network/vif-route-qubes:1-267` (`r44`, identical to `r43`; 4 functions/blocks: `<script-main>`, `network_hooks`, `conntrack_purge`, `qubesdb_read_bool`).

## a. C memory & integer safety
- **Checked**: Entire chunk (`vif-route-qubes:1-267`) is a Bash script (`#!/bin/bash --`); no C code or native pointer/buffer math is present.
- **Bash integer arithmetic checked**: `vif-route-qubes:84,100-109` parses `domid=${BASH_REMATCH[1]}` from regex `^vif(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$` (preventing octal leading-zero parsing) and checks `"${#domid}" > "${#max_domid}" || domid > max_domid` (`max_domid=32752`) before `metric=$(( max_domid - domid ))`, preventing 64-bit arithmetic overflow. Note: `domid == 32752` yields `metric=0` (contrary to the comment `# metric must be positive`), though Xen reserves `DOMID_FIRST_RESERVED = 32752` so real guest domids are `<= 32751` (`metric >= 1`).
- **Result**: Clean.

## b. Shared memory & double-fetch (TOCTOU)
- **Checked**:
  - XenStore reads: `vif-common.sh:115` (`$XENBUS_PATH/ip`), `vif-route-qubes:38` (`${XENBUS_PATH}/type`), `vif-route-qubes:200` (`$XENBUS_PATH/mac`). All reside under the dom0/backend-owned XenStore backend path (frontend guest has read-only permissions).
  - QubesDB reads: `vif-route-qubes:71-74,80-81,174,184`. All reside in the NetVM/ProxyVM's own QubesDB written by dom0 (`qubesd`), except `/mapped-ip/$ip4/visible-{ip,gateway}` which reflect unvalidated `net.fake-ip`/`net.fake-gateway` features (see e/f/g and `FINDINGS.md` LEAD 01).
  - **TOCTOU window on `online` (`vif-route-qubes:215-225`)**: `conntrack_purge -s "$addr"` and `-d "$addr"` run at line 215 *before* `nft add element $ipt qubes downstream { $addr }` at line 225 and *before* `ip route add` at line 246. Between lines 215 and 225, upstream anti-spoofing in `qubes-antispoof` does not yet block `saddr == $addr` on `eth0`. Logged as **LEAD Q44-G-0147-02**.
  - **Concurrency race on `qubes-nat-accel` (`vif-route-qubes:122-144`)**: No locking (`claim_lock`) around interface enumeration (`/proc/sys/net/ipv4/conf/*`) and `nft` flowtable recreation (`add`/`delete`/`table inet qubes-nat-accel`). If a concurrent `offline` destroys another `vif` between lines 122 and 129, `nft` fails (`ENOENT`) and `set -e` aborts the new `vif`'s `online` setup (fails closed: `vif` stays `DOWN`; reliability bug only, not a security bypass).
  - **Concurrency / overlap race on `@downstream` (`vif-route-qubes:224-225`)**: Concurrent or out-of-order `vif<old> offline` after `vif<new> online` for the same IP unconditionally removes `$addr` from the non-refcounted `@downstream` set. Logged as **LEAD Q44-G-0147-03**.
- **Result**: Two leads (`Q44-G-0147-02`, `Q44-G-0147-03`); one fail-closed reliability race.

## c. Path, filename & filesystem safety
- **Checked**:
  - `vif-route-qubes:24,26`: `dir=$(dirname "$0") || exit` and `. "$dir/vif-common.sh"` (script resides in root-owned `/etc/xen/scripts`).
  - `vif-route-qubes:40-47` (`network_hooks`): iterates `/rw/config/network-hooks.d/*` (root-owned NetVM local config); `[ -x "$hook" ]` matches executable subdirectories too (minor hygiene only; `do_without_error` logs failure and continues).
  - `vif-route-qubes:114,118,147,190-195,245,251,255,257`: `$vif` is interpolated into `/proc/sys/net/ipv{4,6}/conf/${vif}/...` and `/sys/class/net/"$vif"` only *after* strict regex validation at line 95 (`^vif(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$`, verified in bash not to accept trailing newlines).
  - `vif-route-qubes:164`: `. "$dir/vif-qubes-nat.sh"` from script directory.
- **Result**: Clean (after line 95 validation).

## d. Protocol framing & escaping
- **Checked**:
  - **`vif-route-qubes:80-81,162-165` -> `vif-qubes-nat.sh:73-86`**: `appvm_ip` and `appvm_gw_ip` read from `/mapped-ip/$ip4/visible-{ip,gateway}` are never validated before sourcing `vif-qubes-nat.sh`, which interpolates `$appvm_ip` unquoted and unescaped directly into an inline `nft` ruleset string executed as root in the NetVM's mount namespace. Logged as **LEAD Q44-G-0147-01**.
  - `vif-route-qubes:124,135`: `$interfaces` interpolated unquoted into `devices = { $interfaces }` inside `nft "..."`. Filtered by `case $i in (all|default|*[!A-Za-z0-9._]*) continue;; esac`; only root inside the NetVM can create netdevs (a NetVM-local interface named as an `nft` keyword or bare integer would cause a fail-closed syntax error, not attacker-triggerable across a trust boundary).
  - `vif-route-qubes:224-225`: `"$vif"` and `$addr` interpolated into `nft`. `$vif` is strictly validated at line 95; `$addr` comes from dom0-owned XenStore `ip` (`IPv4Address`/`IPv6Address` from `net.xml`) and is also parsed/validated by `conntrack -D -s "$addr"` at line 215 (verified locally that `conntrack` rejects invalid IP strings with exit 2, failing `conntrack_purge`'s anchored regex).
  - `vif-route-qubes:53-56` (`conntrack_purge`): anchored ERE `^conntrack v$n\.$n\.$n \(conntrack-tools\): $n flow entries have been deleted\.$` under `LC_ALL=C`; verified against local `conntrack v1.4.8` stderr format for 0/1/N entries and multiline non-matching errors.
- **Result**: One lead (`Q44-G-0147-01`).

## e. Command & option injection (Shell/C/Python)
- **Checked**:
  - `vif-route-qubes:1`: `#!/bin/bash --`.
  - `vif-route-qubes:38`: `xenstore-read "${XENBUS_PATH}/type"` lacks `--`, but `XENBUS_PATH` is kernel/udev-provided (`backend/vif/<domid>/<devid>`).
  - `vif-route-qubes:45`: `do_without_error "${hook}" "${command}" "${vif}" "${vif_type}" "${addr}"` — all arguments double-quoted; trusted NetVM/dom0 sources.
  - `vif-route-qubes:55`: `LC_ALL=C exec conntrack -D "$@"` — arguments quoted.
  - `vif-route-qubes:62,208,239`: `for addr in ${ip};` — intentionally word-split on space-separated dom0 XenStore IP list (`IPv4Address`/`IPv6Address`, no glob chars possible from `net.xml`).
  - `vif-route-qubes:80-81,162-165`: unvalidated `appvm_ip` and `appvm_gw_ip` flow into `vif-qubes-nat.sh:73-91` (`netns nft "..."` injection and `netns ip neighbour/addr add` without `--`). Covered under **LEAD Q44-G-0147-01**.
  - `vif-route-qubes:174`: `qubesdb-read -- "$1"` uses `--` and double quotes.
  - `vif-route-qubes:185-195`: `systemd-sysctl` uses `--prefix=...` and `--` before `/etc/sysctl.d/81-qubes.conf.optional`.
  - `vif-route-qubes:200,203`: `xenstore-read -- "$XENBUS_PATH/mac"` uses `--`; `peer_mac` validated by `^[0-9a-f]{2}(:[0-9a-f]{2}){5}$`.
  - `vif-route-qubes:221`: `ip -- neighbour add ...` uses `--`.
  - `vif-route-qubes:246,252,256`: `${cmdprefix} ip route/addr "${ipcmd}" ...` — `cmdprefix` is either `''` or `'do_without_error'`; `addr`/`back_ip`/`back_ip6` come from dom0 XenStore/QubesDB (note: if dom0/admin set a malformed `net.fake-ip` on the NetVM itself, `back_ip` would be malformed in that NetVM's own `ip addr add` — same-domain admin action, not cross-boundary).
- **Result**: Covered by `Q44-G-0147-01`; all other command invocations safe.

## f. Policy, authorization & state machine
- **Checked**:
  - `vif-route-qubes:167-170`: verifies `set -e` (`$-` contains `e`) remained enabled after `vif-common.sh` and `vif-qubes-nat.sh`.
  - `vif-route-qubes:172-180,183-196` (`qubesdb_read_bool` + `harden-network-interfaces`):
    - **Functional bug (not a cross-boundary security bypass)**: `qubes-core-admin/qubes/ext/services.py:106-108,172-174` writes `"0"` to `/qubes-service/harden-network-interfaces` when explicitly disabled (`qvm-service <netvm> harden-network-interfaces off`), whereas `qubesdb_read_bool:176` checks `test -n "$value"`, treating `"0"` as truthy (`return 0`) and applying `81-qubes.conf.optional` anyway (fails more hardened, not open).
    - **Known hardening omission (`bug:low`, already in tracker `proofs/QubesOS__qubes-core-agent-linux__harden-network-interfaces-ipv6-limits`)**: `vif-route-qubes:185-195` passes `--prefix=/net/ipv{4,6}/{conf,neigh}/{all,$vif}`, so `systemd-sysctl` silently skips the top-level keys `net.ipv6.max_hbh_opts_length` (also misspelled; kernel key is `net.ipv6.max_hbh_length`) and `net.ipv6.max_dst_opts_length` in `network/81-qubes.conf.optional:2-3`. Service is opt-in (off by default) and IPv6 is off by default; also when `vif-qubes-nat.sh` is active, `systemd-sysctl` hardens the root-netns veth `$vif` rather than the guest-facing `$vif` inside `$netns` (though `$netns` already enforces strict `netdev` ingress drop and `disable_ipv6=1`).
  - `vif-route-qubes:112-156`: `vif-common.sh` permits `add`/`remove` for `type_if=tap`, which leaves `vif` unset and fails closed at line 95 (`Bad interface name ''`); Qubes NetVMs only use PV `vif` (`online`/`offline`).
  - `vif-route-qubes:232-234`: `ip link set dev "${vif}" group 2 up` occurs *after* `allowed`/`downstream` nftables elements are added (line 224-225), so a newly attached `vif` never passes packets before anti-spoofing rules exist; if `${ip}` is empty, `allowed` has no entry so `qubes-antispoof` drops all IPv4/IPv6 traffic (fails closed).
- **Result**: State-machine defects on `online`/`offline` ordering and unrefcounted `@downstream` captured in `Q44-G-0147-02` and `Q44-G-0147-03`; functional/opt-in hardening bugs noted above.

## g. Network & firewall (both directions, IPv4/IPv6 symmetry, conntrack, offload)
- **Checked**:
  - **Downstream -> NetVM/ProxyVM (`vif*`, `iifgroup 2`)**:
    - `vif-route-qubes:224-225` populates `table ip/ip6 qubes` set `allowed` with `("$vif" . $addr)` before line 233 brings `$vif` up in `group 2`. `qubes-antispoof.nft` enforces strict `(iifname, saddr)` matching at `prerouting raw` for both IPv4 and IPv6 (when no IPv6 is assigned, `ip6 qubes allowed` has no entry for `$vif`, dropping all guest IPv6 including `fe80::` link-local).
    - `vif-route-qubes:221` installs `nud permanent` neighbour entries for `$addr` -> `$peer_mac` on `$vif`, preventing guest ARP/NDP spoofing of its own neighbour entry.
    - `vif-route-qubes:114` (`proxy_arp=1`) and `257` (`proxy_ndp=1`): with a default route on `sys-firewall`, `proxy_arp` replies uniformly for all non-self IPs (no sibling enumeration); on a disconnected NetVM with no default route, Linux routing already distinguishes sibling host routes from unrouted IPs via ICMP `ENETUNREACH` vs silent `oifgroup 2 drop`. Functional bug at line 257: `echo 1 > /proc/sys/net/ipv6/conf/${vif}/proxy_ndp` runs on `offline` too when `$vif` still exists and `back_ip6` is set.
  - **Upstream NetVM -> downstream AppVM (`eth0` / `! -i vif+`, `oifgroup 2`)**:
    - **LEAD Q44-G-0147-02 (`vif-route-qubes:215-225`)**: On `online`, `conntrack_purge` runs *before* `nft add element $ipt qubes downstream { $addr }` (and before `ip route add` at line 246). When `qubes-firewall`'s `/connected-ips` does not cover `$addr` (deterministically for any `net.fake-ip` VM because `net.py:548` publishes `vm.visible_ip` instead of `vm.ip`, deterministically when `qubes-firewall` is disabled/stopped, or racily during async `/connected-ips` updates for newly spawned DispVMs), an upstream NetVM on `eth0` can hairpin-seed an `ESTABLISHED` masqueraded conntrack entry for `$addr` between lines 215 and 225, then inject unsolicited packets past `oifgroup 2 drop` and `qubes-firewall` via `ct state related,established accept`. Affects both IPv4 and IPv6 symmetrically.
    - **LEAD Q44-G-0147-03 (`vif-route-qubes:224-225`)**: On overlapping `vif<old> offline` after `vif<new> online` for the same IP (anticipated by `metric=$(( max_domid - domid ))` at lines 102-109), `vif<old> offline` unconditionally executes `nft delete element $ipt qubes downstream { $addr }`, permanently removing the live VM's IP from `qubes-antispoof` `@downstream` (re-introducing QSB-056 upstream source spoofing where `qubes-firewall` `/connected-ips` does not cover `$addr`) and causing `vif<new>`'s later `offline` `nft` transaction to fail with `ENOENT` and roll back `allowed` deletion. Affects both IPv4 and IPv6 symmetrically.
  - **Flowtable offload (`vif-route-qubes:119-144`, `table inet qubes-nat-accel`)**:
    - Hook `forward priority filter + 5` runs after `qubes` and `qubes-firewall` (`priority 0`), only offloading already-established `iifgroup 2 oifgroup 1` TCP/UDP flows; Linux `nf_flow_offload_ip_hook` keys tuples by `iifidx` so neither peer `vif` nor upstream `eth0` can spoof into another interface's tuple; `conntrack -D` tears down offloaded flows on Linux 6.x (confirmed in tracker `ADV:07`/`PR-704` proofs). Known tracker item `VPN-F7` (downgraded to `LOW` in `k6-gemini.md`) notes that user-inserted late `custom-forward` VPN killswitch drops without `conntrack -F` do not catch already-offloaded flows.
  - **`conntrack_purge` directionality (`vif-route-qubes:215`)**: Purges `-s "$addr"` (`orig-src`) and `-d "$addr"` (`orig-dst`) for both IPv4 and IPv6 (auto-detected by `conntrack`). Does not purge `-r "$addr"` (`reply-src`), which only matters for non-default user-configured inbound DNAT/port-forwarding to a downstream qube.
- **Result**: Two new leads (`Q44-G-0147-02`, `Q44-G-0147-03`); flowtable `VPN-F7` already tracked and bounded.

## h. Error paths & resource exhaustion
- **Checked**:
  - `vif-route-qubes:146-149`: On `offline`, `do_without_error ifdown "${vif}"` is a no-op on Fedora (no `ifdown`) and fails on Debian (no `/etc/network/interfaces` entry), leaving `$vif` up until Xen netback tears down the netdev.
  - `vif-route-qubes:162-165` -> `vif-qubes-nat.sh:48`: On `offline` for a `net.fake-ip` VM, `run ip addr flush dev "$netns_appvm_if"` lacks `[ -e /sys/class/net/"$vif" ]` or `do_without_error`; if the root-netns veth was already deleted, `set -e` aborts before `conntrack_purge` and `nft delete element`.
  - `vif-route-qubes:224-225`: Single atomic `nft` transaction combines `delete element ... allowed` and `delete element ... downstream`; if `downstream` already lacks `$addr` (see `Q44-G-0147-03`), the whole transaction fails with `ENOENT`, leaving `$vif . $addr` in `allowed` and aborting `offline` before `ip route del`, `ip addr del`, and `network_hooks offline`.
  - `vif-route-qubes:80-81,162-165`: Unvalidated `appvm_ip` allows `nft` `include "/dev/zero";` in `sys-firewall`'s root mount namespace, exhausting CPU/RAM or hanging the udev hotplug worker indefinitely (captured in `Q44-G-0147-01`).
  - `vif-route-qubes:257`: On `offline` with IPv6 QubesDB gateway set, if kernel has IPv6 disabled (`ipv6.disable=1`), `echo 1 > /proc/sys/net/ipv6/conf/${vif}/proxy_ndp` fails under `set -e` (minor functional bug).
- **Result**: Error-path amplification included in `Q44-G-0147-01` and `Q44-G-0147-03`.

## i. Historical QSB & duplicate check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`**:
  - **QSB-056 (2019)**: Insufficient upstream anti-spoofing firewall rules (`CVE-2019-14899`). Led to `qubes-antispoof.nft`'s `@downstream` set populated by `vif-route-qubes:225` and `qubes-firewall`'s `/connected-ips`. Our `Q44-G-0147-02` and `Q44-G-0147-03` are incomplete-fix / race gaps in the `vif-route-qubes` half of QSB-056 protection (compounded by `net.py:548` publishing `vm.visible_ip` instead of `vm.ip` to `/connected-ips`).
  - **ADV:02 (`history.tsv:144`, `XSW-02`)**: Previously reported missing `net.fake-ip`/`net.fake-gateway` validation in `qubes-core-admin/qubes/vm/mix/net.py:686-700` and `vif-route-qubes:80-81,162-165` (`patches/qubes-core-agent-linux.patch` patch 13/13; no upstream issue/PR filed; still unfixed in `r44` and `r43`). Matches **LEAD Q44-G-0147-01** (we additionally note the root-mount-namespace `nft` `include "/dev/zero"` DoS vector and `firewall.py:478` `/connected-ips` sibling).
  - **ADV:07 (`history.tsv:141`)**: Runtime firewall tightening in `qubesagent/firewall.py` (`qubes-issues#11321`, `qubes-core-agent-linux#704`); references `vif-route-qubes:140,215-216` only as context.
  - **Tracker proof `QubesOS__qubes-core-agent-linux__harden-network-interfaces-ipv6-limits`**: Previously reported `vif-route-qubes:185-195` `--prefix` filtering skipping `net.ipv6.max_hbh_opts_length` (typo) and `net.ipv6.max_dst_opts_length` (`bug:low`, off by default, no demonstrated security impact).
  - **Tracker `audit/phase2/vpn-netvm-leaks.md` (`VPN-F7`)**: Previously reported `qubes-nat-accel` flowtable (`vif-route-qubes:129-143`) bypassing late-inserted user VPN killswitch rules without `conntrack -F` (downgraded to `LOW` in `k6-gemini.md`).
  - **No prior record** in `history.tsv` or `ref/tracker/` for `Q44-G-0147-02` (`conntrack_purge` before `@downstream` online race), `Q44-G-0147-03` (non-refcounted `@downstream` deletion on overlapping `offline` + atomic rollback of `allowed`), or the functional `qubesdb_read_bool` `"0"`-is-truthy bug (`vif-route-qubes:176`).
- **Result**: Complete duplicate and QSB-completeness accounting done.
