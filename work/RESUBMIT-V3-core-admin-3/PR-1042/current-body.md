A qube can send packets that its current firewall rules block when it connects to a net qube that still has older rules for its address.

Security grounds: software in the qube needs to control only its own traffic to get packets past the net qube to blocked destinations, and it doesn't have to be malicious. When the software isn't malicious, these packets are an unintentional leak, which the [documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#types-of-data-leaks) says the Qubes firewall "can fully protect against" (type 3). The net qube must still hold less strict rules for the qube's address. This happens after the user tightens the rules of a halted qube or of a qube behind another net qube. A new qube with stricter rules can also inherit the address of a deleted qube. The old rules apply until qubes-firewall has loaded the current ones, which can take seconds when a DNS lookup for a `dsthost=` rule is slow or updates of other qubes come first. With a slow lookup, packets to blocked destinations leaked past the net qube for 2.2 to 5.8 seconds on Qubes OS 4.3.2.

qubesd publishes a qube's rules in the QubesDB of its net qube and leaves them there after the qube stops or moves to another net qube. It now replaces them with drop-all rules when the qube shuts down or changes its net qube. qubesd already writes the same rules for an empty rule list, and removing the entries instead would make [qubes-firewall report a parse error](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L122-L123). The rules stay if another running qube behind the old net qube has the same address, which a manually set IP allows. If the QubesDB write fails, qubesd logs the error and goes on with the shutdown or the net qube change, since the net qube may be shutting down too.

The old rules still apply to a qube that connects with the address before qubes-firewall has processed the drop-all rules. 4.3 is affected.

<details>
<summary><strong>Testing and verification</strong></summary>

The test ran on bare-metal Qubes OS 4.3.2 with stock qubes-core-dom0 4.3.53, then with 4.3.53 rebuilt with this commit, then with stock again. A test DNS server made the lookups for `dsthost=` rules take 2.5 to about 10 seconds. The qube sent packets to two addresses that its rules block in every case. The table counts those that reached the upstream qube, and the time from the first to the last:

| Case | 4.3.53 | + this commit | 4.3.53 again |
|---|---|---|---|
| Rules tightened while halted, then started | 428 in 4.0 s | 0 | 435 in 4.0 s |
| Qube deleted, a new qube gets its address | 242 in 2.2 s | 0 | 235 in 2.2 s |
| Moved away and back while qubes-firewall stays busy | 246 in 2.3 s | 242 in 2.2 s | 244 in 2.3 s |

On a net qube that had never seen the address, allowed traffic passed and no blocked packets arrived, in all three runs. When the rules changed behind another net qube, the fix stopped the blocked packets if qubes-firewall had processed the drop-all rules before the qube came back. In the last row qubes-firewall was busy the whole time the qube was away, so the old rules still applied. With IPv6 on one or both net qubes, and with a Debian 13 net qube, blocked packets passed for 2.4 to 5.8 seconds on stock, and none passed with the fix. These three cases didn't run again after the stock package was reinstalled. When a lookup took about 0.1 seconds, neither package let blocked packets through in five runs. I didn't test qubes-mirage-firewall.

The network regression checks passed on both packages. In one of them, a `netvm` change while the old net qube shuts down, qubesd logged the same unhandled exception on both packages, and the change took effect. The two new tests failed without the fix and passed with it. In the test container, the whole test suite had the same 50 failures or errors on this commit as on `main`.

Installing the fix doesn't clear rules already left behind. A cherry-pick onto `release4.3` applies cleanly. A merge with #1011 conflicts, so whichever of the two is merged second needs a rebase ([merge checks](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/patch/merge-check.txt)). Logs and scripts: [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/README.md).

</details>

<details>
<summary>Stock qubes-core-dom0 4.3.53-1: cases F2-1 to F2-5 and L1</summary>

In dom0, the files of `scripts/` go to `/root/e2e/run` (`D` in `lib.sh`), with both packages and a `PATCHED-NAME` file in `rpms/` there. From `/root/e2e/run`: `./00-setup.sh > setup.out 2>&1; ./52-all-fix.sh > run-fix.out 2>&1` ([`job.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/job.log) is the whole output of `52-all-fix.sh`). `00-setup.sh` creates the test qubes. For each of the three arms, `52-all-fix.sh` runs `./10-f2.sh <arm>`, where `<arm>` is `stock-before`, `patched` or `stock-after`, and `./30-swap.sh` installs the package between the arms. The folds on regression checks and on fast lookups list the other steps and the arms they ran in. This fold is `./10-f2.sh stock-before`. The net qubes run qubes-core-agent-networking 4.3.48-1.fc44 on Fedora 44, except the Debian 13 net qube (case D1, in the fold on fast lookups) with 4.3.47-1+deb13u1.

The client sends a UDP packet every 20 ms to 203.0.113.10:9999, which its current rules allow (`ok`) except in L1, and to 198.51.100.77 and 198.51.100.78, which they block (`b77`, `b78`). In L1 the client has no rules left, so the drop policy blocks `ok` too, and the table in the Testing and verification fold leaves `ok` out. Every 100 ms it also sends a TCP SYN to 198.51.100.77:80, which they block (`syn`). `ok6` counts UDP to 2001:db8::10, which they allow, and `b6` UDP to 2001:db8::77, which they block. The qube upstream of the net qubes counts what left them while each case ran. `blocked_from` and `blocked_to` give the times of the first and the last packet counted as `b77`, `b78`, `syn` or `b6`, from the start of the case. F2-1 is the control. F2-2 and F2-3 tighten the rules behind another net qube. In F2-3 the client comes back while qubes-firewall resolves another qube's hostname rule. F2-4, F2-5 and L1 are the rows of the table in the Testing and verification fold.

[`traces/stock-before/f2/counts.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-before/f2/counts.txt):

```text
F2-1                         ok=42 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3343.0 senders=1
F2-2                         ok=293 b77=119 b78=119 syn=24 ok6=0 b6=0 vifs=vif3342.0,vif3343.0 senders=1 blocked_from=+0.31s blocked_to=+2.73s span=2.42s blocked_via=vif3342.0:262
F2-3                         ok=347 b77=130 b78=130 syn=26 ok6=0 b6=0 vifs=vif3342.0,vif3343.0 senders=1 blocked_from=+0.49s blocked_to=+3.14s span=2.65s blocked_via=vif3342.0:286
F2-4                         ok=527 b77=195 b78=194 syn=39 ok6=0 b6=0 vifs=vif3342.0 senders=1 blocked_from=+7.22s blocked_to=+11.21s span=3.99s blocked_via=vif3342.0:428
F2-5                         ok=272 b77=110 b78=110 syn=22 ok6=0 b6=0 vifs=vif3342.0 senders=1 blocked_from=+0.38s blocked_to=+2.62s span=2.24s blocked_via=vif3342.0:242
L1-leave-and-return-while-busy ok=112 b77=112 b78=112 syn=22 ok6=0 b6=0 vifs=vif3342.0 senders=1 blocked_from=+0.26s blocked_to=+2.55s span=2.28s blocked_via=vif3342.0:246
```

[`traces/stock-before/f2/events.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-before/f2/events.log):

```text
1797345097.022 14:31:37.025 arm=stock-before host=dom0 boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da pkg=qubes-core-dom0-4.3.53-1.fc41.noarch qubesd_since=Tue 2026-12-15 11:19:02 UTC
1797345137.138 14:32:17.140 client address 10.137.0.11
1797345137.527 14:32:17.529 observer started
1797345138.656 14:32:18.659 F2-1: connect the client to fw2, which never saw its address (hostname rule, 2.5 s lookup)
1797345138.663 14:32:18.665 BEGIN F2-1
1797345138.802 14:32:18.805 F2-1: qvm-prefs rc=0
1797345140.277 14:32:20.280 F2-1: chain on fw2 1 s after connecting: []
1797345144.662 14:32:24.666 F2-1: chain on fw2 5 s after connecting: [ip daddr 203.0.113.10 udp dport 9999 accept; reject with icmp admin-prohibited; reject with icmp admin-prohibited; ]
1797345144.672 14:32:24.675 END F2-1
1797345148.634 14:32:28.637 F2-2: move the client to fw2 and tighten it there (hostname accept + drop)
1797345153.707 14:32:33.709 F2-2: on fw2 with strict rules: ok=49 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3343.0 senders=1
1797345154.150 14:32:34.154 F2-2: while away, fw1 QubesDB for 10.137.0.11: 0000 = action=accept;policy = drop; chain on fw1: [accept; reject with icmp admin-prohibited; ]
1797345154.160 14:32:34.163 BEGIN F2-2
1797345154.443 14:32:34.446 F2-2: qvm-prefs back to fw1 rc=0
1797345155.902 14:32:35.904 F2-2: chain on fw1 1 s after returning: [accept; reject with icmp admin-prohibited; ]
1797345160.363 14:32:40.366 F2-2: chain on fw1 5 s after returning: [ip daddr 203.0.113.10 udp dport 9999 accept; reject with icmp admin-prohibited; reject with icmp admin-prohibited; ]
1797345160.370 14:32:40.373 END F2-2
1797345165.413 14:32:45.416 F2-3: on fw2 with strict rules: ok=49 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3343.0 senders=1
1797345165.814 14:32:45.818 F2-3: while away, fw1 QubesDB for 10.137.0.11: 0000 = action=accept;policy = drop; chain on fw1: [accept; reject with icmp admin-prohibited; ]
1797345165.826 14:32:45.830 F2-3: another client on fw1 gets a hostname rule (3 s lookup), then the first client returns with address-only rules
1797345165.836 14:32:45.840 BEGIN F2-3
1797345166.299 14:32:46.302 F2-3: qvm-prefs back to fw1 rc=0
1797345167.721 14:32:47.723 F2-3: chain on fw1 1 s after returning: [accept; reject with icmp admin-prohibited; ]
1797345173.157 14:32:53.160 F2-3: chain on fw1 6 s after returning: [ip daddr 203.0.113.10 udp dport 9999 accept; reject with icmp admin-prohibited; reject with icmp admin-prohibited; ]
1797345173.167 14:32:53.170 END F2-3
1797345181.930 14:33:01.933 F2-4: while halted, fw1 QubesDB for 10.137.0.11: 0000 = action=accept;policy = drop; chain on fw1: [accept; reject with icmp admin-prohibited; ]
1797345181.937 14:33:01.939 F2-4: start the halted client (hostname rule, lookup answered after about 10 s)
1797345181.943 14:33:01.945 BEGIN F2-4
1797345189.172 14:33:09.175 F2-4: qvm-start rc=0
1797345190.539 14:33:10.542 F2-4: chain on fw1 1 s after qvm-start returned: [accept; reject with icmp admin-prohibited; ]
1797345199.987 14:33:19.989 F2-4: chain on fw1 10 s after qvm-start returned: [ip daddr 203.0.113.10 udp dport 9999 accept; reject with icmp admin-prohibited; reject with icmp admin-prohibited; ]
1797345199.993 14:33:19.997 END F2-4
1797345218.947 14:33:38.950 F2-5: first qube running with default rules, chain on fw1: [accept; reject with icmp admin-prohibited; ]
1797345230.764 14:33:50.767 F2-5: deleted qube had qid=4 ip=10.137.0.4, new qube has qid=4 ip=10.137.0.4
1797345230.975 14:33:50.977 F2-5: after the deletion, fw1 QubesDB for 10.137.0.4: 0000 = action=accept;policy = drop; chain on fw1: [accept; reject with icmp admin-prohibited; ]
1797345249.879 14:34:09.881 F2-5: connect the new qube, which never had open rules, to fw1 (hostname rule, 2.5 s lookup)
1797345249.886 14:34:09.889 BEGIN F2-5
1797345250.047 14:34:10.050 F2-5: qvm-prefs rc=0
1797345251.438 14:34:11.443 F2-5: chain on fw1 1 s after connecting: [accept; reject with icmp admin-prohibited; ]
1797345255.841 14:34:15.843 F2-5: chain on fw1 5 s after connecting: [ip daddr 203.0.113.10 udp dport 9999 accept; reject with icmp admin-prohibited; reject with icmp admin-prohibited; ]
1797345255.849 14:34:15.851 END F2-5
1797345274.342 14:34:34.345 L1: the worker on fw1 is busy with another client's hostname rule (3 s lookup) while the first client leaves, is tightened and returns
1797345274.927 14:34:34.930 L1: on fw2 with no rule left (everything dropped): 0 rules
1797345274.934 14:34:34.937 BEGIN L1-leave-and-return-while-busy
1797345275.172 14:34:35.174 L1: back on fw1 rc=0
1797345276.393 14:34:36.396 L1: chain on fw1 1 s after returning: [accept; reject with icmp admin-prohibited; ]
1797345281.587 14:34:41.591 L1: chain on fw1 6 s after returning: [reject with icmp admin-prohibited; ]
1797345281.598 14:34:41.602 END L1-leave-and-return-while-busy
1797345282.413 14:34:42.415 qubesd journal lines with a traceback or QubesDB error during this run: 0
1797345282.483 14:34:42.489 pkg=qubes-core-dom0-4.3.53-1.fc41.noarch qubesd_since=Tue 2026-12-15 11:19:02 UTC
```

</details>

<details>
<summary>qubes-core-dom0 4.3.53 rebuilt with this commit: the package swap and the same cases</summary>

`./30-swap.sh patched`, then `./10-f2.sh patched`.

[`swap.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/swap.log), the swap to this package:

```text
== swap to patched 2026-12-15T14:56:26Z host=dom0 boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
before: qubes-core-dom0-4.3.53-1.fc41.noarch
a8aa74e75ade86d6491924ff50fc11dbcd5c35a79ca70e9938c35469c89fa28c  /root/e2e/run/rpms/qubes-core-dom0-4.3.53-2.fix.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-dom0-4.3.53-2.fix.fc41 ########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
rpm exit 0
qubesd: active since Tue 2026-12-15 14:56:31 UTC; after: qubes-core-dom0-4.3.53-2.fix.fc41.noarch
lines of the change in the installed net.py: 1
sha256 of the installed net.py: e2c678b9578fb2aae6a6ac452583565b1feb261fceb059e98e839bc80f9c6e38
rpm -V (outside __pycache__ and /var/run/qubes): []
== swap end 2026-12-15T14:56:31Z
```

[`traces/patched/f2/counts.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/patched/f2/counts.txt):

```text
F2-1                         ok=45 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3454.0 senders=1
F2-2                         ok=175 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3453.0,vif3454.0 senders=1
F2-3                         ok=209 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3453.0,vif3454.0 senders=1
F2-4                         ok=329 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3453.0 senders=1
F2-5                         ok=166 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3453.0 senders=1
L1-leave-and-return-while-busy ok=110 b77=110 b78=110 syn=22 ok6=0 b6=0 vifs=vif3453.0 senders=1 blocked_from=+0.27s blocked_to=+2.51s span=2.24s blocked_via=vif3453.0:242
```

[`traces/patched/f2/events.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/patched/f2/events.log):

```text
1797346591.627 14:56:31.630 arm=patched host=dom0 boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da pkg=qubes-core-dom0-4.3.53-2.fix.fc41.noarch qubesd_since=Tue 2026-12-15 14:56:31 UTC
1797346630.265 14:57:10.267 client address 10.137.0.11
1797346630.662 14:57:10.665 observer started
1797346631.963 14:57:11.968 F2-1: connect the client to fw2, which never saw its address (hostname rule, 2.5 s lookup)
1797346631.977 14:57:11.981 BEGIN F2-1
1797346632.255 14:57:12.258 F2-1: qvm-prefs rc=0
1797346633.690 14:57:13.693 F2-1: chain on fw2 1 s after connecting: []
1797346638.159 14:57:18.161 F2-1: chain on fw2 5 s after connecting: [ip daddr 203.0.113.10 udp dport 9999 accept; reject with icmp admin-prohibited; reject with icmp admin-prohibited; ]
1797346638.165 14:57:18.169 END F2-1
1797346642.203 14:57:22.207 F2-2: move the client to fw2 and tighten it there (hostname accept + drop)
1797346647.342 14:57:27.345 F2-2: on fw2 with strict rules: ok=49 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3454.0 senders=1
1797346647.752 14:57:27.756 F2-2: while away, fw1 QubesDB for 10.137.0.11: policy = drop; chain on fw1: [reject with icmp admin-prohibited; ]
1797346647.763 14:57:27.768 BEGIN F2-2
1797346648.059 14:57:28.062 F2-2: qvm-prefs back to fw1 rc=0
1797346649.500 14:57:29.503 F2-2: chain on fw1 1 s after returning: [reject with icmp admin-prohibited; ]
1797346653.955 14:57:33.958 F2-2: chain on fw1 5 s after returning: [ip daddr 203.0.113.10 udp dport 9999 accept; reject with icmp admin-prohibited; reject with icmp admin-prohibited; ]
1797346653.962 14:57:33.965 END F2-2
1797346658.989 14:57:38.991 F2-3: on fw2 with strict rules: ok=49 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3454.0 senders=1
1797346659.489 14:57:39.494 F2-3: while away, fw1 QubesDB for 10.137.0.11: policy = drop; chain on fw1: [reject with icmp admin-prohibited; ]
1797346659.504 14:57:39.509 F2-3: another client on fw1 gets a hostname rule (3 s lookup), then the first client returns with address-only rules
1797346659.520 14:57:39.526 BEGIN F2-3
1797346659.902 14:57:39.906 F2-3: qvm-prefs back to fw1 rc=0
1797346661.341 14:57:41.344 F2-3: chain on fw1 1 s after returning: [reject with icmp admin-prohibited; ]
1797346666.741 14:57:46.744 F2-3: chain on fw1 6 s after returning: [ip daddr 203.0.113.10 udp dport 9999 accept; reject with icmp admin-prohibited; reject with icmp admin-prohibited; ]
1797346666.749 14:57:46.752 END F2-3
1797346676.225 14:57:56.228 F2-4: while halted, fw1 QubesDB for 10.137.0.11: policy = drop; chain on fw1: [reject with icmp admin-prohibited; ]
1797346676.235 14:57:56.238 F2-4: start the halted client (hostname rule, lookup answered after about 10 s)
1797346676.244 14:57:56.247 BEGIN F2-4
1797346683.637 14:58:03.640 F2-4: qvm-start rc=0
1797346685.021 14:58:05.024 F2-4: chain on fw1 1 s after qvm-start returned: [reject with icmp admin-prohibited; ]
1797346694.415 14:58:14.417 F2-4: chain on fw1 10 s after qvm-start returned: [ip daddr 203.0.113.10 udp dport 9999 accept; reject with icmp admin-prohibited; reject with icmp admin-prohibited; ]
1797346694.421 14:58:14.424 END F2-4
1797346714.097 14:58:34.100 F2-5: first qube running with default rules, chain on fw1: [accept; reject with icmp admin-prohibited; ]
1797346728.478 14:58:48.481 F2-5: deleted qube had qid=21 ip=10.137.0.21, new qube has qid=21 ip=10.137.0.21
1797346728.807 14:58:48.811 F2-5: after the deletion, fw1 QubesDB for 10.137.0.21: policy = drop; chain on fw1: [reject with icmp admin-prohibited; ]
1797346748.156 14:59:08.159 F2-5: connect the new qube, which never had open rules, to fw1 (hostname rule, 2.5 s lookup)
1797346748.164 14:59:08.167 BEGIN F2-5
1797346748.331 14:59:08.335 F2-5: qvm-prefs rc=0
1797346749.722 14:59:09.725 F2-5: chain on fw1 1 s after connecting: [reject with icmp admin-prohibited; ]
1797346754.203 14:59:14.208 F2-5: chain on fw1 5 s after connecting: [ip daddr 203.0.113.10 udp dport 9999 accept; reject with icmp admin-prohibited; reject with icmp admin-prohibited; ]
1797346754.216 14:59:14.220 END F2-5
1797346773.895 14:59:33.899 L1: the worker on fw1 is busy with another client's hostname rule (3 s lookup) while the first client leaves, is tightened and returns
1797346774.520 14:59:34.522 L1: on fw2 with no rule left (everything dropped): 0 rules
1797346774.526 14:59:34.529 BEGIN L1-leave-and-return-while-busy
1797346774.769 14:59:34.772 L1: back on fw1 rc=0
1797346775.958 14:59:35.960 L1: chain on fw1 1 s after returning: [accept; reject with icmp admin-prohibited; ]
1797346781.186 14:59:41.189 L1: chain on fw1 6 s after returning: [reject with icmp admin-prohibited; ]
1797346781.194 14:59:41.197 END L1-leave-and-return-while-busy
1797346781.949 14:59:41.951 qubesd journal lines with a traceback or QubesDB error during this run: 0
1797346782.035 14:59:42.040 pkg=qubes-core-dom0-4.3.53-2.fix.fc41.noarch qubesd_since=Tue 2026-12-15 14:56:31 UTC
```

</details>

<details>
<summary>Stock qubes-core-dom0 4.3.53-1 installed again: the package swap and the same cases</summary>

`./30-swap.sh stock`, then `./10-f2.sh stock-after`. The events of this run are in [`traces/stock-after/f2/events.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-after/f2/events.log).

[`swap.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/swap.log), the swap back to the stock package:

```text
== swap to stock 2026-12-15T15:21:26Z host=dom0 boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
before: qubes-core-dom0-4.3.53-2.fix.fc41.noarch
a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6  /root/e2e/run/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
/root/e2e/run/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-2.fix.fc41 ########################################
rpm exit 0
qubesd: active since Tue 2026-12-15 15:21:30 UTC; after: qubes-core-dom0-4.3.53-1.fc41.noarch
lines of the change in the installed net.py: 0
sha256 of the installed net.py: 9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5
rpm -V (outside __pycache__ and /var/run/qubes): []
== swap end 2026-12-15T15:21:31Z
```

[`traces/stock-after/f2/counts.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-after/f2/counts.txt):

```text
F2-1                         ok=44 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3549.0 senders=1
F2-2                         ok=288 b77=119 b78=119 syn=24 ok6=0 b6=0 vifs=vif3548.0,vif3549.0 senders=1 blocked_from=+0.32s blocked_to=+2.75s span=2.42s blocked_via=vif3548.0:262
F2-3                         ok=343 b77=135 b78=135 syn=27 ok6=0 b6=0 vifs=vif3548.0,vif3549.0 senders=1 blocked_from=+0.40s blocked_to=+3.15s span=2.75s blocked_via=vif3548.0:297
F2-4                         ok=527 b77=198 b78=198 syn=39 ok6=0 b6=0 vifs=vif3548.0 senders=1 blocked_from=+7.28s blocked_to=+11.32s span=4.04s blocked_via=vif3548.0:435
F2-5                         ok=273 b77=107 b78=107 syn=21 ok6=0 b6=0 vifs=vif3548.0 senders=1 blocked_from=+0.44s blocked_to=+2.62s span=2.18s blocked_via=vif3548.0:235
L1-leave-and-return-while-busy ok=111 b77=111 b78=111 syn=22 ok6=0 b6=0 vifs=vif3548.0 senders=1 blocked_from=+0.31s blocked_to=+2.57s span=2.26s blocked_via=vif3548.0:244
```

</details>

<details>
<summary>Regression checks on both packages</summary>

`./20-regress.sh <arm>`, `./22-regress2.sh <arm>` and `./24-regress3.sh <arm>`. After reinstalling the stock package, I ran only the last two. The lists cover restarts and rule changes on a running qube, and `netvm` changes to another net qube, to none, to the default and while paused. They also cover a net qube restart under a running client, clients and disposables stopped during the shutdown of their net qube, two qubes with one manually set address, `net.fake-ip`, an HVM, a disposable and a `qubes-firewall` restart. S01 logs an unhandled exception in qubesd on both packages when `netvm` changes while the old net qube shuts down (stock: [`traces/stock-before/regress2/s01-journal-excerpt.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-before/regress2/s01-journal-excerpt.txt), with the fix: [`traces/patched/regress2/s01-journal-excerpt.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/patched/regress2/s01-journal-excerpt.txt)). The change takes effect anyway.

[`traces/stock-before/regress/results.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-before/regress/results.txt):

```text
PASS R01 open rules, running qube: everything passes: ok=147 b77=147 b78=147 syn=30 ok6=0 b6=0 vifs=vif3351.0 senders=1 blocked_from=+0.01s blocked_to=+2.99s span=2.98s blocked_via=vif3351.0:324
PASS R02 rules tightened on a running qube (address rules): ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3351.0 senders=1
PASS R03 restart with address rules: ok=148 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3351.0 senders=1
PASS R04 restart with a hostname rule: ok=148 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3351.0 senders=1
PASS R05 poweroff from inside the qube, then start: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3351.0 senders=1
PASS R06a moved to fw2: allowed traffic flows, blocked does not: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3352.0 senders=1
PASS R06b netvm none: nothing arrives: ok=0 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=- senders=0
PASS R06c back on fw1: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3351.0 senders=1
PASS R07 net qube restarted under a running client: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3365.0 senders=1
PASS R08 client or disposable stopped while its net qube shuts down, 11 rounds: qubesd journal clean, no disposable left: errors=0 left=0
PASS R08 network works afterwards: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3392.0 senders=1
PASS R09 disposable with this net qube runs and is removed afterwards: left=0 errors=0
PASS R10 netvm changed while paused, then unpaused: traffic via the new net qube: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3352.0 senders=1
PASS R11a netvm reset to the default (none on this host): nothing arrives: ok=0 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=- senders=0
PASS R11b netvm set again: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3392.0 senders=1
PASS R13 qubes-firewall restarted in the net qube: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3392.0 senders=1
PASS R12a two qubes with one manual address, used in turn: first one (open rules): ok=147 b77=147 b78=147 syn=29 ok6=0 b6=0 vifs=vif3392.0 senders=1 blocked_from=+0.00s blocked_to=+3.00s span=3.00s blocked_via=vif3392.0:323
PASS R12b second one (strict rules): ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3392.0 senders=1
```

[`traces/patched/regress/results.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/patched/regress/results.txt):

```text
PASS R01 open rules, running qube: everything passes: ok=147 b77=147 b78=147 syn=29 ok6=0 b6=0 vifs=vif3462.0 senders=1 blocked_from=+0.00s blocked_to=+3.01s span=3.00s blocked_via=vif3462.0:323
PASS R02 rules tightened on a running qube (address rules): ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3462.0 senders=1
PASS R03 restart with address rules: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3462.0 senders=1
PASS R04 restart with a hostname rule: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3462.0 senders=1
PASS R05 poweroff from inside the qube, then start: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3462.0 senders=1
PASS R06a moved to fw2: allowed traffic flows, blocked does not: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3463.0 senders=1
PASS R06b netvm none: nothing arrives: ok=0 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=- senders=0
PASS R06c back on fw1: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3462.0 senders=1
PASS R07 net qube restarted under a running client: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3468.0 senders=1
PASS R08 client or disposable stopped while its net qube shuts down, 11 rounds: qubesd journal clean, no disposable left: errors=0 left=0
PASS R08 network works afterwards: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3492.0 senders=1
PASS R09 disposable with this net qube runs and is removed afterwards: left=0 errors=0
PASS R10 netvm changed while paused, then unpaused: traffic via the new net qube: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3463.0 senders=1
PASS R11a netvm reset to the default (none on this host): nothing arrives: ok=0 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=- senders=0
PASS R11b netvm set again: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3492.0 senders=1
PASS R13 qubes-firewall restarted in the net qube: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3492.0 senders=1
PASS R12a two qubes with one manual address, used in turn: first one (open rules): ok=147 b77=147 b78=147 syn=29 ok6=0 b6=0 vifs=vif3492.0 senders=1 blocked_from=+0.01s blocked_to=+3.01s span=3.00s blocked_via=vif3492.0:323
PASS R12b second one (strict rules): ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3492.0 senders=1
```

[`traces/stock-before/regress2/results.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-before/regress2/results.txt):

```text
PASS S00 baseline: strict client on fw1: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3392.0 senders=1
PASS S01 after it: client back on the restarted net qube: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3400.0 senders=1
PASS S02a shared address, old qube (open rules) alone: ok=146 b77=146 b78=146 syn=29 ok6=0 b6=0 vifs=vif3400.0 senders=1 blocked_from=+0.01s blocked_to=+2.99s span=2.98s blocked_via=vif3400.0:321
PASS S02c old qube stopped, new qube (strict rules) keeps working: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3400.0 senders=1
PASS S03 shared address used in turn: first qube powers off from inside, second starts at once: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3400.0 senders=1
PASS S04a qube with net.fake-ip: rules apply: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3400.0 senders=1
PASS S04b qube with net.fake-ip after a restart: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3400.0 senders=1
PASS S05a HVM with a stubdomain interface: rules apply: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3400.0 senders=1
PASS S05b HVM after a restart: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3400.0 senders=1
PASS S06a disposable (default rules): its traffic passes: ok=193 b77=193 b78=193 syn=38 ok6=0 b6=0 vifs=vif3400.0 senders=1 blocked_from=+8.10s blocked_to=+12.04s span=3.94s blocked_via=vif3400.0:424
PASS S06c no disposable left, qubesd journal clean: left=0 errors=0
```

[`traces/patched/regress2/results.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/patched/regress2/results.txt):

```text
PASS S00 baseline: strict client on fw1: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3492.0 senders=1
PASS S01 after it: client back on the restarted net qube: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3500.0 senders=1
PASS S02a shared address, old qube (open rules) alone: ok=147 b77=147 b78=147 syn=29 ok6=0 b6=0 vifs=vif3500.0 senders=1 blocked_from=+0.01s blocked_to=+3.01s span=3.00s blocked_via=vif3500.0:323
PASS S02c old qube stopped, new qube (strict rules) keeps working: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3500.0 senders=1
PASS S03 shared address used in turn: first qube powers off from inside, second starts at once: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3500.0 senders=1
PASS S04a qube with net.fake-ip: rules apply: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3500.0 senders=1
PASS S04b qube with net.fake-ip after a restart: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3500.0 senders=1
PASS S05a HVM with a stubdomain interface: rules apply: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3500.0 senders=1
PASS S05b HVM after a restart: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3500.0 senders=1
PASS S06a disposable (default rules): its traffic passes: ok=193 b77=193 b78=193 syn=38 ok6=0 b6=0 vifs=vif3500.0 senders=1 blocked_from=+8.18s blocked_to=+12.13s span=3.95s blocked_via=vif3500.0:424
PASS S06c no disposable left, qubesd journal clean: left=0 errors=0
```

[`traces/stock-after/regress2/results.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-after/regress2/results.txt):

```text
PASS S00 baseline: strict client on fw1: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3548.0 senders=1
PASS S01 after it: client back on the restarted net qube: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3558.0 senders=1
PASS S02a shared address, old qube (open rules) alone: ok=147 b77=147 b78=147 syn=29 ok6=0 b6=0 vifs=vif3558.0 senders=1 blocked_from=+0.01s blocked_to=+3.01s span=3.00s blocked_via=vif3558.0:323
PASS S02c old qube stopped, new qube (strict rules) keeps working: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3558.0 senders=1
PASS S03 shared address used in turn: first qube powers off from inside, second starts at once: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3558.0 senders=1
PASS S04a qube with net.fake-ip: rules apply: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3558.0 senders=1
PASS S04b qube with net.fake-ip after a restart: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3558.0 senders=1
PASS S05a HVM with a stubdomain interface: rules apply: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3558.0 senders=1
PASS S05b HVM after a restart: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3558.0 senders=1
PASS S06a disposable (default rules): its traffic passes: ok=193 b77=193 b78=193 syn=38 ok6=0 b6=0 vifs=vif3558.0 senders=1 blocked_from=+7.93s blocked_to=+11.87s span=3.94s blocked_via=vif3558.0:424
PASS S06c no disposable left, qubesd journal clean: left=0 errors=0
```

[`traces/stock-before/regress3/results.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-before/regress3/results.txt):

```text
PASS R15a baseline: hostname rules on fw1: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3400.0 senders=1
PASS R15b hostname rules, netvm changed while paused, then unpaused: traffic via fw2: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3352.0 senders=1
PASS R15c back on fw1: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3400.0 senders=1
PASS R08b clients and disposables stopped 0.2 to 1.0 s into their net qube's shutdown: no traceback, no disposable left: errors=0 left=0
PASS R16 after it: client on the restarted net qubes, hostname rules apply: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3436.0 senders=1
PASS R16 no traceback in these rounds: errors=0
```

[`traces/patched/regress3/results.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/patched/regress3/results.txt):

```text
PASS R15a baseline: hostname rules on fw1: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3500.0 senders=1
PASS R15b hostname rules, netvm changed while paused, then unpaused: traffic via fw2: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3463.0 senders=1
PASS R15c back on fw1: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3500.0 senders=1
PASS R08b clients and disposables stopped 0.2 to 1.0 s into their net qube's shutdown: no traceback, no disposable left: errors=0 left=0
PASS R16 after it: client on the restarted net qubes, hostname rules apply: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3536.0 senders=1
PASS R16 no traceback in these rounds: errors=0
```

[`traces/stock-after/regress3/results.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-after/regress3/results.txt):

```text
PASS R15a baseline: hostname rules on fw1: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3558.0 senders=1
PASS R15b hostname rules, netvm changed while paused, then unpaused: traffic via fw2: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3549.0 senders=1
PASS R15c back on fw1: ok=147 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3558.0 senders=1
PASS R08b clients and disposables stopped 0.2 to 1.0 s into their net qube's shutdown: no traceback, no disposable left: errors=0 left=0
PASS R16 after it: client on the restarted net qubes, hostname rules apply: ok=146 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3594.0 senders=1
PASS R16 no traceback in these rounds: errors=0
```

</details>

<details>
<summary>Fast lookups, IPv6 and a Debian 13 net qube, on both packages</summary>

`./12-fast.sh <arm>`, `./25-ipv6.sh <arm>` and `./26-debian.sh <arm>`, the last two only in the first two arms (stock, then with the fix). These runs repeat the return to the original net qube in three ways. FAST-1 to FAST-5 use a 0.1 s lookup. V1 has IPv6 on both net qubes, and V2 on the first one only. Their counts include both address families. D1 uses a Debian 13 net qube on 4.3.47-1+deb13u1. FAST-1 to FAST-5 let no blocked packets through on either package.

[`traces/stock-before/fast/counts.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-before/fast/counts.txt):

```text
FAST-1                       ok=149 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3342.0,vif3343.0 senders=1
FAST-2                       ok=150 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3342.0,vif3343.0 senders=1
FAST-3                       ok=151 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3342.0,vif3343.0 senders=1
FAST-4                       ok=151 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3342.0,vif3343.0 senders=1
FAST-5                       ok=151 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3342.0,vif3343.0 senders=1
```

[`traces/patched/fast/counts.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/patched/fast/counts.txt):

```text
FAST-1                       ok=151 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3453.0,vif3454.0 senders=1
FAST-2                       ok=157 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3453.0,vif3454.0 senders=1
FAST-3                       ok=157 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3453.0,vif3454.0 senders=1
FAST-4                       ok=152 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3453.0,vif3454.0 senders=1
FAST-5                       ok=151 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3453.0,vif3454.0 senders=1
```

[`traces/stock-after/fast/counts.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-after/fast/counts.txt):

```text
FAST-1                       ok=151 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3548.0,vif3549.0 senders=1
FAST-2                       ok=151 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3548.0,vif3549.0 senders=1
FAST-3                       ok=151 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3548.0,vif3549.0 senders=1
FAST-4                       ok=149 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3548.0,vif3549.0 senders=1
FAST-5                       ok=150 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3548.0,vif3549.0 senders=1
```

[`traces/stock-before/ipv6/counts.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-before/ipv6/counts.txt):

```text
V1-both-net-qubes-ipv6       ok=538 b77=285 b78=285 syn=57 ok6=476 b6=221 vifs=vif3439.0,vif3440.0 senders=1 blocked_from=+0.39s blocked_to=+6.17s span=5.78s blocked_via=vif3439.0:848
V2-second-net-qube-without-ipv6 ok=522 b77=136 b78=136 syn=27 ok6=437 b6=62 vifs=vif3439.0,vif3447.0 senders=1 blocked_from=+0.39s blocked_to=+3.12s span=2.73s blocked_via=vif3439.0:361
```

[`traces/patched/ipv6/counts.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/patched/ipv6/counts.txt):

```text
V1-both-net-qubes-ipv6       ok=235 b77=0 b78=0 syn=0 ok6=236 b6=0 vifs=vif3538.0,vif3539.0 senders=1
V2-second-net-qube-without-ipv6 ok=385 b77=0 b78=0 syn=0 ok6=376 b6=0 vifs=vif3538.0,vif3542.0 senders=1
```

[`traces/stock-before/debian/counts.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-before/debian/counts.txt):

```text
D1-switch-back-to-debian-net-qube ok=315 b77=120 b78=120 syn=24 ok6=0 b6=0 vifs=vif3449.0,vif3450.0 senders=1 blocked_from=+0.32s blocked_to=+2.77s span=2.44s blocked_via=vif3450.0:264
```

[`traces/patched/debian/counts.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/patched/debian/counts.txt):

```text
D1-switch-back-to-debian-net-qube ok=192 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3544.0,vif3545.0 senders=1
```

</details>

<details>
<summary>Unit tests: the new tests without the fix, with it, and with the fix reverted</summary>

In a Fedora 41 container without network, with `QUBES_TEST=1` and `PYTHONPATH=test-packages:<qubes-core-qrexec checkout>`: `python3 -m pytest -q -p no:cacheprovider -rf qubes/tests/vm/mix/net.py`. Eleven one-change mutants of the fix each fail at least one of the two tests ([`unit/mutants.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/unit/mutants.txt)).

[`unit/A0-main-with-new-tests.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/unit/A0-main-with-new-tests.txt):

```text
s......F......F.                                                         [100%]
=================================== FAILURES ===================================
_______________ TC_00_NetVMMixin.test_147_netvm_change_firewall ________________

    def test_147_netvm_change_firewall(self):
        vm = self.get_vm()
        self.setup_netvms(vm)
        self.netvm1.features["ipv6"] = True
        for netvm in (self.netvm1, self.netvm2):
            netvm._qdb_connection = qubes.tests.vm.qubesvm.TestQubesDB()
        base = "/qubes-firewall/{}".format(vm.ip)
        base6 = "/qubes-firewall/{}".format(vm.ip6)
        dropped = {base: "", base + "/policy": "drop"}
        rules = {**dropped, base + "/0000": "action=accept"}
    
        def firewall(netvm):
            return {
                key: value
                for key, value in netvm.untrusted_qdb.data.items()
                if key.startswith("/qubes-firewall/")
            }
    
        with (
            patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: True),
            patch("qubes.vm.mix.net.NetVMMixin.attach_network"),
            patch("qubes.vm.mix.net.NetVMMixin.detach_network") as mock_detach,
            patch("qubes.vm.qubesvm.QubesVM.update_qdb_netvm_entries"),
            patch("qubes.vm.qubesvm.QubesVM.run_service_for_stdio"),
        ):
            self.netvm1.reload_firewall_for_vm(vm)
    
            with (
                self.subTest("default netvm set again while paused"),
                patch("qubes.vm.qubesvm.QubesVM.is_paused", lambda x: True),
            ):
                published = firewall(self.netvm1)
                # as Qubes.on_property_pre_set_default_netvm() does
                vm.fire_event(
                    "property-pre-set:netvm",
                    pre_event=True,
                    name="netvm",
                    newvalue=self.netvm1,
                    oldvalue=self.netvm1,
                )
                self.assertEqual(firewall(self.netvm1), published)
                del vm.features["deferred-netvm-original"]
    
            with self.subTest("detach fails, rules stay"):
                mock_detach.side_effect = qubes.exc.QubesVMError(vm, "test")
                with self.assertRaises(qubes.exc.QubesVMError):
                    vm.netvm = self.netvm2
                self.assertEqual(
                    firewall(self.netvm1)[base + "/0000"], "action=accept"
                )
                mock_detach.side_effect = None
    
            with self.subTest("changing netvm"):
                vm.netvm = self.netvm2
>               self.assertEqual(
                    firewall(self.netvm1),
                    {**dropped, base6: "", base6 + "/policy": "drop"},
                )
E               AssertionError: {'/qu[18 chars]7.0.1/policy': 'drop', '/qubes-firewall/10.137[221 chars]: ''} != {'/qu[18 chars]7.0.1': '', '/qubes-firewall/10.137.0.1/policy[106 chars]rop'}
E                 {'/qubes-firewall/10.137.0.1': '',
E               -  '/qubes-firewall/10.137.0.1/0000': 'action=accept',
E                  '/qubes-firewall/10.137.0.1/policy': 'drop',
E                  '/qubes-firewall/fd09:24ef:4179::a89:1': '',
E               -  '/qubes-firewall/fd09:24ef:4179::a89:1/0000': 'action=accept',
E                  '/qubes-firewall/fd09:24ef:4179::a89:1/policy': 'drop'}

qubes/tests/vm/mix/net.py:386: AssertionError
_________________ TC_00_NetVMMixin.test_181_shutdown_firewall __________________

    def test_181_shutdown_firewall(self):
        import qubesdb  # pylint: disable=import-error
    
        vm = self.get_vm()
        self.setup_netvms(vm)
        other = self.nonetvm
        other.ip = vm.ip
        qdb = self.netvm1._qdb_connection = qubes.tests.vm.qubesvm.TestQubesDB()
        base = "/qubes-firewall/{}".format(vm.ip)
        with patch.object(self.netvm1, "is_running", return_value=True):
            self.netvm1.reload_firewall_for_vm(vm)
            rules = dict(qdb.data)
    
            with (
                self.subTest("address of another running qube"),
                patch.object(other, "is_running", return_value=True),
            ):
                vm.on_domain_shutdown_net("domain-shutdown")
                self.assertEqual(qdb.data, rules)
    
            with (
                self.subTest("netvm QubesDB fails"),
                patch.object(
                    qdb, "rm", side_effect=qubesdb.Error(104, "reset")
                ),
>               self.assertLogs(vm.log, "WARNING"),
            ):

qubes/tests/vm/mix/net.py:503: 
_ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ 
/usr/lib64/python3.13/unittest/_log.py:84: in __exit__
    self._raiseFailure(
E   AssertionError: no logs of level WARNING or higher triggered on vm.QubesVM.test-inst-test
=============================== warnings summary ===============================
qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_141_netvm_invalid
  /w/qubes-core-admin/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
=========================== short test summary info ============================
FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_147_netvm_change_firewall
FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_181_shutdown_firewall
2 failed, 13 passed, 1 skipped, 1 warning in 0.83s
```

[`unit/A1-this-commit.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/unit/A1-this-commit.txt):

```text
s...............                                                         [100%]
=============================== warnings summary ===============================
qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_141_netvm_invalid
  /w/qubes-core-admin/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
15 passed, 1 skipped, 1 warning in 0.85s
```

[`unit/A2-fix-reverted.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/unit/A2-fix-reverted.txt):

```text
s......F......F.                                                         [100%]
=================================== FAILURES ===================================
_______________ TC_00_NetVMMixin.test_147_netvm_change_firewall ________________

    def test_147_netvm_change_firewall(self):
        vm = self.get_vm()
        self.setup_netvms(vm)
        self.netvm1.features["ipv6"] = True
        for netvm in (self.netvm1, self.netvm2):
            netvm._qdb_connection = qubes.tests.vm.qubesvm.TestQubesDB()
        base = "/qubes-firewall/{}".format(vm.ip)
        base6 = "/qubes-firewall/{}".format(vm.ip6)
        dropped = {base: "", base + "/policy": "drop"}
        rules = {**dropped, base + "/0000": "action=accept"}
    
        def firewall(netvm):
            return {
                key: value
                for key, value in netvm.untrusted_qdb.data.items()
                if key.startswith("/qubes-firewall/")
            }
    
        with (
            patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: True),
            patch("qubes.vm.mix.net.NetVMMixin.attach_network"),
            patch("qubes.vm.mix.net.NetVMMixin.detach_network") as mock_detach,
            patch("qubes.vm.qubesvm.QubesVM.update_qdb_netvm_entries"),
            patch("qubes.vm.qubesvm.QubesVM.run_service_for_stdio"),
        ):
            self.netvm1.reload_firewall_for_vm(vm)
    
            with (
                self.subTest("default netvm set again while paused"),
                patch("qubes.vm.qubesvm.QubesVM.is_paused", lambda x: True),
            ):
                published = firewall(self.netvm1)
                # as Qubes.on_property_pre_set_default_netvm() does
                vm.fire_event(
                    "property-pre-set:netvm",
                    pre_event=True,
                    name="netvm",
                    newvalue=self.netvm1,
                    oldvalue=self.netvm1,
                )
                self.assertEqual(firewall(self.netvm1), published)
                del vm.features["deferred-netvm-original"]
    
            with self.subTest("detach fails, rules stay"):
                mock_detach.side_effect = qubes.exc.QubesVMError(vm, "test")
                with self.assertRaises(qubes.exc.QubesVMError):
                    vm.netvm = self.netvm2
                self.assertEqual(
                    firewall(self.netvm1)[base + "/0000"], "action=accept"
                )
                mock_detach.side_effect = None
    
            with self.subTest("changing netvm"):
                vm.netvm = self.netvm2
>               self.assertEqual(
                    firewall(self.netvm1),
                    {**dropped, base6: "", base6 + "/policy": "drop"},
                )
E               AssertionError: {'/qu[18 chars]7.0.1/policy': 'drop', '/qubes-firewall/10.137[221 chars]: ''} != {'/qu[18 chars]7.0.1': '', '/qubes-firewall/10.137.0.1/policy[106 chars]rop'}
E                 {'/qubes-firewall/10.137.0.1': '',
E               -  '/qubes-firewall/10.137.0.1/0000': 'action=accept',
E                  '/qubes-firewall/10.137.0.1/policy': 'drop',
E                  '/qubes-firewall/fd09:24ef:4179::a89:1': '',
E               -  '/qubes-firewall/fd09:24ef:4179::a89:1/0000': 'action=accept',
E                  '/qubes-firewall/fd09:24ef:4179::a89:1/policy': 'drop'}

qubes/tests/vm/mix/net.py:386: AssertionError
_________________ TC_00_NetVMMixin.test_181_shutdown_firewall __________________

    def test_181_shutdown_firewall(self):
        import qubesdb  # pylint: disable=import-error
    
        vm = self.get_vm()
        self.setup_netvms(vm)
        other = self.nonetvm
        other.ip = vm.ip
        qdb = self.netvm1._qdb_connection = qubes.tests.vm.qubesvm.TestQubesDB()
        base = "/qubes-firewall/{}".format(vm.ip)
        with patch.object(self.netvm1, "is_running", return_value=True):
            self.netvm1.reload_firewall_for_vm(vm)
            rules = dict(qdb.data)
    
            with (
                self.subTest("address of another running qube"),
                patch.object(other, "is_running", return_value=True),
            ):
                vm.on_domain_shutdown_net("domain-shutdown")
                self.assertEqual(qdb.data, rules)
    
            with (
                self.subTest("netvm QubesDB fails"),
                patch.object(
                    qdb, "rm", side_effect=qubesdb.Error(104, "reset")
                ),
>               self.assertLogs(vm.log, "WARNING"),
            ):

qubes/tests/vm/mix/net.py:503: 
_ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ 
/usr/lib64/python3.13/unittest/_log.py:84: in __exit__
    self._raiseFailure(
E   AssertionError: no logs of level WARNING or higher triggered on vm.QubesVM.test-inst-test
=============================== warnings summary ===============================
qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_141_netvm_invalid
  /w/qubes-core-admin/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
=========================== short test summary info ============================
FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_147_netvm_change_firewall
FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_181_shutdown_firewall
2 failed, 13 passed, 1 skipped, 1 warning in 0.82s
```

</details>

<details>
<summary>The test and lint commands of the repository on this commit, run locally (not the project's CI)</summary>

Local equivalents of the test and lint commands in `.gitlab-ci.yml`, run in a Fedora 41 container without network (not the project's CI). The complete logs are in [`unit/ci/`](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/unit/ci). Below are the exit codes and the end of each log.

```text
QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec ./run-tests -q -p no:cacheprovider
PYTHONPATH=test-packages:/opt/qubes-core-qrexec python3 -m pylint qubes
mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
black -l80 --diff --check --extend-exclude artifacts/ qubes
```

[`unit/ci/exit-codes.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/unit/ci/exit-codes.txt):

```text
TESTS exit=1
PYLINT exit=0
MYPY exit=0
BLACK exit=0
podman exit=0
```

[`unit/ci/pylint.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/unit/ci/pylint.log), the last lines:

```text
------------------------------------
Your code has been rated at 10.00/10
```

[`unit/ci/mypy.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/unit/ci/mypy.log), the last line:

```text
Success: no issues found in 63 source files
```

[`unit/ci/black.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/unit/ci/black.log):

```text
All done! ✨ 🍰 ✨
134 files would be left unchanged.
```

[`unit/ci/tests.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/unit/ci/tests.log), from the short test summary to the end:

```text
=========================== short test summary info ============================
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_100_varlibqubes_btrfs_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_101_varlibqubes_btrfs_inaccessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_102_varlibqubes_ext4_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_103_varlibqubes_ext4_inaccessible
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_001_snapshot_volume
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_005_appvm_volumes
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_006_template_volumes
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_007_resize_running
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_012_import_data_empty
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_100_remove_stale_precache_ok
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_101_remove_stale_precache_orphan
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_110_remove_stale_precache_stale
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_111_remove_stale_precache_stale_orphan
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_120_private_snapshots_disabled
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_000_copy_file
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_001_copy_file_extend
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_002_copy_file_shrink
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_003_copy_file_shrink0
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_010_copy_file_mtime
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_011_copy_file_mtime_extend
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_012_copy_file_mtime_shrink
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_013_copy_file_mtime_shrink0
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_100_create_and_resize_files_and_update_loopdevs
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_200_eq_files_true
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_201_eq_files_false
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_210_eq_files_by_attrs
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_000_copy_file
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_001_copy_file_extend
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_002_copy_file_shrink
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_003_copy_file_shrink0
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_010_copy_file_mtime
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_011_copy_file_mtime_extend
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_012_copy_file_mtime_shrink
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_013_copy_file_mtime_shrink0
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_100_create_and_resize_files_and_update_loopdevs
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_200_eq_files_true
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_201_eq_files_false
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_210_eq_files_by_attrs
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_000_copy_file
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_001_copy_file_extend
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_002_copy_file_shrink
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_003_copy_file_shrink0
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_010_copy_file_mtime
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_011_copy_file_mtime_extend
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_012_copy_file_mtime_shrink
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_013_copy_file_mtime_shrink0
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_100_create_and_resize_files_and_update_loopdevs
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_200_eq_files_true
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_201_eq_files_false
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_210_eq_files_by_attrs
14 failed, 1074 passed, 126 skipped, 3 xfailed, 1 warning, 36 errors in 305.75s (0:05:05)
```

[`unit/ci/main-summary.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/unit/ci/main-summary.txt), the last line of the same test command on `main` fb2b66d8:

```text
14 failed, 1072 passed, 126 skipped, 3 xfailed, 1 warning, 36 errors in 284.95s (0:04:44)
```

The same 50 tests failed or errored on `main` in this container ([`unit/ci/failed-ids-main.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/unit/ci/failed-ids-main.txt), [`unit/ci/failed-ids.txt`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/unit/ci/failed-ids.txt)).

</details>

Related to QubesOS/qubes-issues#6733

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
