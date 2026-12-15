- Stock `qubes-core-dom0` 4.3.53-1: after 237.6 s asleep, rule A (192.1 s left when the system went to sleep) stayed in
  the firewall qube's QubesDB until 191.4 s after the wake-up, while `qvm-firewall list` stopped showing it 0.7 s
  after the wake-up (`runs/baseline-stock-labA/summary.txt`, `qdbwatch.log`, `fwlistwatch.log`, `tick.log`).
- In that time 1829 UDP packets and 366 TCP SYNs that only rule A allowed reached the upstream qube
  (`runs/baseline-stock-labA/arrivals.log`, counted in `summary.txt`). That lab's capture file could not be saved
  (`pcap-check.txt` there); every lab B run has its capture, and each agrees with its packet log (`pcap-check.txt`).
- Patched package 4.3.53-3.u27v (v4.3.53 plus the final commit `d66a54e6`): the rule left QubesDB 0.9 s after the
  wake-up, and rule B, whose end was still ahead, stayed valid and ended on time (`runs/final-patched-labB/`).
- Stock package installed again after it (`rpm -K` signatures OK, `rpm -V` clean, `logs/package-swaps.txt`): @REV@
  (`runs/final-reverted-stock-labB/`).
- Three earlier runs with a first form of the commit (`0160c2c9`, package 4.3.53-2.u27v, same two calls): 1.0 s,
  0.8 s and 0.9 s; stock again after it: the rule stayed until the workaround `qvm-firewall --reload` 101.6 s after
  the wake-up (`README.md`, section "Earlier runs").
- What the fix leaves: 17 UDP packets and 4 SYNs still arrived, the last one 25.6 s after the wake-up, until the
  just-resumed firewall qube had applied the update (`runs/final-patched-labB/summary.txt`, `nftwatch.log`). Lab B's
  qubes come back from a suspend slowly (about half of their CPU time in hardware interrupts from the suspend
  request on, `qubes.SuspendPost timed out after 60 seconds` in qubesd's journal; `README.md`, section "What the fix
  does not remove"), so these seconds are specific to that lab. EXP-U27 measured 2.4 s for the same step in its lab;
  that figure was not re-measured here.
- Must keep working: rules without a suspend end on time (`runs/plain-patched-labB/`); the permanent rules hold after
  the resume; a qube with an unparsable `firewall.xml` only logs a warning (`journal-qubesd-firewall.txt`); a client
  with 82 rules, whose QubesDB update exceeds the vchan ring while the firewall qube is suspended, resumes normally
  (`runs/patched-long-rule-list-labB/`).
- Unit level: the new test fails on unmodified `main` and on #999's head, and passes with the fix on `main`, v4.3.53
  and #999's head (`checks/build.log`); black and pylint are clean (`checks/lint.log`).
- Current `main`: not run live. The timer code and `SuspendPost` are the same text in v4.3.53 and `main` e4f81ba1
  (`logs/firewall-timer-identity.txt`), and the unit test fails on unmodified `main`.
