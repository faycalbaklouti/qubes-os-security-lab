### Qubes OS release

R4.3, qubes-core-dom0 4.3.53-1

### Brief summary

A compromised qube can keep network access after its temporary firewall rule expires. It controls only its own traffic and needs no exploit. This happens when qubesd restarts before the rule expires. Updating qubes-core-dom0 restarts qubesd, and a disposable that inherits a temporary rule from its disposable template ends up in the same state. I tested this on 4.3.2. Eight seconds after its expiry time, the accept rule was still in the firewall qube's QubesDB and 3 of 3 pings got through. At the same time, `qvm-firewall` in dom0 listed only the drop rule. In another run, a 40 s rule was still enforced 10 minutes after it expired.

### Steps to reproduce

In dom0, `test-work` is a running qube whose net qube is `test-fw`. The net qube of `test-fw` is at 10.137.0.11 here. Put in the addresses from your system.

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

After the expiry time, the firewall qube has only the drop rule and the pings fail.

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

The expiry timer is started only when the rules are saved. Loading them after a restart or copying them into a disposable doesn't start it: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/firewall.py#L558-L560

Fix: QubesOS/qubes-core-admin#999 also starts the timer when rules are loaded and when they are copied into a disposable.

Workaround: after qubesd restarts, save the qube's rules again, for example with `qvm-firewall test-work add action=drop` and then `qvm-firewall test-work del --rule-no 0`. The firewall qube then gets only the drop rule.

I didn't test a reboot. Going by the code, it should have the same effect if the qube starts again before the rule expires. I also didn't test traffic other than ICMP echo. Only R4.3 was tested.

Proof page with full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-core-admin__999/README.md

Written with AI assistance: the AI found the bug, ran the live tests and wrote this text. No person re-ran the steps by hand.
