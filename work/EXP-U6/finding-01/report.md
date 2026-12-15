# harden-network-interfaces never applies its two IPv6 extension-header limits

**Kind / priority (proposed, for the priority judge):** `[bug:low]` — opt-in hardening that is silently partly a no-op. No security impact demonstrated.

## What breaks

Turning on the opt-in `harden-network-interfaces` qvm-service in a net qube is meant to set, among other things, `net.ipv6.max_hbh_length = 0` and `net.ipv6.max_dst_opts_length = 0` ("Must be set system-wide" in `network/81-qubes.conf.optional`). Neither value is ever applied:

1. `vif-route-qubes` runs `systemd-sysctl` with `--prefix` filters that only cover `net/ipv{4,6}/{conf,neigh}/{all,$vif}`. Both keys live directly under `net/ipv6/`, so systemd-sysctl skips them without a message.
2. The first key is also misspelled: the kernel knob is `net.ipv6.max_hbh_length`. `net.ipv6.max_hbh_opts_length` does not exist (checked on the Qubes 6.18 VM kernel: `ls /proc/sys/net/ipv6/` lists `max_hbh_length`, `max_hbh_opts_number`, `max_dst_opts_length`, `max_dst_opts_number`).

History: both lines were applied globally from `80-qubes.conf` when added in 42560df2 ("Harden network interfaces before enabling them", PR #354). cae4590a ("Allow controlling hardening with qvm-service", Oct 2022) moved them into the optional file applied only through the prefix filter, which made them dead. The misspelling was there from the start, so `max_hbh_length` has never been set.

The rest of the file (per-interface `accept_ra`, `send_redirects`, `accept_source_route`, ...) is applied correctly.

## Who is affected

Only net qubes / ProxyVMs where the user enabled `qvm-service <qube> harden-network-interfaces on` (default: off). Effect: packets carrying an IPv6 Hop-by-Hop or Destination Options header that are delivered to the net qube itself are accepted, when the user asked for them to be dropped. No attacker capability beyond that is claimed; forwarded traffic is unaffected by `max_dst_opts_length` either way (RFC 8200, see advisory 24).

## Evidence (tiers kept separate)

| Tier | What | Result |
|---|---|---|
| Live Qubes 4.3.2 lab, `sys-firewall` (`qubes-core-agent-networking-4.3.48-1.fc44`, `systemd-259.10-1.fc44`, kernel `6.18.66-2.qubes`), inside a throwaway `unshare -n` namespace | Shipped file + shipped prefixes, then patched file + patched prefixes | before: `max_hbh_length=2147483647 max_dst_opts_length=2147483647` stays unchanged; after fix: both `0`. Qube's own netns untouched. `poc/live-sys-firewall-netns.log` |
| Same systemd 259.10 in a Fedora 44 container, block extracted verbatim from the real `vif-route-qubes` | `poc/run-from-script.sh` | `poc/pre-fix.log` / `poc/post-fix.log` |
| Same container, without any `--prefix` (pre-cae4590a behaviour) | control | `Couldn't write '0' to 'net/ipv6/max_hbh_opts_length', ignoring: No such file or directory` (only `max_dst_opts_length` becomes 0) |
| Functional effect, veth + netns, real kernel | UDP datagrams plain / with Dest-Options / with Hop-by-Hop (PadN) from "appvm" to the net qube | pre-fix: `['dstopts', 'hopopts', 'plain']` received; post-fix: `['plain']` (plain UDP still delivered = regression check). `poc/exthdr-before-after.log` |

Key lines from the live run:

```text
sys-firewall  6.18.66-2.qubes.fc41.x86_64  systemd-259.10-1.fc44.x86_64  qubes-core-agent-networking-4.3.48-1.fc44.noarch
-- PRE-FIX: shipped /etc/sysctl.d/81-qubes.conf.optional, shipped prefixes
before: max_hbh_length=2147483647 max_dst_opts_length=2147483647
systemd-sysctl exit=0
after:  max_hbh_length=2147483647 max_dst_opts_length=2147483647
-- POST-FIX: patched file + two added prefixes
after:  max_hbh_length=0 max_dst_opts_length=0
```

Not tested: a full live run with the service actually enabled on a lab net qube and a real downstream qube (would change shared lab state); a downstream qube sending MLD (which carries a Hop-by-Hop Router Alert) to a hardened net qube — with the fix those reports to the net qube itself are dropped, which should be harmless because the net qube does no multicast routing, but a maintainer should confirm that is the intended effect of "max_hbh_length = 0".

## Am I affected?

In a net qube with the service enabled:

```bash
qubesdb-read /qubes-service/harden-network-interfaces   # prints 1 if enabled
sysctl net.ipv6.max_hbh_length net.ipv6.max_dst_opts_length   # 2147483647 = not applied
```

Workaround: add `/rw/config/rc.local` lines `sysctl -w net.ipv6.max_hbh_length=0 net.ipv6.max_dst_opts_length=0` in that qube.

## Fix

`patch/qubes-core-agent-linux-harden-sysctl-ipv6-exthdr.patch` (3 lines; `git apply --check` clean on `qubes-core-agent-linux` `573c5c05`; `bash -n` ok; no new shellcheck warnings): rename the key and pass both keys as explicit `--prefix` arguments. (systemd's `--prefix` match is per path component, so `--prefix=/net/ipv6/max_` would not work.)

Alternative a maintainer may prefer: delete the two lines, if applying them system-wide is no longer wanted. Either way the file should stop promising something it doesn't do.

## Duplicate check

Not in tracker advisories (advisory 24 only cites `max_dst_opts_length` as not consulted on the forward path); no upstream issue/PR mentions `max_hbh` or `harden-network-interfaces` (GitHub search, 12 Dec 2026); open qubes-core-agent-linux PRs #704/#705/#710/#711/#714 touch other files.
