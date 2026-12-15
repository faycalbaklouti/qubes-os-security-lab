# Source excerpts for the round 5 review (not published)

The pages cite the project's source at the drop 2 commit `7824c4da4eaa4ec72137f46003bce1b0fcde88e0` for two claims that the logs show only in part. These excerpts are `git show` output from a clone of https://github.com/Nio692001/qubes-bsd-guests, with line numbers added.

## 1. The drop 2 network setup script drops inbound IPv6 when dom0 gives no IPv6 address

Cited on the drop 2 page (row 3 and the list of source changes), the SSH page (drop 2 section) and the audit notes (drop 2 row 3). The logs show that rc.local line 11 starts this script in every qube (drop2-02-image-check.log lines 240-241) and that at drop 2 it is a new 176-line file at the agent package path (drop2-03-source-check.log lines 106-111). The 31-line drop 1 copy at `openbsd/agent/base/qubes-setup-network` is shown below from git; the logs do not show it, so the pages call the script rewritten on the strength of the source.

Permalinks: https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/usr/local/sbin/qubes-setup-network#L53-L71 and #L145-L154

`openbsd/agent/qubes-vm-agent/files/usr/local/sbin/qubes-setup-network` at `openbsd-drop2`:

```text
   1  #!/bin/sh
   2  # qubes-setup-network v9: the client part of Qubes' setup-ip for OpenBSD. Sets the uplink xnf0 from
  53  ra6_pf() {	# v4: stock /etc/pf.conf plus IPv6-in rules for xnf0 while it takes RAs; prints nothing, 0 if loaded
  54  	# v9 (release review finding 1, "ra6_pf ruleset race"): in a net qube qubes-xnb-net owns pf (default block, NAT,
  55  	# antispoof, the clients' anchors and firewall rules; its ruleset passes ICMPv6 and RAs in on the uplink). Before v9 an
  56  	# uplink re-attach ran this after xnb-net and replaced that ruleset with stock /etc/pf.conf + these rules, and xnb-net
  57  	# did not load its own again: the clients were forwarded with no firewall until it next restarted. Now, while xnb-net's
  58  	# ruleset exists, pf is not touched at all (no window); elsewhere the one "pfctl -f" below swaps the whole ruleset
  59  	# atomically and each run loads the same text, so a re-attach ends with the boot ruleset.
  60  	[ -s "${QUBES_XNB_PF:-/var/run/qubes-pf.conf}" ] && { logger -t qubes-setup-network "$IF: pf left to qubes-xnb-net (net qube ruleset kept)"; return 0; }
  61  	R6=${QUBES_RA6_PF:-/var/run/qubes-ra6-pf.conf}
  62  	{ cat /etc/pf.conf 2>/dev/null || echo pass
  63  	  echo "# qubes-setup-network v4: $IF takes router advertisements"
  64  	  echo "block drop in on $IF inet6"
  65  	  echo "pass in on $IF inet6 proto icmp6 icmp6-type { neighbrsol, neighbradv }"
  66  	  echo "pass in on $IF inet6 proto icmp6 from fe80::/10 icmp6-type routeradv"
  67  	  echo "pass in on $IF inet6 proto icmp6 icmp6-type { echorep, unreach, toobig, timex, paramprob }"
  68  	} > $R6
  69  	pfctl -q -f $R6 || return 1
  70  	pfctl -s info 2>/dev/null | grep -q "Status: Enabled" || pfctl -q -e
  71  }
 141  # IPv6 (v2)
 142  ip6=$(q /qubes-ip6); gw6=$(q /qubes-gateway6)
 143  echo "$ip6" | grep -Eqx '[0-9a-fA-F:]{2,39}' || ip6=""
 144  echo "$gw6" | grep -Eqx '[0-9a-fA-F:]{2,39}' || gw6=""
 145  if [ -z "$ip6" ]; then
 146  	# no Qubes IPv6: take router advertisements (slaacd), as a Linux client (v4: pf first, then the routes)
 147  	if ra6_pf; then
 148  		ifconfig "$IF" inet6 autoconf > /dev/null 2>&1
 149  		pgrep -xq slaacd || /usr/sbin/slaacd > /dev/null 2>&1
 150  		( trap - EXIT; ra6_routes ) &
 151  	else
 152  		ifconfig "$IF" inet6 -autoconf > /dev/null 2>&1
 153  		logger -t qubes-setup-network "IPv6 pf rules did not load: router advertisements stay off on $IF"
 154  	fi
 155  else
 156  	ifconfig "$IF" inet6 -autoconf > /dev/null 2>&1
 157  	for a in $(ifconfig "$IF" | awk '$1 == "inet6" && $2 !~ /^fe80/ { print $2 }'); do
 158  		[ "$a" = "$ip6" ] || ifconfig "$IF" inet6 "$a" delete
```

For comparison, the drop 1 source file `openbsd/agent/base/qubes-setup-network` at `openbsd-drop1` (the image copy differs only in the helper path, image-hygiene log second-run-02-source-against-image.log):

