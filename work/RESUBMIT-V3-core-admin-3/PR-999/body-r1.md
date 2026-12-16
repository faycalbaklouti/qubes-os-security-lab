A temporary firewall rule stays in force in the net qube after it expires, if qubesd restarts before the rule expires or if a disposable inherits the rule from its disposable template. `qvm-firewall <qube> list` then no longer shows the rule, but the net qube keeps applying it.

The attacker is a compromised qube. It controls only its own traffic and needs no exploit, because its net qube, which enforces the firewall from outside, keeps the expired accept rule. The boundary is the qube's firewall rules, enforced in its net qube. The user must have set a temporary accept rule, which is opt-in (`expire=` in qvm-firewall, or "Allow full access for" in Qube Settings). Then either qubesd restarts before the rule expires, which an update of `qubes-core-dom0` does, or a disposable inherits the rule from its disposable template. I reproduced both cases on Qubes OS 4.3.2: with the stock package, pings from the qube kept passing after the rule expired, and with the fix none did.

Only saving the rules starts the timer that removes an expired rule. Nothing starts it for rules loaded from disk after a restart or copied into a new disposable. With this change, loading and cloning the rules start the timer too, and qubesd loads every qube's firewall when it starts, so a restart arms the timers again. A `firewall.xml` that qubesd can't load gives a warning at start. qubesd still starts, and using that qube's firewall still fails, as before. When the timer fires it saves the rules from memory instead of reloading the file first, because reloading would replace a disposable's copied rules with the default rule. Saving now also drops expired rules from memory, not only from the file.

<details><summary><strong>Testing and verification</strong></summary>

The live test ran on bare-metal Qubes OS 4.3.2, with the fix backported to 4.3.53 and installed as an RPM. With the stock package the expired rule stayed in the net qube and pings kept passing, while with the fix it left within 0.1 s of its expiry. Normal use kept working on both packages, and reinstalling the stock package brought the stale rule back. The existing `test_006_auto_expire_rules` never ran its timer, so the first commit makes it run, and the four new tests fail without the fix. Main itself wasn't run live, and the logs are on the [live test page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/README.md) and the [page with the per-commit runs](PROOF_URL).

</details>

<details><summary>Before: stock qubes-core-dom0 4.3.53, 8 s after the rule expired (qubesd restarted 97 s before)</summary>

```text
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
```

</details>

<details><summary>After: 4.3.53 with the fix, the same check</summary>

```text
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=drop
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0
```

</details>

<details><summary>Unit tests in qubes/tests/firewall.py and qubes/tests/vm/mix/net.py</summary>

```text
main's code with the final tests:
5 failed, 65 passed, 1 skipped, 2 xfailed, 5 warnings in 10.17s
the final tree:
70 passed, 1 skipped, 2 xfailed, 5 warnings in 10.03s
the final tree with the fix commit reverted:
5 failed, 65 passed, 1 skipped, 2 xfailed, 5 warnings in 9.88s
```

</details>

Fixes QubesOS/qubes-issues#11319

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with no check by hand.
