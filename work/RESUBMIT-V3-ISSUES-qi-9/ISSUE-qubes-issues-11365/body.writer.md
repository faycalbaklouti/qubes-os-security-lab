### Qubes OS release

R4.3.2, qubes-core-dom0-4.3.53-1.fc41 in dom0.

### Brief summary

Sometimes a qube starts with the manually set IP of another qube that is already running on the same net qube. The net qube then applies the new qube's firewall rules to that address, and the running qube loses its own rules. Users usually get here by cloning a running qube that has a manually set IP and starting the clone while the original still runs.

### Steps to reproduce

1. `qvm-create -l red -t fedora-44-xfce --prop netvm=sys-firewall --prop ip=10.137.0.250 work-a`
2. `qvm-firewall work-a add action=drop && qvm-firewall work-a del --rule-no 0`
3. `qvm-start work-a`
4. `qvm-clone work-a work-b && qvm-firewall work-b reset`
5. `qvm-start work-b`
6. `qubesdb-read -d sys-firewall /qubes-firewall/10.137.0.250/0000`

### Expected behavior

`work-b` doesn't start while `work-a` runs on the same net qube, so step 6 prints `action=drop`, because a shared manually set IP is fine only ["as long as they are not running at the same time"](https://github.com/QubesOS/qubes-issues/issues/11365#issuecomment-7620971537).

### Actual behavior

Both qubes run with 10.137.0.250, and step 6 prints `action=accept`.

### Additional information

- In my test, 3 pings from `work-a` left the net qube after `work-b` started, even though the only rule on `work-a` is drop. The lines are in the fold below.
- Cause: the net qube stores firewall rules in QubesDB per IP address (`/qubes-firewall/<ip>/`), so the second qube's rules replace the first qube's rules: https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes/vm/mix/net.py#L515
- `qvm-clone` copying the IP is expected. The bug is that both qubes can run at the same time.
- Workaround: don't run both qubes at the same time, or give the clone a different IP before you start it. I haven't tested the second option.
- Fix: QubesOS/qubes-core-admin#1011 (open). Halted qubes may still share an address, but a qube won't start or connect while another running qube uses the same address on that net qube. `qvm-clone` keeps working.
- Proof, on stock and with the PR: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/aaf9a9ed5c59e68d9af139408155b97bbd3bdddb/proofs/QubesOS__qubes-core-admin__1011/README.md

<details><summary>Decisive lines from the stock run (net qube test-firewall)</summary>

```
### A work-a: manually set IP 10.137.0.250, single rule drop, running
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    QubesDB in test-firewall /qubes-firewall/10.137.0.250/:
      0000 = action=drop
      policy = drop
    PROBE work-a -> 10.137.0.23: 0 received, echo requests leaving test-firewall: 0

### qvm-clone work-a -> work-b (copies the manually set IP), set work-b firewall to accept
clone rc=0
    work-b ip: 10.137.0.250

### start work-b while work-a is running
start rc=0
work-a|Running|10.137.0.250
work-b|Running|10.137.0.250

### is work-a still firewalled?
    QubesDB in test-firewall /qubes-firewall/10.137.0.250/:
      0000 = action=accept
      policy = drop
    PROBE work-a -> 10.137.0.23: 0 received, echo requests leaving test-firewall: 3
```

</details>

Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.
