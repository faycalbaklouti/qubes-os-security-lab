# qubesd reports a qube as running after a shutdown that ends at the shutdown timeout (R4.4)

If a qube finishes shutting down in the last moment before its shutdown timeout, qubesd keeps reporting it as running, with no Xen domain. It then refuses to start it until qubesd is restarted. Only the qube that delays its own shutdown is affected.

How to see it: hold a qube's shutdown with a systemd unit whose stop step sleeps for slightly less than its `shutdown_timeout`, then run `qvm-shutdown --wait`.

What this run saw, with a 20 s timeout: two shutdowns that ended at 20.4 s and 20.3 s left qubesd reporting `Running`. At the same time `xl list` had no domain and libvirt said "shut off". `qvm-start` failed with "Domain is already running". A qubesd restart cleared it. Three shutdowns that ended earlier were reported correctly.

Cause: after a timed-out wait, `QubesVM.shutdown()` restores the old power state even though the stop event has already set it to `Halted`, and the cached value is not checked again. The timing here was forced, so this is not a natural failure rate.

Not filed upstream: a reliability bug with no user report (user decision of 14 Dec). Logs: LOGS_URL (log 60).

Models used: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, verification by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
