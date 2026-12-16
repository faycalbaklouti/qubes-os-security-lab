Starting a second qube with the same IP on the same net qube replaces the first qube's firewall rules for that address. The net qube stores rules by IP in QubesDB. A clone typically keeps the original's manually set IP.

qubesd now refuses to start a qube if another qube on the same net qube has a matching IPv4 or IPv6 address and isn't halted. The error is "IP address already in use on <net qube>". Halted qubes may still share an address.

This also blocks a second disposable with the same manually set IP while the first runs, including preloaded disposable refills. The check runs only at start. Simultaneous starts can both pass, and later changes to a running qube's IP or net qube go unchecked.

<details><summary><strong>Testing and verification</strong></summary>

On bare-metal Qubes OS 4.3.2, I tested a patched rebuild of qubes-core-dom0 4.3.53 and the signed package before and after it. With the signed package, the clone starts alongside the original and replaces the shared address's firewall rule with `accept`. With the change, the start is refused and the rule stays `drop`. The clone starts once the original halts. Both can run together if the clone has an automatic IP or uses the same IP on another net qube. I couldn't test main live because its qubesd won't stay running with 4.3.2's libvirt. The unit test fails on main and passes with the fix. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/acbd96320e9abef4644c2d9bc958a6499a45b08c/proofs/QubesOS__qubes-core-admin__1011-revision/README.md

</details>

<details><summary>Signed 4.3.53</summary>

```
$ qvm-start work-clone
qvm-start exit code: 0
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=accept
from work-clone: ping 10.137.0.16: reply
```

</details>

<details><summary>4.3.53 with the change</summary>

```
$ qvm-start work-clone
Error: IP address already in use on test-fw
qvm-start exit code: 1
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
```

</details>

<details><summary>Unit test with main's code</summary>

```
E       AssertionError: QubesVMError not raised
FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
```

</details>

Fixes QubesOS/qubes-issues#11365

Written with AI assistance: AI models found the bug, wrote the patch and this text and ran the tests on a bare-metal Qubes OS 4.3.2 machine, with no check by hand.
