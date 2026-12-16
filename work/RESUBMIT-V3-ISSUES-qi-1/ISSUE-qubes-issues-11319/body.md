### Qubes OS release

R4.3, qubes-core-dom0 4.3.53-1

### Brief summary

A compromised qube can keep network access after its temporary firewall rule expires. It controls only its own traffic and needs no exploit. This happens when qubesd restarts before the rule expires. Updating qubes-core-dom0 restarts qubesd. A disposable is also affected if it inherits a temporary rule from its disposable template. I tested this on Qubes OS 4.3.2: all 3 pings got through 8 s after expiry even though `qvm-firewall` in dom0 listed only the drop rule. In another run, a 40 s rule remained in effect 10 minutes past expiry.

### Steps to reproduce

In dom0, `test-work` is a running qube whose net qube is `test-fw`. Replace 10.137.0.11 with the address of the net qube of `test-fw`.

```
qvm-firewall test-work reset
qvm-firewall test-work add action=accept proto=icmp expire=+100
qvm-firewall test-work add action=drop
qvm-firewall test-work del --rule-no 0
sudo systemctl restart qubesd
# wait until the rule's expiry time has passed, then:
qvm-firewall test-work list
qvm-run -q -p --no-gui -u root test-fw "qubesdb-multiread /qubes-firewall/$(qvm-prefs test-work ip)/"
qvm-run -q -p --no-gui -u root test-work 'ping -c 3 -W 1 10.137.0.11'
```

### Expected behavior

After expiry, the firewall qube has only the drop rule and pings fail.

### Actual behavior

`qvm-firewall` lists only drop, but the firewall qube still has `0000 = action=accept proto=icmp` and 3 of 3 pings are answered.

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

### Additional information

Only saving the rules starts the expiry timer. Loading them after a restart or copying them into a disposable doesn't start it: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/firewall.py#L558-L560

Fix: QubesOS/qubes-core-admin#999 also starts the timer in both cases.

Workaround: after qubesd restarts, save the qube's rules again, for example with `qvm-firewall test-work add action=drop` and then `qvm-firewall test-work del --rule-no 0`. The firewall qube then gets only the drop rule.

I tested only ICMP echo on R4.3. I didn't test a reboot, but the code suggests the same effect if the qube restarts before expiry.

Proof page with full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-core-admin__999/README.md

Written with AI assistance: the AI found the bug, ran the live tests and wrote this text. No person re-ran the steps by hand.
