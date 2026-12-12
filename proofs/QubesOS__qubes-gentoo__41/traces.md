<details>
<summary>eclass/qubes.eclass signed-tag & rollback checks + Portage dependency resolution (4.2.38)</summary>

```text
============================================================
PART 1: eclass/qubes.eclass Signed-Tag & Rollback Verification
============================================================
--- Case A: Genuine Qubes-signed release tag v4.2.38 ---
[stock-b166e17] tag=v4.2.38 -> rc=0 | gpg: inserting ownertrust of 6
[revised-pr41] tag=v4.2.38 -> rc=0 | 
--- Case B: Rollback via unsigned tag v4.99.0 pointing at older signed v4.2.26 commit ---
[stock-b166e17] tag=v4.99.0 -> rc=0 | 
[revised-pr41] tag=v4.99.0 -> rc=1 | DIE: Tag header mismatch for v4.99.0 (got '')!
--- Case C: Rollback via refs/tags/v4.2.38 overwritten to point at older genuine signed tag object v4.2.26 ---
[old-pr-6a364048] tag=v4.2.38 -> rc=0 | 
[revised-pr41] tag=v4.2.38 -> rc=1 | DIE: Tag header mismatch for v4.2.38 (got 'v4.2.26')!
--- Case D: Live *9999 ebuild mode (EGIT_COMMIT=HEAD on signed commit v4.2.38 vs unsigned commit) ---
[revised-pr41-HEAD-signed] tag=HEAD -> rc=0 | 
[revised-pr41-HEAD-unsigned] tag=HEAD -> rc=1 | DIE: Signature verification failed for HEAD!

--- emerge --pretend --tree =app-emulation/qubes-core-agent-linux-4.2.38 (confirming conntrack-tools & nftables pulled in automatically under USE="networking -network-manager"): ---
 * Last emerge --sync was 3y 19d 3h 43m 42s ago.

These are the packages that would be merged, in order:

Calculating dependencies  ... done!
Dependency resolution took 7.81 s.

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

!!! The following installed packages are masked:
- sys-apps/groff-1.22.4::gentoo (masked by: package.mask)
For more information, see the MASKED PACKAGES section in the emerge
man page or refer to the Gentoo Handbook.


 * IMPORTANT: 12 news items need reading for repository 'gentoo'.
 * Use eselect news read to view new items.

--- Built binary packages & installed files check: ---
/var/cache/binpkgs/app-emulation/:
total 8.0K
drwxr-xr-x 2 root portage 4.0K Dec 12 16:26 qubes-core-agent-linux
drwxr-xr-x 2 root portage 4.0K Dec 12 16:26 qubes-utils

/var/cache/binpkgs/net-firewall/:
total 8.0K
drwxr-xr-x 2 root portage 4.0K Dec 12 16:26 conntrack-tools
drwxr-xr-x 2 root portage 4.0K Dec 12 16:25 nftables
ExecStart=/sbin/nft -f /etc/qubes/qubes-antispoof.nft
drwxr-xr-x 1 root root 4096 Dec 12 16:26 /etc/init.d
Confirmed /etc/yum*, /etc/dnf*, /etc/init.d removed cleanly from image
qlist confirms 0 /etc/yum*, /etc/dnf*, /etc/init.d files owned by qubes-core-agent-linux-4.2.38
tar: Removing leading `/' from member names
tar: Removing leading `/' from hard link targets
-rw-r--r-- 1 root root 1.3M Dec 12 16:27 /srv/qubes-lab/runs/completion-20261212/L8-e2e-build-boot/build/out/pr41-v2-binpkgs.tar.gz
=== GENTOO #41 CHROOT BUILD & ECLASS VERIFICATION COMPLETE ===
```

Raw log: __RAW_BASE__/e2e-chroot-eclass-and-build.log
</details>

<details>
<summary>Before: stock official gentoo-minimal NetVM on bare-metal Qubes OS 4.3.2 (USE="networking -network-manager")</summary>