```text
   1  #!/bin/sh
   2  # qubes-setup-network (LAB): the client part of Qubes' setup-ip for OpenBSD. Sets the uplink xnf0 from
   3  # qubesdb: address, a host route and a permanent ARP entry for the gateway (the netvm side of a Qubes vif
   4  # is always FE-FF-FF-FF-FF-FF), the default route and /etc/resolv.conf. Honours the Qubes services
   5  # disable-default-route and disable-dns-server, as upstream. IPv4 only.
   6  PATH=/sbin:/usr/sbin:/bin:/usr/bin
   7  QDB=/root/qa/bin/qubesdb-read
   8  q() { $QDB "$1" 2>/dev/null; }
   9  IF=xnf0
  10  ifconfig "$IF" > /dev/null 2>&1 || { logger -t qubes-setup-network "no $IF: no netvm"; exit 0; }
  11  ip=""
  12  for i in $(jot 15); do ip=$(q /qubes-ip) && [ -n "$ip" ] && break; sleep 2; done
  13  [ -n "$ip" ] || { logger -t qubes-setup-network "no /qubes-ip"; exit 0; }
  14  gw=$(q /qubes-gateway); mask=$(q /qubes-netmask); [ -n "$mask" ] || mask=255.255.255.255
  15  for a in $(ifconfig "$IF" | awk '$1 == "inet" { print $2 }'); do ifconfig "$IF" inet "$a" delete; done
  16  ifconfig "$IF" inet "$ip" netmask "$mask" up
  17  if [ -n "$gw" ]; then
  18  	# the host route first, then the static ARP entry on it (arp -d would remove the route itself)
  19  	route -q delete -inet -host "$gw" > /dev/null 2>&1
  20  	route -q add -inet -host "$gw" -link -iface "$IF"
  21  	arp -s "$gw" fe:ff:ff:ff:ff:ff permanent
  22  	if [ "$(q /qubes-service/disable-default-route)" != 1 ]; then
  23  		route -q delete -inet default > /dev/null 2>&1
  24  		route -q add -inet default "$gw"
  25  	fi
  26  fi
  27  d1=$(q /qubes-primary-dns); d2=$(q /qubes-secondary-dns)
  28  if [ "$(q /qubes-service/disable-dns-server)" != 1 ] && [ -n "$d1$d2" ]; then
  29  	{ [ -n "$d1" ] && echo "nameserver $d1"; [ -n "$d2" ] && echo "nameserver $d2"; } > /etc/resolv.conf
  30  fi
  31  logger -t qubes-setup-network "$IF $ip/$mask gateway ${gw:-none} dns ${d1:-none} ${d2}"
```

## 2. The drop 2 user-calls setup: on by default, in app qubes only

Cited on the drop 2 page (row 5). The logs show lines 8 and 53 to 55 (drop2-02-image-check.log lines 225-229) and the release notes line "They are now on by default in app qubes (not in templates or network qubes)" (drop2-03-source-check.log line 191).

`openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-user-calls-setup` at `openbsd-drop2`:

```text
   1  #!/bin/sh
   2  # qubes-user-calls-setup (qubes-vm-agent, OpenBSD 0.1.6.13 draft, 2026-12-13): doas for user-level qrexec calls (GUI icons,
   3  # qvm-copy, qvm-open-in-vm) in BSD GUI app qubes only, never in a netvm (owner's yes 2026-12-12 22:21 PST). Base: the
   4  # user-level qrexec thread's qubes-user-calls-setup.in v1 (dfe50135), plus the gui-on check and the marker rule.
   5  # Run as root at boot once qubesdb answers, before the GUI session: qubes-late-start calls it first thing.
   6  #
   7  # Per-qube switch, set in dom0:  qvm-service QUBE qubes-user-doas on|off   (qubesdb /qubes-service/qubes-user-doas = 1|0)
   8  # 0.1.6.20: ON by default: an absent service counts as on; only an explicit off (0) turns it off
   9  #   ON only if all hold: the service is on; /qubes-netvm-gateway read exits 2 (exit 0 = a netvm, any other exit =
  10  #   role unknown: off); /qubes-vm-type is AppVM or DispVM (templates never); /qubes-gui-enabled is True (unreadable =
  11  #   off); doas is installed. Then the reference REF becomes the WHOLE doas.conf, root:wheel 0600: written to a temp file
  12  #   in the same directory, checked with doas -C, then moved over; never appended or merged.
  13  #   Otherwise OFF: removes the doas.conf only if it is ours; a foreign doas.conf is reported and left alone.
  40  /usr/bin/timeout 3 "$QDB" /name >/dev/null 2>&1 || off "qubesdb not answering"
  41  /usr/bin/timeout 3 "$QDB" /qubes-netvm-gateway >/dev/null 2>&1; r=$?
  42  case $r in
  43  	0) off "this qube provides network";;
  44  	2) ;;
  45  	*) off "netvm role unknown (qubesdb-read exit $r)";;
  46  esac
  47  t0=$(/usr/bin/timeout 3 "$QDB" /qubes-vm-type 2>/dev/null)
  48  case $t0 in AppVM|DispVM) ;; *) off "vm type ${t0:-unknown} (only AppVM/DispVM)";; esac
  49  g=$(/usr/bin/timeout 3 "$QDB" /qubes-gui-enabled 2>/dev/null)
  50  [ "$g" = True ] || off "gui not on (/qubes-gui-enabled ${g:-unreadable})"
  51  v=$(/usr/bin/timeout 3 "$QDB" /qubes-service/qubes-user-doas 2>/dev/null); r=$?
  52  case $r:$v in
  53  	0:1|2:*) ;;
  54  	0:0) off "service qubes-user-doas off";;
  55  	*) off "service qubes-user-doas unreadable (qubesdb-read exit $r)";;
  56  esac
```
