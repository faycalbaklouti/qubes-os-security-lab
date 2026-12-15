# Source lines behind the permalinks in body.md (QubesOS/qubes-issues#11375)

## qubes-core-agent-linux at 573c5c057134b6966c2d507e671d7f55dfbd5e1b: network/qubes-iptables lines 29,68

```
    29	start () {
    30	    ipt=$1
    31	    IPTABLES_DATA=$IPTABLES_DATA_DIR/qubes-${ipt}.nft
    32	    ipv6_enabled=
    33	    if qubesdb-read /qubes-ip6 >/dev/null 2>&1 || \
    34	        qubesdb-read /qubes-netvm-gateway6 >/dev/null 2>&1; then
    35	        ipv6_enabled=true
    36	    fi
    37	    # if IPv6 is disabled, load alternative rules file
    38	    if [ "$ipt" = "ip6tables" ] && [ -z "$ipv6_enabled" ]; then
    39	        IPTABLES_DATA=$IPTABLES_DATA_DIR/qubes-${ipt}-disabled.nft
    40	    fi
    41	    # Do not start if there is no config file.
    42	    [ ! -f "$IPTABLES_DATA" ] && return 6
    43	
    44	    echo -n "nft: Applying firewall rules: "
    45	
    46	    nft -f "$IPTABLES_DATA"
    47	    ret="$?"
    48	    if [ "$ret" -eq 0 ]; then
    49	        echo OK
    50	    else
    51	        echo FAIL; return 1
    52	    fi
    53	
    54	    return $ret
    55	}
    56	
    57	case "$1" in
    58	    start)
    59		start ipv4 && start ipv6
    60		RETVAL=$?
    61		;;
    62	    *)
    63		echo $"Usage: iptables start"
    64		RETVAL=2
    65		;;
    66	esac
    67	
    68	exit $RETVAL
```

## The commit that renamed the loop values

```
28b95535 2023-02-04 Demi Marie Obenour: Replace iptables with nftables
-    if [ "$ipt" = "ip6tables" ] && [ -n "$ipv6_enabled" ]; then
+    if [ "$ipt" = "ip6tables" ] && [ -z "$ipv6_enabled" ]; then
-	start iptables && start ip6tables
+	start ipv4 && start ipv6
```
