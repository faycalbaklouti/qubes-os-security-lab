A temporary firewall rule stays in force in the net qube after it expires, if qubesd restarts before the rule expires or if a disposable inherits the rule from its disposable template. `qvm-firewall <qube> list` then no longer shows the rule, but the net qube keeps applying it.

A compromised qube, controlling only its own traffic and with no exploit, keeps the access of an expired accept rule, because the net qube that enforces its firewall from outside never removes it. This needs a temporary accept rule the user set (`expire=` in qvm-firewall, or "Allow full access for" a set time in Qube Settings), and then a qubesd restart before it expires (an update of `qubes-core-dom0` restarts qubesd) or a disposable inheriting the rule from its disposable template. On Qubes OS 4.3.2 with the stock package, pings from the qube kept passing after the rule expired in both cases; with the fix, none did.

Only saving the rules starts the timer that removes an expired rule. Nothing starts it for rules loaded from disk after a restart or copied into a new disposable. With this change, loading and cloning the rules start the timer too, and qubesd loads every qube's firewall when it starts, so a restart arms the timers again. A `firewall.xml` that qubesd can't load gives a warning at start; qubesd still starts, and using that qube's firewall still fails, as before.

When the timer fires it now saves the rules from memory instead of reloading the file first, because reloading would replace a disposable's copied rules with the default rule. Saving also drops expired rules from memory, not only from the file.

<details><summary><strong>Testing and verification</strong></summary>

I ran the live test on bare-metal Qubes OS 4.3.2, with the fix backported to 4.3.53 and installed as an RPM; the backport adds and removes the same lines as the commit for main. With the stock package the expired rule was still in the net qube 8 s after its expiry in both cases and 3 of 3 pings passed; with the fix the rule left the net qube within 0.1 s of its expiry and no ping passed, and with the stock package installed again the stale rule came back. Normal use kept working on both packages: a temporary rule without a restart ends on time, permanent rules apply at once, a qube gets its rules when it starts, and qubesd starts with a `firewall.xml` it can't load; removing a qube with a pending temporary rule made the stock qubesd log three callback exceptions, and none with the fix. The existing `test_006_auto_expire_rules` never ran its timer (offline mode and a 1970 timestamp) and compared a list with itself, so the first commit fixes it; the four new tests fail without the fix, pass with it, and fail again with the fix reverted, and each of the three commits passes the repository's test and lint commands with only the failures main has. I did not run main itself live (it is 4.4; the test machine runs 4.3.2), and release 4.3 needs the fix too; the live test and its logs are at LIVE_URL, the per-commit runs at PROOF_URL.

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
