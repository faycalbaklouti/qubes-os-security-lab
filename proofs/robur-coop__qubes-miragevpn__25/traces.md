<details><summary>Environment and versions</summary>

```text
date_utc: 2026-12-12T10:04:30Z
pr: robur-coop/qubes-miragevpn#25
base_sha: 102878042f24c46479b418c4f2f0127b1fe9524d
head_sha: f9fcab55ba44ec763a3b70de390ea266c4ad5835
dom0_uname: 6.18.64-1.qubes.fc41.x86_64
xen_major              : 4
xen_minor              : 19
xen_extra              : .6
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-hypervisor-4.19.6-7.fc41.x86_64
OpenVPN server gateway IP for miragevpn: 10.137.0.65
openvpn-2.7.10-1.fc44.x86_64
package openssl is not installed
python3-3.14.10-2.fc44.x86_64
```

</details>

<details><summary>Before: main 10287804 (qubes-miragevpn.xen 6277142f...)</summary>

```text
================ PASS: base (e2e-l6-vpn-base) 2026-12-12T10:11:01Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-l6-vpn-base/vmlinuz",
6277142f106f139db020dc085b59a979bc521ca051c10555b0e161ad618bd2af  /var/lib/qubes/vm-kernels/e2e-l6-vpn-base/vmlinuz
1_ping_56B: rc=0 3 packets transmitted, 3 received, 0% packet loss, time 2040ms
2_udp_small_echo: OK(b'ECHO:hello-vpn')
3_dns_over_vpn: OK(len=42 ip=10.99.0.1)
4_tcp_http_over_vpn: OK('VPN_HTTP_OK!')
5_udp_2500B_fragmented_reply: 0/3 intact (expected_sha=43ea62bb23bd61ba)
5_udp_3500B_fragmented_reply: 0/3 intact (expected_sha=a68ff9d803a79ee9)
--- srv-tun0.txt (UDP 9999 & fragments) ---
1797070302.500 tun0 10.8.0.2 -> 10.99.0.1 ip_id=0x2d1f tot=37 UDP 34772->9999 ulen=17 mf=0
1797070302.500 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x4dd3 tot=42 UDP 9999->34772 ulen=22 mf=0
1797070302.503 tun0 10.8.0.2 -> 10.99.0.1 ip_id=0x2d21 tot=36 UDP 45183->9999 ulen=16 mf=0
1797070302.503 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x4dd6 tot=1500 UDP 9999->45183 ulen=2508 mf=1
1797070302.503 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x4dd6 tot=1048 proto=17 FRAG(off=1480,mf=0,len=1028)
1797070305.006 tun0 10.8.0.2 -> 10.99.0.1 ip_id=0x306a tot=36 UDP 13006->9999 ulen=16 mf=0
1797070305.006 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x531e tot=1500 UDP 9999->13006 ulen=2508 mf=1
1797070305.006 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x531e tot=1048 proto=17 FRAG(off=1480,mf=0,len=1028)
1797070307.507 tun0 10.8.0.2 -> 10.99.0.1 ip_id=0x3503 tot=36 UDP 478->9999 ulen=16 mf=0
1797070307.508 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x5a5f tot=1500 UDP 9999->478 ulen=2508 mf=1
1797070307.508 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x5a5f tot=1048 proto=17 FRAG(off=1480,mf=0,len=1028)
1797070310.010 tun0 10.8.0.2 -> 10.99.0.1 ip_id=0x3dc0 tot=36 UDP 59986->9999 ulen=16 mf=0
1797070310.010 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x61bd tot=1500 UDP 9999->59986 ulen=3508 mf=1
1797070310.010 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x61bd tot=1500 proto=17 FRAG(off=1480,mf=1,len=1480)
1797070310.010 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x61bd tot=568 proto=17 FRAG(off=2960,mf=0,len=548)
1797070312.513 tun0 10.8.0.2 -> 10.99.0.1 ip_id=0x43a2 tot=36 UDP 24482->9999 ulen=16 mf=0
1797070312.513 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x62ce tot=1500 UDP 9999->24482 ulen=3508 mf=1
1797070312.513 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x62ce tot=1500 proto=17 FRAG(off=1480,mf=1,len=1480)
1797070312.513 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x62ce tot=568 proto=17 FRAG(off=2960,mf=0,len=548)
1797070315.016 tun0 10.8.0.2 -> 10.99.0.1 ip_id=0x4a67 tot=36 UDP 63612->9999 ulen=16 mf=0
1797070315.016 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x641c tot=1500 UDP 9999->63612 ulen=3508 mf=1
1797070315.016 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x641c tot=1500 proto=17 FRAG(off=1480,mf=1,len=1480)
1797070315.016 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x641c tot=568 proto=17 FRAG(off=2960,mf=0,len=548)
--- client-eth0.txt (UDP 9999 & fragments) ---
1797070302.369 eth0 10.137.0.67 -> 10.99.0.1 ip_id=0x2d1f tot=37 UDP 57661->9999 ulen=17 mf=0
1797070302.369 eth0 10.99.0.1 -> 10.137.0.67 ip_id=0x0000 tot=42 UDP 9999->57661 ulen=22 mf=0
1797070302.372 eth0 10.137.0.67 -> 10.99.0.1 ip_id=0x2d21 tot=36 UDP 49661->9999 ulen=16 mf=0
1797070304.875 eth0 10.137.0.67 -> 10.99.0.1 ip_id=0x306a tot=36 UDP 53424->9999 ulen=16 mf=0
1797070307.376 eth0 10.137.0.67 -> 10.99.0.1 ip_id=0x3503 tot=36 UDP 56770->9999 ulen=16 mf=0
1797070309.879 eth0 10.137.0.67 -> 10.99.0.1 ip_id=0x3dc0 tot=36 UDP 54994->9999 ulen=16 mf=0
1797070312.381 eth0 10.137.0.67 -> 10.99.0.1 ip_id=0x43a2 tot=36 UDP 33943->9999 ulen=16 mf=0
1797070314.884 eth0 10.137.0.67 -> 10.99.0.1 ip_id=0x4a67 tot=36 UDP 40892->9999 ulen=16 mf=0
```

