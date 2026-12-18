# qubes-issues#11387, ebuild part: real traffic through a gentoo-minimal NetVM, before and after qubes-gentoo PR #41

The stock gentoo-minimal template fails closed as a NetVM: a client behind it gets no network at all. With PR #41 at head `6a364048` it still fails closed, for two missing runtime dependencies. With one of them added, it fails open, and traffic that the client's firewall rules drop leaves the NetVM. An uplink capture measured the traffic leaving the real template, run as a NetVM on bare-metal Qubes OS 4.3.2.

The question was whether a Gentoo NetVM with `USE="networking -network-manager"`, the `gentoo-minimal` flavour, fails open or fails closed.

As of 18 December 2026, [QubesOS/qubes-issues#11387](https://github.com/QubesOS/qubes-issues/issues/11387) and [QubesOS/qubes-gentoo#41](https://github.com/QubesOS/qubes-gentoo/pull/41) are open. Since 16 December #41 changes only the eclass (head `8e8fd610`), so it no longer touches the ebuild runs on this page. Its current fix is tested in [its own record](../QubesOS__qubes-gentoo__41-tagcheck-20261216/README.md).

## Result

| NetVM template | In the NetVM | What left the NetVM |
|---|---|---|
| A. stock | no firewall, client vif DOWN | nothing |
| B. PR #41 | firewall `failed`, client vif DOWN | nothing |
| C. PR + conntrack-tools | firewall `failed`, client vif UP | **3 ICMP + 4 TCP SYN** to the blocked address, 3 ICMP to the allowed one |
| D. PR + conntrack-tools + python-daemon | firewall active, client vif UP | 3 ICMP to the allowed address only |
| E. Fedora 44 (control) | firewall active, client vif UP | 3 ICMP to the allowed address only |

The client sends 3 pings and a TCP connect to 198.51.100.7, which its firewall rules drop, and 3 pings to 203.0.113.9, which they allow. The templates and what the NetVM logged:

- A. The official `gentoo-minimal` 4.2.0-202311241320 with the stock ebuild. qubes-firewall is not installed, and the client's vif stays DOWN (`cannot execute /etc/xen/scripts/vif-route-qubes`).
- B. The same with PR #41 head `6a364048`. qubes-firewall is `failed` with `No module named 'daemon'`. The vif stays DOWN (`vif-route-qubes online ... exited with error status 1`).
- C. The PR template with `net-firewall/conntrack-tools`. qubes-firewall is `failed` as in B, but the vif comes up.
- D. The PR template with `conntrack-tools` and `dev-python/python-daemon`. The NetVM rejects the blocked traffic (`curl` exit 7).
- E. The Fedora 44 NetVM, as a control. It rejects the blocked traffic too (`curl` exit 7).

So the stock template (current `release4.2` ebuild) fails closed. The client's vif never comes up, because the `install-netvm` files (`vif-route-qubes`, firewall units, nft rulesets) are not installed. The NetVM's own uplink setup also fails (`/usr/lib/qubes/qubes-setup-dnat-to-ns: No such file or directory`). The harness label "FIREWALL FAIL-OPEN" for this state was wrong.

PR #41 at head `6a364048` still fails closed, for two other missing runtime dependencies. `vif-route-qubes` calls `conntrack -D` (`conntrack_purge`) and exits 1 without `net-firewall/conntrack-tools`. `qubes-firewall` imports `daemon` and dies without `dev-python/python-daemon`. The PR at that head adds neither.

A PR template that happens to have conntrack-tools, but not python-daemon, fails open. The vif comes up, `qubes-iptables` loads with `forward ... policy accept`, `qubes-firewall` is dead, and traffic to a destination that the qube's firewall rules drop leaves the NetVM. With both packages the template behaves like the Fedora control.

Key lines of the uplink capture, made with `sniff.py` (AF_PACKET on the uplink qube's vif). "in" means sent by the NetVM:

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

- Bare-metal Qubes OS 4.3.2 with Xen 4.19.6 (`xen-4.19.6-7.fc41`) and dom0 kernel 6.18.64. The versions are in [`live/bare-metal-env.txt`](live/bare-metal-env.txt). KSM was off, and nothing here depends on timing or memory.
- During the run another test had a PR build of `qubes-core-dom0` installed in dom0 (`4.4.1-1.l1pr1006`). The Fedora control shows normal qvm-firewall behaviour under it.
- Topology: a Fedora client qube, with `qvm-firewall` rules `accept dsthost=203.0.113.9`, then `drop`. Behind it, the NetVM under test: an AppVM on the template under test, with `provides_network`. Behind that, an uplink qube: a Fedora qube with `provides_network` and no uplink, so packets reaching its vif are what left the NetVM. The qubes appear by role here and by names starting with `e2e-qig` in the logs. Script: `live/traffic.sh`.
- Template: the official `qubes-template-gentoo-minimal-4.2.0-202311241320` from the R4.2 templates-community-testing repo. Its RPM signature is OK with the Qubes 4.2 community templates key, and there is no R4.3 build. It has `qubes-core-agent-linux-4.2.26` with `USE="networking"`, and its ebuild equals `release4.2` `b166e173` except `PYTHON_COMPAT`.
- PR build: the ebuild and eclass of PR head `6a364048`, emerged in a chroot of that template's root, with its own 2023 portage tree. The binary packages were installed in a clone of the template with `emerge --usepkgonly` (`live/p2-setup.log`). The only change to the PR ebuild is `PYTHON_COMPAT=( python3_{7..11} )`, because the 2023 python eclass rejects `python3_13`. [`template-ebuild-vs-pr.diff`](../../work/QI-fix/proof/QubesOS__qubes-issues__11387/build/template-ebuild-vs-pr.diff) shows that the rest is exactly the PR's diff. During this build, the PR's `qubes_verify_sources_git` verified the real Qubes-signed tag `v4.2.26`. Without that, the build stops.
- Extra variants (`live/p2-extra.log`): the same PR template plus binary packages of `net-firewall/conntrack-tools-1.4.7-r1` and `dev-python/python-daemon-2.3.2` from the same tree.

## Not covered

The eclass tag-rollback part of the issue was not re-run here. The earlier harness log has it, with real Qubes-signed tags. No current-tree Gentoo template was built. The run uses the shipped 2023 template.

## Files

- `live/traffic-<variant>.log`: full run per row (gw service state, client output, capture, vif hotplug log, nft ruleset, journal). `live/<variant>-uplink.pcap`: the raw capture (pcap, Linux cooked).
- [`live/p2-setup.log`](live/p2-setup.log), [`live/p2-extra.log`](live/p2-extra.log), [`live/emerge-usepkgonly.log`](live/emerge-usepkgonly.log): template install and package steps.
- The build folder is not in this proof folder. The tracker's working data holds a copy, with the chroot build script and the diff against the ebuild of the template ([build/](../../work/QI-fix/proof/QubesOS__qubes-issues__11387/build/)). The emerge logs of the build and the PR ebuild as built are not published.
- [`live/traffic.sh`](live/traffic.sh), [`live/sniff.py`](live/sniff.py), [`live/p2-setup.sh`](live/p2-setup.sh), [`live/p2-extra.sh`](live/p2-extra.sh): the scripts of the run.

Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
