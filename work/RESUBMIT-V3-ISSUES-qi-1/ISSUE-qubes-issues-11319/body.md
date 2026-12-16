### Qubes OS release

R4.3, qubes-core-dom0 4.3.53-1

### Brief summary

A compromised qube can keep network access after its temporary firewall rule expires. It controls only its own traffic and needs no exploit. This happens if qubesd restarts before expiry, as it does on a qubes-core-dom0 update. Disposables are also affected if they inherit a temporary rule from their disposable template. I tested this on Qubes OS 4.3.2: all 3 pings got through 8 s after expiry despite dom0 listing only the drop rule. In another run, a 40 s rule remained in effect 10 minutes past expiry.

### Steps to reproduce

In dom0, `test-work` is a running qube whose net qube is `test-fw`.

1. Give `test-work` a 100 s rule that accepts ICMP, followed by a drop rule:
   ```
   qvm-firewall test-work reset
   qvm-firewall test-work add action=accept proto=icmp expire=+100
   qvm-firewall test-work add action=drop
   qvm-firewall test-work del --rule-no 0
   ```
2. Before the rule expires, restart qubesd: `sudo systemctl restart qubesd`
3. After expiry, compare the dom0 listing with the rules in `test-fw` and ping its net qube. Replace 10.137.0.11 with its address:
   ```
   qvm-firewall test-work list
   qvm-run -q -p --no-gui -u root test-fw "qubesdb-multiread /qubes-firewall/$(qvm-prefs test-work ip)/"
   qvm-run -q -p --no-gui -u root test-work 'ping -c 3 -W 1 10.137.0.11'
   ```

### Expected behavior

After expiry, the firewall qube has only the drop rule and pings fail.

### Actual behavior

`qvm-firewall` lists only drop, but the firewall qube still has `0000 = action=accept proto=icmp` and 3 of 3 pings are answered.

### Additional information

<details><summary>Output 8 s after expiry</summary>

```
$ qvm-firewall test-work list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
  0000 = action=accept proto=icmp
  0001 = action=drop
  policy = drop
PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
```

</details>

Only saving the rules starts the expiry timer. Loading them after a restart or copying them into a disposable doesn't: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/firewall.py#L558-L560

Fix: QubesOS/qubes-core-admin#999 also starts the timer in both cases.

Workaround: once the expiry time of the rule has passed, save the qube's rules again, for example with `qvm-firewall test-work add action=drop` and then `qvm-firewall test-work del --rule-no 0`. The firewall qube then gets only the drop rule.

I tested only ICMP echo on R4.3. I didn't test a reboot, but the code suggests the same effect if the qube restarts before expiry.

Proof and links to full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-issues__11319-v3/README.md

Written with AI assistance: the AI found the bug, ran the live tests and wrote this text, and no person re-ran the steps by hand.