```text
=== QubesOS/qubes-gentoo#41 Live Bare-Metal Qubes OS 4.3.2 Gentoo NetVM (USE='networking -network-manager') Proof ===
Date (UTC): 2026-12-12T16:35:13Z
Host: bare-metal Qubes OS 4.3.2 dom0 (Xen 4.19.6, kernel 6.18.66-2.qubes.fc41.x86_64, KSM off)
boot_id: ef0697c8-6fe4-404b-a5cb-a2e10a927de9 hostname: dom0
Base release4.2 SHA: b166e1731e5b38e12c57035559d253662f65448b
PR #41 head SHA:     e122cb9e8a275d43650d4383d6d5c4b396b425f0

============================================================
2. BEFORE: Stock official gentoo-minimal (USE='networking -network-manager') (NetVM template: gentoo-minimal)
============================================================
Client firewall rules (qvm-firewall e2e-l8-gcl list):
NO  ACTION  HOST            PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  203.0.113.9/32  -         -        -               -          -       -
1   drop    -               -         -        -               -          -       -
Running as unit: e2e-sniff.service; invocation ID: f4b471a64f6b47098e38b9d1e7366acc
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

Raw log: __RAW_BASE__/e2e-live-gentoo-netvm.log
</details>

<details>
<summary>After & regression: PR #41 gentoo-minimal upgraded to qubes-core-agent-linux-4.2.38 (firewall blocks 198.51.100.7, forwards 203.0.113.9)</summary>

```text
============================================================
1. Preparing PR #41 template clone via emerge --usepkgonly =app-emulation/qubes-utils-4.2.18 =app-emulation/qubes-core-agent-linux-4.2.38
============================================================
e2e-l8-gtpl-pr41: Cloning private volume
e2e-l8-gtpl-pr41: Cloning root volume
Stock installed qubes-core-agent-linux & USE flags:
abi_x86_64 amd64 elibc_glibc kernel_linux networking python_targets_python3_11
/var/db/pkg/app-emulation/qubes-core-agent-linux-4.2.26
nft: not installed on stock
conntrack: not installed on stock
ls: cannot access '/etc/xen/scripts/vif-route-qubes': No such file or directory
ls: cannot access '/lib/systemd/system/qubes-firewall.service': No such file or directory
>>> Emerging binary (1 of 10) net-libs/libnfnetlink-1.0.2::gentoo
>>> Installing (1 of 10) net-libs/libnfnetlink-1.0.2::gentoo
>>> Completed (1 of 10) net-libs/libnfnetlink-1.0.2::gentoo
>>> Emerging binary (2 of 10) net-libs/libnftnl-1.2.6::gentoo
>>> Installing (2 of 10) net-libs/libnftnl-1.2.6::gentoo
>>> Completed (2 of 10) net-libs/libnftnl-1.2.6::gentoo
>>> Emerging binary (3 of 10) net-libs/libnetfilter_conntrack-1.0.9-r1::gentoo
>>> Installing (3 of 10) net-libs/libnetfilter_conntrack-1.0.9-r1::gentoo
>>> Completed (3 of 10) net-libs/libnetfilter_conntrack-1.0.9-r1::gentoo
>>> Emerging binary (4 of 10) net-libs/libnetfilter_queue-1.0.5::gentoo
>>> Installing (4 of 10) net-libs/libnetfilter_queue-1.0.5::gentoo
>>> Completed (4 of 10) net-libs/libnetfilter_queue-1.0.5::gentoo
>>> Emerging binary (5 of 10) net-libs/libnetfilter_cthelper-1.0.1-r1::gentoo
>>> Installing (5 of 10) net-libs/libnetfilter_cthelper-1.0.1-r1::gentoo
>>> Completed (5 of 10) net-libs/libnetfilter_cthelper-1.0.1-r1::gentoo
>>> Emerging binary (6 of 10) net-libs/libnetfilter_cttimeout-1.0.1::gentoo
>>> Installing (6 of 10) net-libs/libnetfilter_cttimeout-1.0.1::gentoo
>>> Completed (6 of 10) net-libs/libnetfilter_cttimeout-1.0.1::gentoo
>>> Emerging binary (7 of 10) net-firewall/nftables-1.0.8-r2::gentoo
>>> Installing (7 of 10) net-firewall/nftables-1.0.8-r2::gentoo
>>> Completed (7 of 10) net-firewall/nftables-1.0.8-r2::gentoo
>>> Emerging binary (8 of 10) net-firewall/conntrack-tools-1.4.7-r1::gentoo
>>> Installing (8 of 10) net-firewall/conntrack-tools-1.4.7-r1::gentoo
>>> Completed (8 of 10) net-firewall/conntrack-tools-1.4.7-r1::gentoo
>>> Emerging binary (9 of 10) app-emulation/qubes-utils-4.2.18::qubes
>>> Installing (9 of 10) app-emulation/qubes-utils-4.2.18::qubes
>>> Completed (9 of 10) app-emulation/qubes-utils-4.2.18::qubes
>>> Emerging binary (10 of 10) app-emulation/qubes-core-agent-linux-4.2.38::qubes
>>> Installing (10 of 10) app-emulation/qubes-core-agent-linux-4.2.38::qubes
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

============================================================
3. AFTER & REGRESSION: PR #41 gentoo-minimal upgraded to qubes-core-agent-linux-4.2.38 (NetVM template: e2e-l8-gtpl-pr41)
============================================================
Client firewall rules (qvm-firewall e2e-l8-gcl list):
NO  ACTION  HOST            PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  203.0.113.9/32  -         -        -               -          -       -
1   drop    -               -         -        -               -          -       -
Running as unit: e2e-sniff.service; invocation ID: 3ec358ceb64b4cdbaaccbaefaa9a0297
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

	chain prerouting {
		type filter hook prerouting priority raw; policy accept;
		iifname != "vif*" ip saddr 10.137.0.7 drop
	}

	chain postrouting {
		type filter hook postrouting priority raw; policy accept;
		oifname != "vif*" ip daddr 10.137.0.7 drop
	}

	chain qbs-10-137-0-7 {
		ip daddr 203.0.113.9 accept
		reject with icmp admin-prohibited
		reject with icmp admin-prohibited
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
=== GENTOO #41 LIVE BARE-METAL NETVM PROOF COMPLETE ===
```

Raw log: __RAW_BASE__/e2e-live-gentoo-netvm.log
</details>
