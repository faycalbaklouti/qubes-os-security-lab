This fixes two problems in the Gentoo overlay. `qubes.eclass` accepts an older signed release when a Git mirror serves it under a newer tag name. A `gentoo-minimal` template (`USE="networking -network-manager"`) used as a NetVM passes no client traffic.

The eclass checked whether *any* signed tag points at the commit (`git tag --points-at`), not the tag the ebuild asked for. The ebuild tied the NetVM scripts, the firewall services and `nftables` to `USE="network-manager"`, which `gentoo-minimal` doesn't set.

The branch has three commits:

1. `eclass/qubes.eclass`: verify `refs/tags/<tag>` itself. Check that the `tag <name>` header inside the signed tag object matches `<tag>`, and that `HEAD` is the commit the tag points at. `EGIT_COMMIT=HEAD` (live `*9999` ebuilds) still works. The keyring goes in a temporary `GNUPGHOME` under `${T}`, removed after `gpgconf --kill all`.
2. `qubes-core-agent-linux` ebuild: under `networking?`, add `net-firewall/conntrack-tools` and `sys-apps/iproute2` and move `net-firewall/nftables` there. Run `install-netvm` and enable or disable the `qubes-{network,firewall,antispoof,iptables,updates-proxy}` services based on `networking` instead of `network-manager`. Set `ExecStart=/sbin/nft` in `qubes-antispoof.service`, a path that works on split-usr (`17.1`) and merged-usr (`23.0`) profiles.
3. `qubes-core-agent-linux` ebuild: the `${myopt} rm -r "$DESTDIR/etc/..."` lines in `src_install` never removed anything. They ran `DESTDIR=...` as a command, with `$DESTDIR` unset. They are now `rm -rf "${ED}"/etc/yum* "${ED}"/etc/dnf* "${ED}"/etc/init.d || die`.

Merge note: `qubes-core-agent-linux-4.2.{37,38}.ebuild` are symlinks to `.qubes-core-agent-linux.ebuild.0`, so `app-emulation/qubes-core-agent-linux/Manifest` has to be regenerated and signed on merge. A `-r1` (or version) bump would let existing installs pick up the new `RDEPEND` without `--changed-deps`. Versions before 4.2.35 also needed `dev-python/python-daemon`. Upstream dropped it in `367b4f3e`, so 4.2.37 and 4.2.38 don't need it.

### Results

| Test | Stock `release4.2` (`b166e17`) | This PR (`e122cb9`) |
|---|---|---|
| Genuine Qubes-signed `v4.2.38` | `rc=0` | `rc=0` |
| Unsigned `v4.99.0` on the signed `v4.2.26` commit | `rc=0` (older release accepted) | `rc=1` `Tag header mismatch for v4.99.0` |
| `refs/tags/v4.2.38` pointed at the signed `v4.2.26` tag object | not run (same `--points-at` path as the row above) | `rc=1` `Tag header mismatch for v4.2.38 (got 'v4.2.26')` |
| `EGIT_COMMIT=HEAD`, signed commit / unsigned commit | not run | `rc=0` / `rc=1` |
| Gentoo NetVM: `qubes-network`, `-iptables`, `-antispoof`, `-firewall` | `active inactive inactive inactive` | `active active active active` |
| Gentoo NetVM: client's `vif` | `DOWN` | `UP` |
| Client pings allowed `203.0.113.9` | 0/3 replies | 3/3 replies |
| Client traffic to blocked `198.51.100.7` | nothing passes at all | rejected (`icmp admin-prohibited`, `curl` exit 7), 0 packets leave the NetVM |

The eclass checks used real Qubes-signed `qubes-core-agent-linux` tags (`v4.2.18`, `v4.2.26`, `v4.2.38`) in a `gentoo-minimal` chroot. The NetVM test ran on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, dom0 kernel `6.18.66-2.qubes.fc41`, KSM off) with the official `qubes-template-gentoo-minimal-4.2.0-202311241320` template as the client's NetVM. The client's firewall was `accept 203.0.113.9/32`, then `drop`.

Before is that template as shipped (`qubes-core-agent-linux-4.2.26`). After is a clone upgraded with `emerge --usepkgonly` to `qubes-utils-4.2.18` and `qubes-core-agent-linux-4.2.38`, built from this branch. Portage pulled in `nftables` and `conntrack-tools` from the new `RDEPEND`. Stock 4.2.38 was not built for comparison. The `network-manager` gating that causes the failure is the same in the 4.2.26 and 4.2.38 ebuilds.

Not tested: a merged-usr `23.0` template was not booted. The 2023 template's portage tree needed `PYTHON_COMPAT` widened to `python3_{10..11}` for the build. That change is local to the test and not part of this PR.

