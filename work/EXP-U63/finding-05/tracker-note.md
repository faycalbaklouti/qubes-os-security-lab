# Cached system info keeps a named disposable's old default disposable template, and qubes.NotifyUpdates fails above 4,300 digits (R4.4)

After the template of a halted named disposable is changed, the policy daemon's cached system info still holds the old default disposable template. So `@dispvm` from that qube resolves to the old one until some unrelated event refreshes the cache. A qube that sends more than 4,300 digits to `qubes.NotifyUpdates` makes its own call fail with an unhandled `ValueError`.

What this run saw: after the named disposable `ndisp` was moved to the disposable template `dvm-c`, qubesd reported the new one. The cached info and the policy decision for `@dispvm` still named the old one, `dvm-a`. An unrelated tag change refreshed it. `qubes.NotifyUpdates` handled 4,300 digits and failed at 4,301 and 4,500 digits, and qubesd stayed up.

Cause: the system info cache does not watch `property-set:template`, while a disposable's default disposable template follows its template. The update count goes to `int()` without a length limit.

Not filed upstream: reliability bugs with no user report (user decision of 14 Dec). The `NotifyUpdates` part also exists on R4.3.2, where an earlier run saw it on bare metal. Logs: LOGS_URL (log 50).

Models used: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, verification by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