</details>

<details><summary>After: PR head f9fcab55 (qubes-miragevpn.xen d984370d...) + normal-use regression</summary>

```text
================ PASS: head (e2e-l6-vpn-head) 2026-12-12T10:12:03Z ================
                "kernel": "/var/lib/qubes/vm-kernels/e2e-l6-vpn-head/vmlinuz",
d984370d5068cfbaa429623cfe9aa879496111193a35fc669c73df17d35aebfb  /var/lib/qubes/vm-kernels/e2e-l6-vpn-head/vmlinuz
1_ping_56B: rc=0 3 packets transmitted, 3 received, 0% packet loss, time 2036ms
2_udp_small_echo: OK(b'ECHO:hello-vpn')
3_dns_over_vpn: OK(len=42 ip=10.99.0.1)
4_tcp_http_over_vpn: OK('VPN_HTTP_OK!')
5_udp_2500B_fragmented_reply: 3/3 intact (expected_sha=43ea62bb23bd61ba)
5_udp_3500B_fragmented_reply: 3/3 intact (expected_sha=a68ff9d803a79ee9)
--- srv-tun0.txt (UDP 9999 & fragments) ---
1797070360.763 tun0 10.8.0.2 -> 10.99.0.1 ip_id=0xd9c6 tot=37 UDP 53716->9999 ulen=17 mf=0
1797070360.763 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x9b95 tot=42 UDP 9999->53716 ulen=22 mf=0
1797070360.765 tun0 10.8.0.2 -> 10.99.0.1 ip_id=0xd9c7 tot=36 UDP 46423->9999 ulen=16 mf=0
1797070360.765 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x9b97 tot=1500 UDP 9999->46423 ulen=2508 mf=1
1797070360.765 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x9b97 tot=1048 proto=17 FRAG(off=1480,mf=0,len=1028)
1797070360.766 tun0 10.8.0.2 -> 10.99.0.1 ip_id=0xd9c8 tot=36 UDP 57221->9999 ulen=16 mf=0
1797070360.766 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x9b98 tot=1500 UDP 9999->57221 ulen=2508 mf=1
1797070360.766 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x9b98 tot=1048 proto=17 FRAG(off=1480,mf=0,len=1028)
1797070360.766 tun0 10.8.0.2 -> 10.99.0.1 ip_id=0xd9c9 tot=36 UDP 1366->9999 ulen=16 mf=0
1797070360.766 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x9b99 tot=1500 UDP 9999->1366 ulen=2508 mf=1
1797070360.767 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x9b99 tot=1048 proto=17 FRAG(off=1480,mf=0,len=1028)
1797070360.767 tun0 10.8.0.2 -> 10.99.0.1 ip_id=0xd9ca tot=36 UDP 50538->9999 ulen=16 mf=0
1797070360.767 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x9b9a tot=1500 UDP 9999->50538 ulen=3508 mf=1
1797070360.767 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x9b9a tot=1500 proto=17 FRAG(off=1480,mf=1,len=1480)
1797070360.767 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x9b9a tot=568 proto=17 FRAG(off=2960,mf=0,len=548)
1797070360.767 tun0 10.8.0.2 -> 10.99.0.1 ip_id=0xd9cb tot=36 UDP 50753->9999 ulen=16 mf=0
1797070360.767 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x9b9b tot=1500 UDP 9999->50753 ulen=3508 mf=1
1797070360.767 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x9b9b tot=1500 proto=17 FRAG(off=1480,mf=1,len=1480)
1797070360.767 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x9b9b tot=568 proto=17 FRAG(off=2960,mf=0,len=548)
1797070360.768 tun0 10.8.0.2 -> 10.99.0.1 ip_id=0xd9cc tot=36 UDP 55766->9999 ulen=16 mf=0
1797070360.768 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x9b9c tot=1500 UDP 9999->55766 ulen=3508 mf=1
1797070360.768 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x9b9c tot=1500 proto=17 FRAG(off=1480,mf=1,len=1480)
1797070360.768 tun0 10.99.0.1 -> 10.8.0.2 ip_id=0x9b9c tot=568 proto=17 FRAG(off=2960,mf=0,len=548)
--- client-eth0.txt (UDP 9999 & fragments) ---
1797070360.722 eth0 10.137.0.67 -> 10.99.0.1 ip_id=0xd9c6 tot=37 UDP 48244->9999 ulen=17 mf=0
1797070360.722 eth0 10.99.0.1 -> 10.137.0.67 ip_id=0x0000 tot=42 UDP 9999->48244 ulen=22 mf=0
1797070360.724 eth0 10.137.0.67 -> 10.99.0.1 ip_id=0xd9c7 tot=36 UDP 55815->9999 ulen=16 mf=0
1797070360.725 eth0 10.99.0.1 -> 10.137.0.67 ip_id=0x57e9 tot=1500 UDP 9999->55815 ulen=2508 mf=1
1797070360.725 eth0 10.99.0.1 -> 10.137.0.67 ip_id=0x57e9 tot=1048 proto=17 FRAG(off=1480,mf=0,len=1028)
1797070360.725 eth0 10.137.0.67 -> 10.99.0.1 ip_id=0xd9c8 tot=36 UDP 58774->9999 ulen=16 mf=0
1797070360.726 eth0 10.99.0.1 -> 10.137.0.67 ip_id=0x4fde tot=1500 UDP 9999->58774 ulen=2508 mf=1
1797070360.726 eth0 10.99.0.1 -> 10.137.0.67 ip_id=0x4fde tot=1048 proto=17 FRAG(off=1480,mf=0,len=1028)
1797070360.726 eth0 10.137.0.67 -> 10.99.0.1 ip_id=0xd9c9 tot=36 UDP 36803->9999 ulen=16 mf=0
1797070360.726 eth0 10.99.0.1 -> 10.137.0.67 ip_id=0xbc1d tot=1500 UDP 9999->36803 ulen=2508 mf=1
1797070360.726 eth0 10.99.0.1 -> 10.137.0.67 ip_id=0xbc1d tot=1048 proto=17 FRAG(off=1480,mf=0,len=1028)
1797070360.726 eth0 10.137.0.67 -> 10.99.0.1 ip_id=0xd9ca tot=36 UDP 34366->9999 ulen=16 mf=0
1797070360.727 eth0 10.99.0.1 -> 10.137.0.67 ip_id=0x0df0 tot=1500 UDP 9999->34366 ulen=3508 mf=1
1797070360.727 eth0 10.99.0.1 -> 10.137.0.67 ip_id=0x0df0 tot=1500 proto=17 FRAG(off=1480,mf=1,len=1480)
1797070360.727 eth0 10.99.0.1 -> 10.137.0.67 ip_id=0x0df0 tot=568 proto=17 FRAG(off=2960,mf=0,len=548)
1797070360.727 eth0 10.137.0.67 -> 10.99.0.1 ip_id=0xd9cb tot=36 UDP 47628->9999 ulen=16 mf=0
1797070360.727 eth0 10.99.0.1 -> 10.137.0.67 ip_id=0x7b6a tot=1500 UDP 9999->47628 ulen=3508 mf=1
1797070360.727 eth0 10.99.0.1 -> 10.137.0.67 ip_id=0x7b6a tot=1500 proto=17 FRAG(off=1480,mf=1,len=1480)
1797070360.727 eth0 10.99.0.1 -> 10.137.0.67 ip_id=0x7b6a tot=568 proto=17 FRAG(off=2960,mf=0,len=548)
1797070360.727 eth0 10.137.0.67 -> 10.99.0.1 ip_id=0xd9cc tot=36 UDP 57903->9999 ulen=16 mf=0
1797070360.728 eth0 10.99.0.1 -> 10.137.0.67 ip_id=0x2728 tot=1500 UDP 9999->57903 ulen=3508 mf=1
1797070360.728 eth0 10.99.0.1 -> 10.137.0.67 ip_id=0x2728 tot=1500 proto=17 FRAG(off=1480,mf=1,len=1480)
1797070360.728 eth0 10.99.0.1 -> 10.137.0.67 ip_id=0x2728 tot=568 proto=17 FRAG(off=2960,mf=0,len=548)
```

