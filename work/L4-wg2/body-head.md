Fixes the issues reported in #1. A crafted `DNS =` line in a `.conf` could add its own nft rules to the gateway, and on a live gateway that was enough to copy downstream traffic out of the uplink in cleartext. This PR validates every `.conf` field before it reaches the ruleset, flushes conntrack on `qvpn use`, refuses config archives with symlink, hardlink or `../` entries, loads the firewall before `eth0` comes up, adds forward/input filtering to `qmode=nat`, pins the SHA-256 of Tiny Core's `rootfs64.gz` in `build.sh`, and fixes `qvif`'s handling of XenStore states 7/8 and IPv6 `ip` values.

Tested end to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off): stock `bbcbd6f` and this PR (`a4e4b88`) built with `build.sh` from the same Tiny Core 17.x rootfs, each booted as a PVH gateway with real WireGuard servers upstream and Fedora 44 qubes downstream.

| Check | stock `bbcbd6f` | this PR |
|---|---|---|
| Crafted `DNS =` line, 5 UDP packets from a downstream qube | loaded; 10 cleartext copies on the uplink | `invalid IPv4 DNS`, 0 cleartext frames |
| Long-lived DNS socket across `qvpn use srv2` | `after_switch: FROM_VPN_DNS_1` | `after_switch: FROM_VPN_DNS_2` |
| Config with `DNS` = `Endpoint` | accepted, DNS dead | refused, DNS keeps working |
| `qmode=nat`, one downstream qube pings another | 3/3 replies | 0/3 |

The decisive lines from the stock run (the uplink capture in the qube above the gateway):

```text
killsw : loaded
table inet qvpn
table ip cp
frames from the gateway MAC on the uplink during T1: 19; with SECRET payload in cleartext: 10
  #0053 vif355.0 src=00:16:3e:5e:6c:00 IPv4 UDP 10.137.0.62:38836 -> 10.99.9.9:9999 payload=b'SECRET-0-cleartext?'
```

and from this PR:

```text
qvpn: /run/vpn/wg/inj.conf: invalid IPv4 DNS '10.99.1.1;};};flushchaininetqvpnoutput;...'
frames from the gateway MAC on the uplink during T1: 5; with SECRET payload in cleartext: 0
```

Unchanged on both: DNS, TCP and UDP through the tunnel, 0 replies with `wg0` down, 0 IPv6 frames from the gateway, `make test` 48/48. One behaviour change to know about: a config tar with any bad entry is refused as a whole, so the gateway stays closed rather than loading the good configs in it (stock extracts the absolute symlink; busybox tar already skips the `..` entries). Not covered: a real VPN provider, the `qcwg-new.sh` dom0 flow, and `qvif` hotplug races (unit tests only).

Full record, scripts and raw logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/eff29ae596a2b640e65f7aab327a6566e72d04de/proofs/James333666999__qubes-core-wg__2/README.md

