A temporary firewall rule ("Allow full access for N min" in Qube Settings, or `expire=` with `qvm-firewall`) stays enforced after a suspend, past its end time. The extra time is the time the system slept, at most what the rule had left. Meanwhile `qvm-firewall list` and Qube Settings already show the rule as gone.

Why `[sec:low]`: the documentation says the firewall fully protects against unintentional leaks by non-malicious software ("Data leaks", type 3). For that time it doesn't: whatever runs in the qube reaches destinations the listed rules forbid, while dom0 shows the temporary rule as ended. It takes only a temporary rule and a suspend. The qube gets no more network time than the user granted, only later than the user expects, so the priority is low.

The rule is removed by a `loop.call_later()` timer set in `Firewall.save()`. The event loop clock doesn't advance while the system is suspended, so after a resume the timer still waits for the time that was left before the suspend, and the net qube keeps the `accept` rule until it fires.

With this change `internal.SuspendPost` saves the firewall of every qube that has expiring rules, before the qubes are resumed. `Firewall.save()` already skips expired rules, updates the net qube's QubesDB and sets the timer again for the rules that are still valid.

The hook only calls `save()`, so it doesn't depend on #999 (same timer, lost on a qubesd restart) and works in either merge order; the new test also passes on #999's head. A failure for one qube is only logged, whatever the exception, because nothing here may leave the qubes suspended after a wake-up.

Qubes OS 4.3 is affected (`qubes-core-dom0` 4.3.53); the commit cherry-picks cleanly onto `release4.3`.

### Tested

Qubes OS 4.3.2 nested in KVM, with `qubes-core-dom0` 4.3.53 rebuilt as an RPM from v4.3.53 plus this commit (the hunk is the same as on `main`). A qube behind a firewall qube had `accept udp 203.0.113.10:9999` and `drop`. It then got rule A, `accept expire=+300`, and rule B, `accept dst4=198.51.100.78/32` ending 105 s later. The system was suspended to S3 until 45 s after A's end. A third qube upstream of the firewall qube captured every packet (tcpdump), and dom0 logged each change of the firewall qube's QubesDB entries.

@TABLE@

With the stock package the firewall qube kept rule A for as long as the rule had left when the system went to sleep. With this PR qubesd removed it from the firewall qube's QubesDB @PQDB@ after the wake-up; the hook runs before the qubes are resumed.

@RESIDUAL@

Not tested: real hardware. Not covered: a wall-clock step while a temporary rule is active (the timer has the same blind spot there).

Also checked with the patched package:

- a temporary rule without any suspend ends on time
- rule B stays valid across the resume and ends on time
- the permanent rules hold afterwards
- a client with 82 firewall rules resumes normally (its QubesDB update is larger than the vchan ring and has to queue while the firewall qube is suspended)
- a qube whose `firewall.xml` can't be parsed only logs a warning and doesn't stop the resume

The first and the fourth check ran with an earlier build of this hook, which selected the qubes differently and made the same two calls.

Raw logs, captures and the scripts: @PROOF@

@TRACES@

Written with AI assistance.