</details>

<details><summary>Reproducible Docker build and CI hash check</summary>

```text
binary gcc: found in /usr/bin
binary ocamlopt: found in /tmp/myswitch/bin
checking compilation with  -I/tmp/orb-build/_build/default/duniverse/Zarith/../../../install/default/lib/gmp/: working
include caml/mlvalues.h: found
library dynlink.cmxa: found
binary ocamlfind: found in /tmp/myswitch/bin
OCaml's word size is 64
package gmp: found
OCaml supports -bin-annot to produce documentation

detected configuration:

  native-code:          yes
  dynamic linking:      yes
  defines:              -DHAS_GMP 
  includes:             -I/tmp/myswitch/lib/ocaml -I/tmp/orb-build/_build/default/duniverse/Zarith/../../../install/default/lib/gmp/ 
  libraries:             -lgmp 
  linker options:       -L/tmp/orb-build/_build/default/duniverse/Zarith/../../../install/default/lib/gmp/
  C options:            -I/tmp/orb-build/_build/default/duniverse/Zarith/../../../install/default/lib/gmp/
  installation path:    /tmp/myswitch/lib
  installation method   findlib

configuration successful!
now type "make" to build
then type "make install" or "sudo make install" to install
extract-from-certdata: [WARNING] Untrusted certificate "Explicitly Distrust DigiNotar Root CA" (serial 02100fffffffffffffffffffffffffffffff)
/usr/bin/ld: warning: /tmp/myswitch/bin/../lib/x86_64-solo5-none-static/solo5_xen.o: requires executable stack (because the .note.GNU-stack section is executable)
Your unikernel binary is now ready in ./dist/qubes-miragevpn
Execute the binary using solo5-hvt, solo5-spt, xl, ...
6277142f106f139db020dc085b59a979bc521ca051c10555b0e161ad618bd2af  /srv/e2e/L6-miragevpn/kernels/miragevpn-base.xen

---
binary gcc: found in /usr/bin
binary ocamlopt: found in /tmp/myswitch/bin
checking compilation with  -I/tmp/orb-build/_build/default/duniverse/Zarith/../../../install/default/lib/gmp/: working
include caml/mlvalues.h: found
library dynlink.cmxa: found
binary ocamlfind: found in /tmp/myswitch/bin
OCaml's word size is 64
package gmp: found
OCaml supports -bin-annot to produce documentation

detected configuration:

  native-code:          yes
  dynamic linking:      yes
  defines:              -DHAS_GMP 
  includes:             -I/tmp/myswitch/lib/ocaml -I/tmp/orb-build/_build/default/duniverse/Zarith/../../../install/default/lib/gmp/ 
  libraries:             -lgmp 
  linker options:       -L/tmp/orb-build/_build/default/duniverse/Zarith/../../../install/default/lib/gmp/
  C options:            -I/tmp/orb-build/_build/default/duniverse/Zarith/../../../install/default/lib/gmp/
  installation path:    /tmp/myswitch/lib
  installation method   findlib

configuration successful!
now type "make" to build
then type "make install" or "sudo make install" to install
extract-from-certdata: [WARNING] Untrusted certificate "Explicitly Distrust DigiNotar Root CA" (serial 02100fffffffffffffffffffffffffffffff)
/usr/bin/ld: warning: /tmp/myswitch/bin/../lib/x86_64-solo5-none-static/solo5_xen.o: requires executable stack (because the .note.GNU-stack section is executable)
Your unikernel binary is now ready in ./dist/qubes-miragevpn
Execute the binary using solo5-hvt, solo5-spt, xl, ...
CI_CHECK: SHA256 MATCHES
```

</details>
