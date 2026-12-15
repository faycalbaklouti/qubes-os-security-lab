### Qubes OS release

Qubes OS 4.3.2 (qubes-manager 4.3.25-1)

### Brief summary

In Qube Settings, if you tick "Allow full access for N min" and click Apply, the next Apply or OK in the same window saves the firewall again and starts a new N-minute period from that click. This happens even after the first period has ended, so the qube stays unrestricted longer than the user set. It takes the user's own second click; nothing in a qube can trigger it.

### Steps to reproduce

1. Take a qube with a net qube, set to "Limit outgoing connections to ..." on the Firewall rules tab (`work-test` below).
2. Run `qubes-vm-settings --tab firewall work-test`. Tick "Allow full access for", set 1 min, click Apply. `qvm-firewall work-test list` now has an `accept` row with a time left (`+55s`) in the EXPIRE column.
3. Leave the window open for more than a minute. `qvm-firewall work-test list` no longer has that row.
4. Click OK and run `qvm-firewall work-test list` again.

### Expected behavior

No new rule after OK, because nothing changed since Apply.

### Actual behavior

A new `accept` row with `+53s` in the EXPIRE column is saved (`qvm-firewall --raw work-test list` shows `action=accept expire=...`). The net qube applies it: the qube's chain in `nft list table ip qubes-firewall` gets a plain `accept` again. Reopening Qube Settings shows "Allow full access" ticked with "0 min".

The rule list while the window was still open, after the first rule had expired, and right after OK:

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

Whole screen during the run: Apply, the 75 s wait (shown 10x faster), then OK. The pointer, the clicks and the keys are drawn from the run's own log, because the screen grabs don't include the pointer. The window behind Qube Settings belongs to another test on the same machine.

https://github.com/user-attachments/assets/e475a0ac-d343-41ad-8ef2-2ae3ddd23c7c

Qube Settings reopened after OK:

![Qube Settings reopened after OK: Allow full access ticked, 0 min](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/fd0959715f83237f18e7fee24bd16f20c56a1c2c/proofs/QubesOS__qubes-manager__fw-apply-ok/screen/s5-reopened.png)

### Additional information

After a successful save the firewall model keeps its "changed" flag, and Apply does not reload the Firewall rules tab. So the next save writes all rules again, with `expire` counted from the current time. `main` (55a87fe) has the same code; there I only checked it with a unit test.

Related but different: #11319 (`expire=` rules that stay active in the net qube after a `qubesd` restart). Here the first rule expired normally; the window saved a new one.

Tested in dom0 on bare metal with pointer clicks in the real window, a throwaway qube and a throwaway net qube. Full logs, screenshots and video: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fd0959715f83237f18e7fee24bd16f20c56a1c2c/proofs/QubesOS__qubes-manager__fw-apply-ok/README.md

The complete run log (setup, every click and capture, cleanup) is at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f118f900ca44ea6ae35e97edc32b8d2adf2e3c13/proofs/QubesOS__qubes-manager__fw-apply-ok/raw/run2-full-run.log. The per-step trace (verbatim; only lab host names removed):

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


Written with AI assistance.
