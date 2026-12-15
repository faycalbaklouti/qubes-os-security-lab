# Minimal templates: which protections come from packages a minimal template doesn't install

Templates: `debian-13-minimal` 4.3.0-202607181310 and `fedora-44-minimal` 4.3.0-202607140136 from `templates-itl` (fresh, not updated in this lane: the lab had no CPU to spare; package presence doesn't change with updates). Documentation compared: `doc.qubes-os.org/en/latest/user/templates/minimal-templates.html` (fetched 14 Dec 2026).

## Protections by package

| Protection | Package that ships it | In a minimal template as installed | What the documentation tells users to add |
|---|---|---|---|
| The qube's own input firewall (`qubes-iptables.service`, `/etc/qubes/qubes-ipv4.nft`, `qubes-ipv6*.nft`) and the anti-spoofing table (`qubes-antispoof.service`, `qubes-antispoof.nft`) | `qubes-core-agent-networking` | no: neither inventory has `qubes-iptables`, `qubes-antispoof`, `/etc/qubes/qubes-*.nft` or `qubes-firewall` (`debian-13-minimal` has `nftables 1.1.3` as a base dependency, without Qubes rules) | "Networking: `qubes-core-agent-networking`" (both distributions) |
| Network setup of `eth0` itself (`setup-ip`, `qubes-network-uplink@.service`) | `qubes-core-agent-networking` | no `setup-ip` and no `qubes-network-uplink*` units in either inventory, so an app qube on a minimal template has no network at all: it fails closed, not open | same line |
| Firewall rules for connected qubes (`qubes-firewall`) and forwarding (`qubes-network.service`) | `qubes-core-agent-networking` | no | "FirewallVM ... at least `qubes-core-agent-networking`" (Fedora adds `iproute`) |
| Updates proxy client in templates (`qubes-updates-proxy-forwarder.socket`, `update-proxy-configs`) | `qubes-core-agent` | yes | nothing needed |
| Updates proxy server for an UpdateVM (`qubes-updates-proxy.service`, `tinyproxy-updates.conf`, `updates-blacklist`) | `qubes-core-agent-networking` (+ `tinyproxy`) | no | covered by the networking line; `qubes-core-agent-dom0-updates` for the dom0 UpdateVM |
| File copy and open-in-qube checks (`qfile-unpacker` + `libqubes-pure`, `vm-file-editor`) | `qubes-core-agent`, `qubes-utils` | yes | nothing needed |
| Root inside the qube | `qubes-core-agent-passwordless-root` gives `user` sudo/polkit/su without a password | not installed: root has no password and `user` cannot become root, which is stronger isolation inside the qube | "optional by design"; install only if wanted |
| SELinux policy for Qubes paths (Fedora) | `qubes-core-agent-selinux`, `selinux-policy-targeted` | installed in `fedora-44-minimal` (4.3.46, 44.4) but SELinux is off at boot: the template has no `selinux` feature, so dom0 doesn't add `selinux=1 security=selinux`; `/etc/selinux/config` says permissive | not mentioned |
| AppArmor profiles (Debian) | `apparmor` | not installed in `debian-13-minimal`; the template has no `apparmor` feature | not mentioned |
| Keyboard and mouse from a USB qube to dom0 | `qubes-input-proxy-sender` | no (fails closed: USB input simply doesn't reach dom0) | "USB qube ... `qubes-usb-proxy` ... `qubes-input-proxy-sender`" |

## Live check: a firewall qube built from each minimal template as the documentation says

Lab u40 (nested Qubes OS 4.3.2, KSM on at L0, dom0 boot_id `886f147c-9531-40e7-b432-b67147a3ed14`), `net_u40.py minsetup minfw` (`lab/net/net-run.log`): a clone of each minimal template got the packages the documentation lists for a firewall qube, a qube with `provides_network=True` and the `qubes-firewall` service was created from the clone between the uplink qube and a Debian client with the usual `accept 203.0.113.10/udp/9999, drop` rules, then probed.

| Template clone | Installed through the updates proxy | Firewall qube boot | `qubes-firewall` / `qubes-iptables` / `qubes-network`, `ip_forward` | Tables | Packets from the client at the uplink |
|---|---|---|---|---|---|
| debian-13-minimal | `apt-get install qubes-core-agent-networking`: 4.3.48-1+deb13u1, with nftables 1.1.3-1, conntrack 1:1.4.8-2, python3-qubesdb 4.3.3 | 186 s | active / active / active, 1 | `ip qubes`, `ip6 qubes`, `ip qubes-firewall`, `ip6 qubes-firewall`, `inet qubes-nat-accel` | none |
| fedora-44-minimal | `dnf install qubes-core-agent-networking iproute`: 4.3.48-1.fc44, with nftables 1.1.6, conntrack-tools 1.4.9, python3-qubesdb 4.3.3, dbus-broker 37 | 99 s | active / active / active, 1 | same | none |

The `qubes-firewall` journal shows the service starting and reloading the client rules twice, and no unit failed. So the documented package set gives a firewall qube whose Qubes services run and whose rules load on both distributions.

The traffic result is inconclusive: the uplink's `tcpdump` saw no packet from the client in either run, allowed ones included, so these runs can't tell "enforces the rules" from "doesn't forward". The probe script swallows send errors, and the client's three ping errors don't say where they came from. The same probe through firewall qubes on full templates on bare metal counted 68 allowed and 0 forbidden (`covered-clean.md` section 3). The minimal case wasn't resolved before the lab was stopped.
