### Qubes OS release

R4.3 (qubes-manager 4.3.25-1)

### Brief summary

Qube Settings starts a new "Allow full access" period when you click OK after Apply, even if the first period has already ended. So the net qube applies a new allow-all rule that lasts N minutes from that click. It isn't a security issue, since it takes the user's own second click in Qube Settings.

### Steps to reproduce

1. Take a running qube with a net qube, and on the Firewall rules tab of its settings choose "Limit outgoing connections to ..." with at least one rule (`work-test` below).
2. In dom0, run `qubes-vm-settings --tab firewall work-test`.
3. Tick "Allow full access for", set 1 min and click Apply. `qvm-firewall work-test list` now lists an extra accept rule with time left in the EXPIRE column.
4. Leave the window open for more than a minute. The extra rule is gone from the list.
5. Click OK and list the rules again.

### Expected behavior

No new rule after OK, because nothing changed since Apply.

### Actual behavior

After OK, the list has a new temporary accept rule with `+53s` left, and the net qube applies it again. Reopened Qube Settings shows "Allow full access" ticked with ["0 min"](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fd0959715f83237f18e7fee24bd16f20c56a1c2c/proofs/QubesOS__qubes-manager__fw-apply-ok/screen/s5-reopened.png).

```
$ qvm-firewall work-test list          # 11:09:01, window still open
NO  ACTION  HOST           PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  192.0.2.10/32  -         -        -               -          -       -
1   accept  -              -         -        dns             -          -       -
2   accept  -              icmp      -        -               -          -       -
3   drop    -              -         -        -               -          -       -

$ qvm-firewall work-test list          # 11:09:08, after OK
NO  ACTION  HOST           PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  192.0.2.10/32  -         -        -               -          -       -
1   accept  -              -         -        -               -          +53s    -
2   accept  -              -         -        dns             -          -       -
3   accept  -              icmp      -        -               -          -       -
4   drop    -              -         -        -               -          -       -
```

### Additional information

`apply_rules()` decides whether to save by comparing with the firewall state it loaded when the window opened, and it doesn't update that state or clear `fw_changed` after saving ([firewall.py on main](https://github.com/QubesOS/qubes-manager/blob/55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b/qubesmanager/firewall.py#L396-L418)). So every later save in the same window writes the rules again, with a full-access rule that expires N minutes after that save. The main branch (55a87fe) has the same code, but I didn't test it live.

Related but different: #11319, where rules with `expire=` stay active in the net qube after a qubesd restart. Here the first rule expired normally, and the window saved a new one.

I tested it in dom0 on bare metal with the shipped package, with pointer clicks in the real window, a throwaway qube and a throwaway net qube. Test record with screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fd0959715f83237f18e7fee24bd16f20c56a1c2c/proofs/QubesOS__qubes-manager__fw-apply-ok/README.md

The whole screen during the run: Apply, the 75 s wait (shown 10x faster), then OK. The pointer, clicks and keys are drawn from the log of the run, because the screen grabs don't include the pointer. The window behind Qube Settings belongs to another test on the same machine.

https://github.com/user-attachments/assets/e475a0ac-d343-41ad-8ef2-2ae3ddd23c7c

<details><summary>Run log: qvm-firewall and the net qube chain at each step</summary>