Proof and raw logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e2d9d55a8dfbec26bb12632a44cfbf3d60ab50ba/proofs/QubesOS__qubes-gentoo__41/README.md

<details>
<summary>Eclass checks and dependency resolution (chroot)</summary>

```text
--- Case A: Genuine Qubes-signed release tag v4.2.38 ---
[stock-b166e17] tag=v4.2.38 -> rc=0 | gpg: inserting ownertrust of 6
[revised-pr41] tag=v4.2.38 -> rc=0 | 
--- Case B: Rollback via unsigned tag v4.99.0 pointing at older signed v4.2.26 commit ---
[stock-b166e17] tag=v4.99.0 -> rc=0 | 
[revised-pr41] tag=v4.99.0 -> rc=1 | DIE: Tag header mismatch for v4.99.0 (got '')!
--- Case C: Rollback via refs/tags/v4.2.38 overwritten to point at older genuine signed tag object v4.2.26 ---
[...]
[revised-pr41] tag=v4.2.38 -> rc=1 | DIE: Tag header mismatch for v4.2.38 (got 'v4.2.26')!
--- Case D: Live *9999 ebuild mode (EGIT_COMMIT=HEAD on signed commit v4.2.38 vs unsigned commit) ---
[revised-pr41-HEAD-signed] tag=HEAD -> rc=0 | 
[revised-pr41-HEAD-unsigned] tag=HEAD -> rc=1 | DIE: Signature verification failed for HEAD!

--- emerge --pretend --tree =app-emulation/qubes-core-agent-linux-4.2.38 ---
[...]
[ebuild  N     ] net-libs/libnfnetlink-1.0.2::gentoo  USE="-verify-sig" 292 KiB
[ebuild  N     ] net-libs/libnftnl-1.2.6:0/11::gentoo  USE="(split-usr) -examples -static-libs -test -verify-sig" 329 KiB
[ebuild  N     ] net-libs/libnetfilter_queue-1.0.5::gentoo  USE="-doc -static-libs -verify-sig" 307 KiB
[ebuild  N     ] net-libs/libnetfilter_cthelper-1.0.1-r1::gentoo  USE="-verify-sig" 285 KiB
[ebuild  N     ] net-libs/libnetfilter_cttimeout-1.0.1::gentoo  USE="-verify-sig" 286 KiB
[ebuild  N     ] net-libs/libnetfilter_conntrack-1.0.9-r1::gentoo  USE="-verify-sig" 365 KiB
[ebuild  N     ] net-firewall/nftables-1.0.8-r2:0/1::gentoo  USE="gmp readline -debug -doc -json -libedit -python -static-libs -test -verify-sig -xtables" PYTHON_TARGETS="python3_11 -python3_10" 863 KiB
[ebuild  N     ] net-firewall/conntrack-tools-1.4.7-r1::gentoo  USE="cthelper cttimeout systemd -doc -verify-sig" 528 KiB
[ebuild     U  ] app-emulation/qubes-core-agent-linux-4.2.38::qubes [4.2.26::qubes] USE="networking -nautilus -network-manager -pandoc-bin -passwordless-root" PYTHON_TARGETS="python3_11 -python3_10" 0 KiB

Total: 9 packages (1 upgrade, 8 new), Size of downloads: 3252 KiB
[...]
ExecStart=/sbin/nft -f /etc/qubes/qubes-antispoof.nft
[...]
qlist confirms 0 /etc/yum*, /etc/dnf*, /etc/init.d files owned by qubes-core-agent-linux-4.2.38
```

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e2d9d55a8dfbec26bb12632a44cfbf3d60ab50ba/proofs/QubesOS__qubes-gentoo__41/e2e-chroot-eclass-and-build.log
</details>

<details>
<summary>Before: shipped gentoo-minimal as NetVM (qubes-core-agent-linux-4.2.26)</summary>

```text
Host: bare-metal Qubes OS 4.3.2 dom0 (Xen 4.19.6, kernel 6.18.66-2.qubes.fc41.x86_64, KSM off)
Base release4.2 SHA: b166e1731e5b38e12c57035559d253662f65448b
PR #41 head SHA:     e122cb9e8a275d43650d4383d6d5c4b396b425f0

Client firewall rules (qvm-firewall test-client list):
NO  ACTION  HOST            PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  203.0.113.9/32  -         -        -               -          -       -
1   drop    -               -         -        -               -          -       -
[...]
[Gentoo NetVM] service states (qubes-network qubes-iptables qubes-antispoof qubes-firewall):
active inactive inactive inactive
[Gentoo NetVM] interfaces & nft qubes-firewall table:
lo               UNKNOWN        00:00:00:00:00:00 <LOOPBACK,UP,LOWER_UP> 
eth0             UP             00:16:3e:5e:6c:00 <BROADCAST,MULTICAST,UP,LOWER_UP> 
vif261.0         DOWN           fe:ff:ff:ff:ff:ff <BROADCAST,MULTICAST> 
/bin/bash: line 1: nft: command not found
[Client] testing BLOCKED destination 198.51.100.7 (3 ICMP pings + TCP:80 connect):
3 packets transmitted, 0 received, 100% packet loss, time 2048ms

curl_blocked_rc=28
[Client] testing ALLOWED destination 203.0.113.9 (3 ICMP pings):
3 packets transmitted, 0 received, 100% packet loss, time 2046ms

[Upstream capture] Packets that left the Gentoo NetVM onto upstream vif:
total_captured_packets=0
```

