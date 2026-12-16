# Tracker note: qrexec-agent logs two request fields without terminating them (Windows qubes)

Not submitted: non-security finding, found by reading the code (no user report). Split out of QubesOS/qubes-core-agent-windows#19 on 16 Dec 2026, where it was an unrelated hunk.

What breaks: `PipeClientThread()` in `src/qrexec-agent/qrexec-agent.c` reads `ServiceParams` (a fixed-size `service_name` and `target_domain`) from any local client of the `qrexec_trigger` pipe and prints both with `%S` in its "Received request" log line. A client that fills a field without a NUL makes the agent read past the field when it formats the log line. The daemon in dom0 validates both fields before it uses them, so the effect stays inside the qube (a wrong log line, at worst a read past the request structure in the agent).

Fix (the dropped hunk): terminate both fields after reading them:

```c
    context->ServiceParams.service_name[sizeof(context->ServiceParams.service_name) - 1] = '\0';
    context->ServiceParams.target_domain[sizeof(context->ServiceParams.target_domain) - 1] = '\0';
```

Not tested on its own; it was part of the build and live run of the earlier #19 head `4a00bf6d` (tracker proof `proofs/QubesOS__qubes-core-agent-windows__19/`), which didn't exercise unterminated fields.
