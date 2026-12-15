# OpenBSD template, drop 1: the net qube code is in the template and it tells dom0 it can enforce firewall rules

Kind: bug, low (the documents and the template disagree). Not a security claim: in a short live test the role
enforced the rules and failed closed. Kept as a tracker note.

## What is inconsistent

The release documents say the net qube role is not part of drop 1:

- PARITY.md: "Network qube role: Not in drop 1", "qvm-firewall enforcement: Not in drop 1".
- TESTER-GUIDE.md, known issues: "using this template as sys-net or sys-firewall is not part of this drop".
- TESTER-GUIDE.md, security finding 2 (the firewall ruleset replaced when the uplink is re-attached): "That code is
  not used by this template".

The template itself ships that role and switches it on by itself:

- `/usr/local/sbin/qubes-xnb-net` (v6.2), `/usr/local/sbin/xnb-proxyarp`, `/usr/local/lib/qubes-agent/qubes-firewall-pf`
  and upstream's `qubesagent/firewall.py` are in the image, and the kernel has the netback driver `xnb(4)`.
- `/etc/rc.local` starts `qubes-xnb-net` at every boot. It waits for qubesdb's `/qubes-netvm-gateway`, which dom0
  writes as soon as `provides_network` is set on the qube, then turns on forwarding and NAT and starts the firewall
  agent.
- `/etc/qubes/post-install.d/10-qubes-agent-features.sh` asks dom0 for `qubes-firewall=1`,
  `supported-service.qubes-firewall=1` and `supported-service.qubes-network=1` whenever those two files are
  installed. dom0 grants them.

So a tester who sets `provides_network` on an OpenBSD qube gets a net qube, and dom0 treats it as one that
enforces `qvm-firewall` rules, in a drop whose documents say the role was left out and that a known firewall bug of
that role is not in the template. One tester in the forum thread already wrote that they want to try an OpenBSD
net qube.

## How to see it

Image (read without booting):

```
r/rrwxr-xr-x 0:0 12211 /usr/local/sbin/qubes-xnb-net
r/rrwxr-xr-x 0:0 8600  /usr/local/sbin/xnb-proxyarp
r/rrwxr-xr-x 0:0 7750  /usr/local/lib/qubes-agent/qubes-firewall-pf
r/rrw-r--r-- 0:0 25712 /usr/local/lib/qubes-agent/qubesagent/firewall.py
/etc/rc.local:  (/usr/local/sbin/qubes-setup-network; /usr/local/sbin/qubes-xnb-net) > /dev/null 2>&1 &
```

Live, after the template's first complete boot (dom0, Qubes OS 4.3.2 nested lab):

```
$ qvm-features openbsd-8
...
supported-service.qubes-firewall            1
supported-service.qubes-network             1
qubes-firewall                              1
```

and in the running template `ps` shows `/bin/sh /usr/local/sbin/qubes-xnb-net` waiting for the net qube key.

## A short live test of the role

An OpenBSD qube with `provides_network` set, its uplink a Linux network qube, and one Linux app qube behind it.
The client fetched two HTTPS addresses after each step: one that the rules were about to allow
(`199.185.178.80`, www.openbsd.org) and one that they were not (`1.1.1.1`).

| Step | Allowed address | Other address |
|---|---|---|
| default rules (accept all) | 200 | 301 |
| `accept dsthost=199.185.178.80 proto=tcp dstports=443`, then `drop` | 200 | refused (curl exit 7) |
| firewall agent killed, right after | refused | refused |
| 12 s later (the script restarted the agent) | 200 | refused |
| uplink taken away and given back (`qvm-prefs <net qube> netvm ''`, then set again) | refused | refused |

From the net qube's log and its rules for the client after the second step:

```
Dec 14 12:59:41 openbsd-8 qubes-xnb-net: gateway 10.137.0.28 , uplink xnf0 10.137.0.28 , pf loaded, forwarding on, firewall agent
-- qubes-firewall/10_137_0_26
pass in quick on qubes_vif inet proto tcp from 10.137.0.26 to 199.185.178.80 port = 443 flags S/SA
block return-icmp(filter-prohib) in quick on qubes_vif inet from 10.137.0.26 to any
```

So the rules were enforced, and a dead agent meant no forwarding. After the uplink came back, `xnf0` was down
with no address and there was no default route: nothing in the template configures a re-attached uplink, so
clients stay cut off until the net qube is restarted. The packet filter rules were the same as before the
re-attach; they were not replaced.

## What was not tested

More than one client, rules by host name, IPv6, spoofed source addresses, traffic aimed at the net qube itself,
and load. The first attempt to start the net qube timed out while another OpenBSD qube was installing patches on
the same busy host; alone it started in 166 s.

## What would help

Either of:

- leave the role out of this template for real: don't install `qubes-xnb-net` and `qubes-firewall-pf` (or make them
  non-executable), so the feature script sends `qubes-firewall=0`;
- or keep it and say so: "the net qube code is installed and starts when provides_network is set; it has had
  little testing in this drop; after an uplink change restart the net qube", and correct the sentence in
  finding 2.

## Evidence

- `logs/02-image-inspect.log` (section "net qube code that is in the image").
- `logs/12-live-template.log` (features after the first boot, process list).
- `logs/20-live-netqube-smoke.log` (the test above).
- Tier: image and live (nested Qubes OS 4.3.2, KSM on at L0).
