### Qubes OS release

4.3.2 (qubes-manager 4.3.25-1)

### Brief summary

In Qube Settings, tick "Allow full access for N min" and click Apply. Clicking OK in the same window saves the firewall again and grants another N minutes of full access from that click, even if the first period has expired.

### Steps to reproduce

1. Use a running qube with a net qube (`work-test` below). In its Firewall rules tab, select "Limit outgoing connections to ...".
2. Run `qubes-vm-settings --tab firewall work-test`. Tick "Allow full access for", set 1 min and click Apply.
3. Run `qvm-firewall work-test list`. An `accept` row shows `+55s` in EXPIRE.
4. Leave the window open for more than a minute. Run `qvm-firewall work-test list` again. The row is gone.
5. Click OK and run `qvm-firewall work-test list` again.

### Expected behavior

OK adds no rule because nothing changed since Apply.

### Actual behavior

A new `accept` row appears with `+53s` in EXPIRE.

<details><summary>qvm-firewall output before and after OK</summary>

```
11:07:49 == step 3: wait 75 s with the window open
$ date -u +%T
11:09:01
$ qvm-firewall work-test list
NO  ACTION  HOST           PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  192.0.2.10/32  -         -        -               -          -       -
1   accept  -              -         -        dns             -          -       -
2   accept  -              icmp      -        -               -          -       -
3   drop    -              -         -        -               -          -       -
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
```

</details>

### Additional information

The net qube applied the new rule: `nft list table ip qubes-firewall` showed a plain `accept` again in the qube's chain. I didn't test traffic.

The likely cause is that the firewall model keeps its changed flag after the first save and Apply doesn't reload the Firewall rules tab. So OK rewrites all rules with a new expiry measured from the click. Reloading the firewall model after a successful save, as Apply already does for the Basic and Advanced tabs, would probably fix it:
- https://github.com/QubesOS/qubes-manager/blob/55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b/qubesmanager/firewall.py#L396-L418
- https://github.com/QubesOS/qubes-manager/blob/55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b/qubesmanager/settings.py#L377-L391

This code is the same on main. I only ran the shipped package.

In #11319, expiring rules stay active in the net qube after a qubesd restart. Here the first rule expires normally, and OK saves a new one.

Full-screen video: Apply, the wait at 10x speed, then OK.

https://github.com/user-attachments/assets/e475a0ac-d343-41ad-8ef2-2ae3ddd23c7c

Proof page with logs, screenshots and video: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fd0959715f83237f18e7fee24bd16f20c56a1c2c/proofs/QubesOS__qubes-manager__fw-apply-ok/README.md

Written with AI assistance: AI models found the bug, ran the test in dom0 on bare-metal Qubes OS 4.3.2 and wrote this report, with nothing checked by hand.
