Title: [low priority] Qube Settings: OK after Apply starts a new "Allow full access for N min" period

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

Whole screen right after OK (11:09:06 UTC; the window has closed, and the rule listed below was saved at that moment), then the reopened window (11:09:16):

![Screen right after OK](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/<SHA>/proofs/QubesOS__qubes-manager__fw-apply-ok/screen/s4-right-after-ok.png)

![Qube Settings reopened after OK: Allow full access ticked, 0 min](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/<SHA>/proofs/QubesOS__qubes-manager__fw-apply-ok/screen/s5-reopened.png)

Video of the whole sequence: [MP4, 56 s, the 75 s wait plays 10x faster](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/<SHA>/proofs/QubesOS__qubes-manager__fw-apply-ok/screen/qube-settings-ok-after-apply.mp4), and [GIF of Apply, OK and the reopened window](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/<SHA>/proofs/QubesOS__qubes-manager__fw-apply-ok/screen/qube-settings-ok-after-apply-key-moments.gif). The window behind Qube Settings belongs to another test on the same machine.

### Additional information

After a successful save the firewall model keeps its "changed" flag, and Apply does not reload the Firewall rules tab. So the next save writes all rules again, with `expire` counted from the current time. `main` (55a87fe) has the same code; there I only checked it with a unit test.

Tested in dom0 on bare metal with pointer clicks in the real window, a throwaway qube and a throwaway net qube. Full logs, screenshots and video: <PROOF_URL>

<details><summary>Observed output (excerpt of the log; net qube view trimmed to the qube's chain)</summary>

```
$ qvm-firewall work-test list          # before
NO  ACTION  HOST           PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  192.0.2.10/32  -         -        -               -          -       -
1   accept  -              -         -        dns             -          -       -
2   accept  -              icmp      -        -               -          -       -
3   drop    -              -         -        -               -          -       -

$ qvm-firewall work-test list          # 11:07:47, after Apply (1 min)
NO  ACTION  HOST           PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  192.0.2.10/32  -         -        -               -          -       -
1   accept  -              -         -        -               -          +55s    -
2   accept  -              -         -        dns             -          -       -
3   accept  -              icmp      -        -               -          -       -
4   drop    -              -         -        -               -          -       -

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

$ qvm-firewall --raw work-test list
action=accept dst4=192.0.2.10/32
action=accept expire=1797073802
action=accept specialtarget=dns
action=accept proto=icmp
action=drop

net qube, nft list table ip qubes-firewall, after OK:
	chain qbs-10-137-0-11 {
		ip daddr 192.0.2.10 accept
		accept
		ip daddr @dns-addr tcp dport 53 accept
		ip daddr @dns-addr udp dport 53 accept
		ip protocol icmp accept
		reject with icmp admin-prohibited
		reject with icmp admin-prohibited
	}
```

The same chain had no plain `accept` line before Apply and again at 11:09:01.
</details>

Written with AI assistance.