Raw log (qube names shortened above): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e2d9d55a8dfbec26bb12632a44cfbf3d60ab50ba/proofs/QubesOS__qubes-gentoo__41/e2e-live-gentoo-netvm.log
</details>

<details>
<summary>After: clone upgraded to qubes-core-agent-linux-4.2.38 from this branch</summary>

```text
Stock installed qubes-core-agent-linux & USE flags:
abi_x86_64 amd64 elibc_glibc kernel_linux networking python_targets_python3_11
/var/db/pkg/app-emulation/qubes-core-agent-linux-4.2.26
nft: not installed on stock
conntrack: not installed on stock
ls: cannot access '/etc/xen/scripts/vif-route-qubes': No such file or directory
ls: cannot access '/lib/systemd/system/qubes-firewall.service': No such file or directory
[...]
>>> Completed (7 of 10) net-firewall/nftables-1.0.8-r2::gentoo
>>> Completed (8 of 10) net-firewall/conntrack-tools-1.4.7-r1::gentoo
>>> Completed (9 of 10) app-emulation/qubes-utils-4.2.18::qubes
>>> Completed (10 of 10) app-emulation/qubes-core-agent-linux-4.2.38::qubes
Post-upgrade tools, services, and /etc cleanup:
/sbin/nft
nftables v1.0.8 (Old Doc Yak #2)
/usr/sbin/conntrack
conntrack v1.4.7 (conntrack-tools)
ExecStart=/sbin/nft -f /etc/qubes/qubes-antispoof.nft
-rwxr-xr-x 1 root root 8520 Dec 12 16:26 /etc/xen/scripts/vif-route-qubes
-rw-r--r-- 1 root root  253 Dec 12 16:26 /lib/systemd/system/qubes-firewall.service
enabled enabled enabled enabled enabled
No leftover /etc/yum* or /etc/dnf* directories

Client firewall rules (qvm-firewall test-client list):
NO  ACTION  HOST            PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  203.0.113.9/32  -         -        -               -          -       -
1   drop    -               -         -        -               -          -       -
[...]
[Gentoo NetVM] service states (qubes-network qubes-iptables qubes-antispoof qubes-firewall):
active active active active
[Gentoo NetVM] interfaces & nft qubes-firewall table:
lo               UNKNOWN        00:00:00:00:00:00 <LOOPBACK,UP,LOWER_UP> 
eth0             UP             00:16:3e:5e:6c:00 <BROADCAST,MULTICAST,UP,LOWER_UP> 
vif264.0         UP             fe:ff:ff:ff:ff:ff <BROADCAST,MULTICAST,UP,LOWER_UP> 
table ip qubes-firewall {
	chain forward {
		type filter hook forward priority filter; policy drop;
		ct state established,related accept
		iifname != "vif*" accept
		ip saddr 10.137.0.7 jump qbs-10-137-0-7
	}
[...]
	chain qbs-10-137-0-7 {
		ip daddr 203.0.113.9 accept
		reject with icmp admin-prohibited
		reject with icmp admin-prohibited
[... the test script cut the table listing here ...]
[Client] testing BLOCKED destination 198.51.100.7 (3 ICMP pings + TCP:80 connect):
3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2027ms

curl_blocked_rc=7
[Client] testing ALLOWED destination 203.0.113.9 (3 ICMP pings):
3 packets transmitted, 3 received, 0% packet loss, time 2043ms
rtt min/avg/max/mdev = 0.468/0.698/0.832/0.163 ms
[Upstream capture] Packets that left the Gentoo NetVM onto upstream vif:
16:36:56 vif263.0 in 10.137.0.5 > 203.0.113.9 ICMP type 8
16:36:57 vif263.0 in 10.137.0.5 > 203.0.113.9 ICMP type 8
16:36:58 vif263.0 in 10.137.0.5 > 203.0.113.9 ICMP type 8
total_captured_packets=3
```

Raw log (qube names shortened above): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e2d9d55a8dfbec26bb12632a44cfbf3d60ab50ba/proofs/QubesOS__qubes-gentoo__41/e2e-live-gentoo-netvm.log
</details>

Fixes QubesOS/qubes-issues#11387

Written with AI assistance.
