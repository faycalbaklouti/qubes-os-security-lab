The red CI here comes from the Windows builder, not from this change. The `r4.3:build:vm-win10` job failed while building the `core-agent-windows` dependency, before it got to gui-agent-windows. Copying files into the disposable build qube hit a vchan timeout:

```
[qb] An error occurred: core-agent-windows:vm-windows-10.x86_64:vs2022/core-agent-windows.sln: Failed to build solution: Failed to run command in qube disp5625: Failed to copy-in: 2026-12-10 16:30:11.033 qrexec-client-vm[2221]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout.
```

Log: https://gitlab.com/QubesOS/qubes-gui-agent-windows/-/jobs/18852052357

The same job passed on #15 about 45 minutes later, so a pipeline retry should clear it.

Written with AI assistance.