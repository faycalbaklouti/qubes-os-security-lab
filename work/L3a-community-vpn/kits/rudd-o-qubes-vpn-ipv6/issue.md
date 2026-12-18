Title: Client IPv6 traffic bypasses the VPN when IPv6 is enabled on the VPN qube

If IPv6 is enabled on the qube running qubes-vpn, IPv6 traffic from the client qubes goes out `eth0` unencrypted. This happens before the VPN connects, while it is up, and after it drops. Only IPv4 is caught by the table-78 blackhole.

`qubes-vpn-forwarding on` marks traffic from `vif+` with `iptables -t mangle` and adds `ip rule fwmark 0x78 table 78`. There's no IPv6 equivalent, so client IPv6 packets use the main routing table. IPv6 is off by default in Qubes, so this only affects qubes where `qvm-features <vpn-qube> ipv6 1` is set.

To reproduce, on the VPN qube with IPv6 enabled and qubes-vpn running (connected or not):

```
sudo tcpdump -ni eth0 ip6 dst 2001:4860:4860::8888   # on the VPN qube
ping -6 2001:4860:4860::8888              # on a client qube
```

The echo requests show up on `eth0` in cleartext.

I reproduced this in a network-namespace model of a Qubes 4.3 ProxyVM. The model runs the stock Qubes nft rules and this repo's `qubes-vpn-forwarding` and `qubes-vpn-interface-control` at `843fe1f`. In each of the three states (before the tunnel, tunnel up, tunnel down), 6 of 6 client IPv6 test packets left `eth0` in cleartext, and 0 IPv4 packets did. I didn't test it on a real Qubes VPN qube.

This change fixed it in the same setup. With it, 0 packets left in all three states, and IPv4 still went through the tunnel. It also works when IPv6 is disabled.

```diff
--- a/src/usr/sbin/qubes-vpn-forwarding.in
+++ b/src/usr/sbin/qubes-vpn-forwarding.in
@@ -8,6 +8,10 @@ if [ "$1" == "on" ] ; then
     @SBINDIR@/ip route add table 78 blackhole default metric 1000
     @SBINDIR@/ip rule add fwmark 0x78 table 78
     @SBINDIR@/iptables -t mangle -A PREROUTING -j MARK --set-mark 0x78 -i vif+
+    # The tunnel only carries IPv4, so IPv6 from client VMs is always dropped.
+    @SBINDIR@/ip -6 route add table 78 blackhole default metric 1000
+    @SBINDIR@/ip -6 rule add fwmark 0x78 table 78
+    @SBINDIR@/ip6tables -t mangle -A PREROUTING -j MARK --set-mark 0x78 -i vif+
     @SBINDIR@/iptables -t nat -L QUBES-VPN >& /dev/null || {
         @SBINDIR@/iptables -t nat -N QUBES-VPN
     }
@@ -18,6 +22,9 @@ elif [ "$1" == "off" ] ; then
     @SBINDIR@/iptables -t mangle -F PREROUTING
     @SBINDIR@/ip rule del fwmark 0x78
     @SBINDIR@/ip route flush table 78
+    @SBINDIR@/ip6tables -t mangle -F PREROUTING
+    @SBINDIR@/ip -6 rule del fwmark 0x78
+    @SBINDIR@/ip -6 route flush table 78
```

As a workaround until then, keep IPv6 disabled on the VPN qube (`qvm-features --unset <vpn-qube> ipv6`, then restart it).

Written with AI assistance.
