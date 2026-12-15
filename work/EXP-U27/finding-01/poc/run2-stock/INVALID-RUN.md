# run2-stock is excluded from the confirmation count

Run 2 is not a clean suspend, so its 149 s of forbidden traffic after the qubes were unpaused is the temporary rule's
normal remaining time, not the bug.

Evidence (all files in this directory):

- `dom0-journal-suspend.txt` / dom0 journal: qubesd could not pause `sys-whonix` ("virtxend: internal error: Failed to
  suspend domain '5'", 16:37:55Z), `qubes-suspend.service` stop timed out and `qubesd-query` was killed (16:38:44Z).
- `clocks.txt`: boottime minus monotonic grew by only 3.0 s across the suspend (303.6 s -> 306.6 s), so dom0's kernel
  booked about 3 s of sleep, while L0 reported the VM suspended from 16:38:56Z to 16:42:56Z. In run 1 the same
  difference grew by 303.6 s for a 300 s S3, as expected.
- `qvm-firewall-view.log`: dom0 logged every ~5 s without a gap from 16:38:03Z to 16:47:17Z, its wall clock and
  uptime advancing together, and the temporary rule counted down and disappeared on schedule (16:40:32Z) while dom0
  was running. The fwa QubesDB rewrite (`qdbwatch-e2e-u27-fwa.log`, 16:40:29Z) matches that.

So in run 2 the rule's end time never passed while dom0 was asleep. The later runs stop the Whonix pair before
suspending (run 1 already covered it through a clean S3), log the net qube's QubesDB from dom0's clock, and count a
run only if dom0 books the S3 duration as sleep.