```text
11:06:43 == versions
$ rpm -q qubes-manager python3-qubesadmin qubes-core-dom0 qubes-core-admin-client
qubes-manager-4.3.25-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
$ rpm -V qubes-manager
11:06:43 rpm -V rc=0 (empty output = files match the package)
11:06:43 == setup: throwaway netvm test-netvm and qube work-test
$ qvm-start test-netvm
$ qvm-start work-test
$ qvm-prefs work-test netvm
test-netvm
$ qvm-prefs work-test ip
10.137.0.11
11:07:24 == step 1: firewall limited
$ qvm-firewall work-test list
NO  ACTION  HOST           PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  192.0.2.10/32  -         -        -               -          -       -
1   accept  -              -         -        dns             -          -       -
2   accept  -              icmp      -        -               -          -       -
3   drop    -              -         -        -               -          -       -
11:07:24 in test-netvm (as root): nft list table ip qubes-firewall   # before
table ip qubes-firewall {
	set dns-addr {
		type ipv4_addr
	}

	chain qubes-forward {
		ip saddr 10.137.0.11 jump qbs-10-137-0-11
	}

	chain forward {
		type filter hook forward priority filter; policy drop;
		ct state established,related accept
		iifname != "vif*" accept
		jump qubes-forward
	}

	chain prerouting {
		type filter hook prerouting priority raw; policy accept;
		iifname != "vif*" ip saddr 10.137.0.11 drop
	}

	chain postrouting {
		type filter hook postrouting priority raw; policy accept;
		oifname != "vif*" ip daddr 10.137.0.11 drop
	}

	chain qbs-10-137-0-11 {
		ip daddr 192.0.2.10 accept
		ip daddr @dns-addr tcp dport 53 accept
		ip daddr @dns-addr udp dport 53 accept
		ip protocol icmp accept
		reject with icmp admin-prohibited
		reject with icmp admin-prohibited
	}
}
11:07:25 == step 2: open Qube Settings, tick 'Allow full access for', 1 min, Apply
$ date -u +%T
11:07:47
$ qvm-firewall work-test list
NO  ACTION  HOST           PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  192.0.2.10/32  -         -        -               -          -       -
1   accept  -              -         -        -               -          +55s    -
2   accept  -              -         -        dns             -          -       -
3   accept  -              icmp      -        -               -          -       -
4   drop    -              -         -        -               -          -       -
11:07:48 in test-netvm (as root): nft list table ip qubes-firewall   # after Apply
table ip qubes-firewall {
	set dns-addr {
		type ipv4_addr
	}

	chain qubes-forward {
		ip saddr 10.137.0.11 jump qbs-10-137-0-11
	}

	chain forward {
		type filter hook forward priority filter; policy drop;
		ct state established,related accept
		iifname != "vif*" accept
		jump qubes-forward
	}

	chain prerouting {
		type filter hook prerouting priority raw; policy accept;
		iifname != "vif*" ip saddr 10.137.0.11 drop
	}

	chain postrouting {
		type filter hook postrouting priority raw; policy accept;
		oifname != "vif*" ip daddr 10.137.0.11 drop
	}

	chain qbs-10-137-0-11 {
		ip daddr 192.0.2.10 accept
		accept
		ip daddr @dns-addr tcp dport 53 accept
		ip daddr @dns-addr udp dport 53 accept
		ip protocol icmp accept
		reject with icmp admin-prohibited
		reject with icmp admin-prohibited
	}
}
11:07:49 == step 3: wait 75 s with the window open
$ date -u +%T
11:09:01
$ qvm-firewall work-test list
NO  ACTION  HOST           PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  192.0.2.10/32  -         -        -               -          -       -
1   accept  -              -         -        dns             -          -       -
2   accept  -              icmp      -        -               -          -       -
3   drop    -              -         -        -               -          -       -
11:09:01 in test-netvm (as root): nft list table ip qubes-firewall   # 75 s after Apply
table ip qubes-firewall {
	set dns-addr {
		type ipv4_addr
	}

	chain qubes-forward {
		ip saddr 10.137.0.11 jump qbs-10-137-0-11
	}

	chain forward {
		type filter hook forward priority filter; policy drop;
		ct state established,related accept
		iifname != "vif*" accept
		jump qubes-forward
	}

	chain prerouting {
		type filter hook prerouting priority raw; policy accept;
		iifname != "vif*" ip saddr 10.137.0.11 drop
	}

	chain postrouting {
		type filter hook postrouting priority raw; policy accept;
		oifname != "vif*" ip daddr 10.137.0.11 drop
	}

	chain qbs-10-137-0-11 {
		ip daddr 192.0.2.10 accept
		ip daddr @dns-addr tcp dport 53 accept
		ip daddr @dns-addr udp dport 53 accept
		ip protocol icmp accept
		reject with icmp admin-prohibited
		reject with icmp admin-prohibited
	}
}
11:09:02 == step 4: click OK
$ date -u +%T
11:09:08
$ qvm-firewall work-test list
NO  ACTION  HOST           PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  192.0.2.10/32  -         -        -               -          -       -
1   accept  -              -         -        -               -          +53s    -
2   accept  -              -         -        dns             -          -       -
3   accept  -              icmp      -        -               -          -       -
4   drop    -              -         -        -               -          -       -
$ qvm-firewall --raw work-test list
action=accept dst4=192.0.2.10/32
action=accept expire=1797073802
action=accept specialtarget=dns
action=accept proto=icmp
action=drop
11:09:08 in test-netvm (as root): nft list table ip qubes-firewall   # after OK
table ip qubes-firewall {
	set dns-addr {
		type ipv4_addr
	}

	chain qubes-forward {
		ip saddr 10.137.0.11 jump qbs-10-137-0-11
	}

	chain forward {
		type filter hook forward priority filter; policy drop;
		ct state established,related accept
		iifname != "vif*" accept
		jump qubes-forward
	}

	chain prerouting {
		type filter hook prerouting priority raw; policy accept;
		iifname != "vif*" ip saddr 10.137.0.11 drop
	}

	chain postrouting {
		type filter hook postrouting priority raw; policy accept;
		oifname != "vif*" ip daddr 10.137.0.11 drop
	}

	chain qbs-10-137-0-11 {
		ip daddr 192.0.2.10 accept
		accept
		ip daddr @dns-addr tcp dport 53 accept
		ip daddr @dns-addr udp dport 53 accept
		ip protocol icmp accept
		reject with icmp admin-prohibited
		reject with icmp admin-prohibited
	}
}
11:09:09 == reopen Qube Settings
11:09:22 == done
work-test removed
test-netvm removed
qubes-manager-4.3.25-1.fc41.noarch
rpm -V rc=0
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f118f900ca44ea6ae35e97edc32b8d2adf2e3c13/proofs/QubesOS__qubes-manager__fw-apply-ok/raw/run2-issue.log

</details>

Models used: finding by unknown, verification by unknown, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
