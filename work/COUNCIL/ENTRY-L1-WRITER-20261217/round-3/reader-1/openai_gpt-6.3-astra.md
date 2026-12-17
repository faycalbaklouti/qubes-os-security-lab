1. A limited sys-gui still gets write access to its own configuration and to the qubes it displays. The formula restricts global permissions but grants local write access in every mode, even on a fresh installation.

2. An attacker controlling sys-gui can persistently assign dom0 PCI devices to itself or its displayed qubes and change their settings. This affects users who omit `admin-global-permissions` or set it to `ro`, including users of the GPU and VNC variants. The test demonstrated a saved assignment, not actual device passthrough.

3. No fix is proposed. Moving the two local rules to `admin-local-ro` by hand blocked the unwanted changes but also blocked shutdown.

4. The read-only rules were tried because the unconditional local write permissions cause the problem. Which permissions should replace them remains open.

5. Which operations does a limited sys-gui need during normal use? Should `ro` and an omitted key grant the same local permissions? I'd want a real GUI session tested with the proposed policy, including shutdown, and confirmation that reapplying the formula preserves the restrictions.

6. I skimmed these sentences:
   - “main has the same lines.”
   - “The device here is `00_14.2`:”
   - “Written with AI assistance: Claude Opus 5.5 found the bug, ran the steps and wrote this text, Gemini 4 Neon reproduced it and rated its priority, and GPT 6.3 Astra reviewed the text, with no step checked by hand.”

7. Yes. I'd want to see how closely the test interface qube matches an installed sys-gui and how the effective policy was verified in both limited configurations.
