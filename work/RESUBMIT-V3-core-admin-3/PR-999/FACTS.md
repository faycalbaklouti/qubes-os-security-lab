# Facts for the description of QubesOS/qubes-core-admin#999

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3) on 16 Dec 2026, after the shape round said `ship` for the final tree 66e8a93b. Sources: the final diff (three commits on main 54618967), the published live test (LIVE_URL below), and this lane's per-commit runs (PROOF_URL).

Placement: V visible, T in the bold Testing and verification fold, F in a plain fold below it, X leave out.

Title (unchanged): `firewall: schedule rule expiry on load and clone [sec:mid]`

## What breaks (V, first; the first sentence names no file or function)

1. A temporary firewall rule stays in force in the net qube after it expires, if qubesd restarts before the rule expires, or if a disposable inherits the rule from its disposable template. `qvm-firewall <qube> list` then no longer shows the rule, but the net qube keeps applying it.

## Security grounds (V, right after the first paragraph, as the project writes them)

2. Attacker: a compromised qube. It controls only its own traffic and needs no exploit: its net qube, which enforces the firewall from outside, keeps the expired accept rule.
3. Boundary: the qube's firewall rules, enforced in its net qube.
4. Precondition: the user set a temporary accept rule, which is opt-in (`expire=` in qvm-firewall, or "Allow full access for" in Qube Settings). Then either qubesd restarts before the rule expires, which an update of `qubes-core-dom0` does, or a disposable inherits the rule from its disposable template.
5. Shown: write this with the word "reproduced" or "shown", for example "I reproduced both cases on Qubes OS 4.3.2: with the stock package, pings from the qube kept passing after the rule expired, and with the fix none did." No numbers, no test setup.

Keep one parenthetical per sentence and no semicolons in this paragraph.

## Cause and change (V)

6. Cause: only saving the rules starts the timer that removes an expired rule. Nothing starts it for rules loaded from disk after a restart or copied into a new disposable.
7. Change: loading and cloning the rules start the timer too, and qubesd now loads every qube's firewall when it starts, so a restart arms the timers again.
8. A `firewall.xml` that qubesd can't load gives a warning at start. qubesd still starts, and using that qube's firewall still fails, as before.
9. When the timer fires it saves the rules from memory instead of reloading the file first, because reloading would replace a disposable's copied rules with the default rule. Saving now also drops expired rules from memory, not only from the file. (One sentence each, only if it reads naturally; a maintainer who knows this code would ask about the reload.)

## Testing and verification (T: exactly these five short sentences, in this order, close to this wording; no semicolons)

10. The live test ran on bare-metal Qubes OS 4.3.2, with the fix backported to 4.3.53 and installed as an RPM.
11. With the stock package the expired rule stayed in the net qube and pings kept passing, while with the fix it left within 0.1 s of its expiry.
12. Normal use kept working on both packages, and reinstalling the stock package brought the stale rule back.
13. The existing `test_006_auto_expire_rules` never ran its timer, so the first commit makes it run, and the four new tests fail without the fix.
14. Main itself wasn't run live, and the logs are on the [live test page](LIVE_URL) and the [page with the per-commit runs](PROOF_URL).

LIVE_URL = https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c4d15cec983f4d428b993872799b12b80352f2c3/proofs/QubesOS__qubes-core-admin__999/README.md
PROOF_URL stays as the literal word PROOF_URL; the publisher replaces it.

## Decisive lines (F: one plain fold each, the lines verbatim)

16. Fold "Before: stock qubes-core-dom0 4.3.53, 8 s after the rule expired (qubesd restarted 97 s before)":

```text
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
```

17. Fold "After: 4.3.53 with the fix, the same check":

```text
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=drop
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0
```

18. Fold "Unit tests in qubes/tests/firewall.py and qubes/tests/vm/mix/net.py":

```text
main's code with the final tests:
5 failed, 65 passed, 1 skipped, 2 xfailed, 5 warnings in 10.17s
the final tree:
70 passed, 1 skipped, 2 xfailed, 5 warnings in 10.03s
the final tree with the fix commit reverted:
5 failed, 65 passed, 1 skipped, 2 xfailed, 5 warnings in 9.88s
```

## Trailer (last lines, in this order)

19. `Fixes QubesOS/qubes-issues#11319`
20. Don't write an AI disclosure or a model list; the disclosure sentence is added after the text is written.

## Leave out (X)

- The PR's history (the earlier +589 -26 head, the review rounds, the reply of 15 Dec): the body describes the code on the branch now.
- The commit-by-commit layout beyond the one clause in fact 13.
- The design question to marmarek; it stays in the thread.
- Lab, host, lane and model names; KSM (the claim isn't about timing or memory).
- The 10-minute run, the IPv4 addresses beyond the folds, the regression-check details beyond fact 12.
