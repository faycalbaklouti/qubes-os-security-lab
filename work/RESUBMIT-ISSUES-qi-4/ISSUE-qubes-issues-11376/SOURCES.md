# Source lines behind the permalinks in body.md (QubesOS/qubes-issues#11376)

## qubes-core-agent-linux at 573c5c057134b6966c2d507e671d7f55dfbd5e1b: network/qubes-setup-dnat-to-ns lines 100,154

```
   100	        # Delete the chain so that if the chain already exists, it will be removed.
   101	        # The removal of the old chain and addition of the new one happen as a single
   102	        # atomic operation, so there is no period where neither chain is present or
   103	        # where both are present.
   104	        'delete chain ip qubes dnat-dns',
   105	    ]
   106	    rules = [
   107	        'table ip qubes {',
   108	        'chain dnat-dns {',
   109	        'type nat hook prerouting priority dstnat; policy accept;',
   110	    ]
   111	    dns_resolved = get_dns_resolved()
   112	    if not dns_resolved:
   113	        # User has no IPv4 DNS set in sys-net. Maybe IPv6 only environment.
   114	        # Or maybe user wants to enforce DNS-Over-HTTPS.
   115	        # Drop IPv4 DNS requests to qubesdb_dns addresses.
   116	        for vm_nameserver in qubesdb_dns:
   117	            vm_ns_ = str(vm_nameserver)
   118	            rules += [
   119	                f"ip daddr {vm_ns_} udp dport 53 drop",
   120	                f"ip daddr {vm_ns_} tcp dport 53 drop",
   121	            ]
   122	    else:
   123	        for vm_nameserver, dest in zip(qubesdb_dns, cycle(dns_resolved)):
   124	            vm_ns_ = str(vm_nameserver)
   125	            dns_ = str(dest)
   126	            rules += [
   127	                f"ip daddr {vm_ns_} udp dport 53 dnat to {dns_}",
   128	                f"ip daddr {vm_ns_} tcp dport 53 dnat to {dns_}",
   129	            ]
   130	    rules += ["}", "}"]
   131	
   132	    # check if new rules are the same as the old ones - if so, don't reload
   133	    # and return that info via exit code
   134	    try:
   135	        old_rules = subprocess.check_output(
   136	            ["nft", "list", "chain", "ip", "qubes", "dnat-dns"]).decode().splitlines()
   137	    except subprocess.CalledProcessError:
   138	        old_rules = []
   139	    old_rules = [line.strip() for line in old_rules]
   140	
   141	    if old_rules == rules:
   142	        sys.exit(100)
   143	
   144	    if os.path.exists('/run/qubes-service/qubes-firewall'):
   145	        subprocess.call(["systemctl",
   146	                         "--no-block",
   147	                         "try-reload-or-restart",
   148	                         "qubes-firewall.service"
   149	        ])
   150	
   151	    os.execvp("nft", ("nft", "--", "\n".join(preamble + rules)))
   152	
   153	if __name__ == '__main__':
   154	    install_firewall_rules(get_dns_resolved())
```

conntrack in the whole file: 0 matches
