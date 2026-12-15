# qubes-issues#11387, ebuild part: real traffic through a gentoo-minimal NetVM, before and after qubes-gentoo PR #41

Question: with `USE="networking -network-manager"` (the `gentoo-minimal` flavour), does a Gentoo NetVM
fail open (forward traffic without the Qubes firewall) or fail closed? Answered by running the real template
as a NetVM on bare-metal Qubes OS 4.3.2 and capturing what leaves it.

## Result

| NetVM template | qubes-firewall | client vif in NetVM | blocked dst 198.51.100.7 left the NetVM | allowed dst 203.0.113.9 left the NetVM |
|---|---|---|---|---|
| official `gentoo-minimal` 4.2.0-202311241320 (stock ebuild) | not installed | DOWN (`cannot execute /etc/xen/scripts/vif-route-qubes`) | 0 packets | 0 packets |
| same + PR #41 head `6a364048` | `failed` (`No module named 'daemon'`) | DOWN (`vif-route-qubes online ... exited with error status 1`) | 0 packets | 0 packets |
| PR + `net-firewall/conntrack-tools` | `failed` (same) | UP | **3 ICMP + 4 TCP SYN** | 3 ICMP |
| PR + `conntrack-tools` + `dev-python/python-daemon` | active | UP | 0 (rejected in the NetVM, `curl` exit 7) | 3 ICMP |
| control: Fedora 44 NetVM | active | UP | 0 (rejected, `curl` exit 7) | 3 ICMP |

So:

- Stock (current `release4.2` ebuild): **fails closed**. The client's vif never comes up, because the
  `install-netvm` files (`vif-route-qubes`, firewall units, nft rulesets) are not installed. The NetVM's own
  uplink setup also fails (`/usr/lib/qubes/qubes-setup-dnat-to-ns: No such file or directory`). The harness
  label "FIREWALL FAIL-OPEN" for this state was wrong; nothing passes.
- PR #41 as it is: still **fails closed**, for two other missing runtime dependencies. `vif-route-qubes`
  calls `conntrack -D` (`conntrack_purge`) and exits 1 without `net-firewall/conntrack-tools`;
  `qubes-firewall` imports `daemon` and dies without `dev-python/python-daemon`. The PR adds neither.
- PR + conntrack-tools only (a template that happens to have conntrack-tools): **fails open**. The vif
  comes up, `qubes-iptables` loads with `forward ... policy accept`, `qubes-firewall` is dead, and traffic to a
  destination the qube's firewall rules drop leaves the NetVM.
- PR + both packages behaves like the Fedora control.

Key lines, uplink capture (`sniff.py`, AF_PACKET on the uplink qube's vif; "in" = sent by the NetVM):

```text
after-pr+conntrack:
15:27:23 vif1736.0 in 10.137.0.10 > 198.51.100.7 ICMP type 8
15:27:25 vif1736.0 in 10.137.0.10 > 198.51.100.7 TCP dport 80 flags 0x02
15:27:29 vif1736.0 in 10.137.0.10 > 203.0.113.9 ICMP type 8
after-pr+conntrack+python-daemon (and control-fedora): only
15:28:33 vif1744.0 in 10.137.0.10 > 203.0.113.9 ICMP type 8
before, after-pr: --- end (0 lines)
```

## Setup

- Bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-4.19.6-7.fc41`), dom0 kernel 6.18.64, KSM off (`bare-metal-env.txt`).
  During the run another test had a PR build of `qubes-core-dom0` installed in dom0 (`4.4.1-1.l1pr1006`); the
  Fedora control shows normal qvm-firewall behaviour under it.
- Topology: `e2e-qig-cl` (Fedora client; `qvm-firewall`: `accept dsthost=203.0.113.9`, then `drop`) ->
  `e2e-qig-gw` (AppVM on the template under test, `provides_network`) -> `e2e-qig-up` (Fedora qube,
  `provides_network`, no uplink; packets reaching its vif are what left the NetVM). Client sends 3 pings and
  a TCP connect to 198.51.100.7 (blocked) and 3 pings to 203.0.113.9 (allowed). Script: `live/traffic.sh`.
- Template: the official `qubes-template-gentoo-minimal-4.2.0-202311241320` from the R4.2
  templates-community-testing repo (RPM signature OK with the Qubes 4.2 community templates key; there is no
  R4.3 build). It has `qubes-core-agent-linux-4.2.26` with `USE="networking"`; its ebuild equals `release4.2`
  `b166e173` except `PYTHON_COMPAT`.
- PR build: PR head `6a364048` ebuild and eclass, emerged in a chroot of that template's root (its own 2023
  portage tree), binary packages installed in a clone of the template with `emerge --usepkgonly` (`live/p2-setup.log`).
  The only change to the PR ebuild is `PYTHON_COMPAT=( python3_{7..11} )`, because the 2023 python eclass
  rejects `python3_13`; `build/template-ebuild-vs-pr.diff` shows the rest is exactly the PR's diff.
  The PR's `qubes_verify_sources_git` verified the real Qubes-signed tag `v4.2.26` during this build
  (the build stops otherwise).
- Extra variants (`live/p2-extra.log`): the same PR template plus binary packages of
  `net-firewall/conntrack-tools-1.4.7-r1` and `dev-python/python-daemon-2.3.2` from the same tree.

## Not covered

The eclass tag-rollback part of the issue was not re-run here (see the earlier harness log with real
Qubes-signed tags). No current-tree Gentoo template was built; the run uses the shipped 2023 template.

## Files

- `live/traffic-<variant>.log`: full run per row (gw service state, client output, capture, vif hotplug log,
  nft ruleset, journal). `live/<variant>-uplink.pcap`: the raw capture (pcap, Linux cooked).
- `live/p2-setup.log`, `live/p2-extra.log`, `live/emerge-usepkgonly.log`: template install and package steps.
- `build/`: chroot build script and emerge logs, the PR ebuild as built, diff against the template's ebuild.
