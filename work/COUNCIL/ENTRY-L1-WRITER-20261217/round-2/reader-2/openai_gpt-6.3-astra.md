1. A limited sys-gui still has permission to change the configuration of qubes it displays, including assigning dom0's PCI devices to them. The Salt formula restricts global permissions but grants local write access in every mode.

2. Users who remove `admin-global-permissions` from the sys-gui, GPU or VNC configuration are affected. A compromised interface qube can make persistent configuration changes despite the intended restriction. The PCI assignment also succeeded with `ro`. Actual device passthrough wasn't tested.

3. Not stated. This is a bug report asking which permissions to retain, rather than a proposed fix.

4. Not stated. The report explains why simply switching to `admin-local-ro` may be too restrictive: it also prevents shutdown.

5. Which operations does a working GUI session require? Should `ro` and an omitted key grant the same local permissions? I'd also check that applying the formula again preserves the restrictions.

6. I would have skimmed or skipped:
   - “main has the same lines.”
   - “Related to #11323.”
   - “Written with AI assistance: Claude Opus 5.5 found the bug and wrote this text, Gemini 4 Neon reproduced it and rated its priority, and GPT 6.3 Astra reviewed the text, with no step checked by hand.”

7. Yes. I'd want to see the evidence that the assignment persisted under both restricted configurations and which operations the read-only control blocked.
