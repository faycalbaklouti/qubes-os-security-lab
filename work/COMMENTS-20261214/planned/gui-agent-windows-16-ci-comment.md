The red CI on this PR is a builder failure, not a build error in this change. The `r4.3:build:vm-win10` job stopped before it reached gui-agent-windows, while copying `core-agent-windows` into the disposable builder (`vchan connection timeout`): https://gitlab.com/QubesOS/qubes-gui-agent-windows/-/jobs/18852052357

The same job passed on #15 about 40 minutes later, so a pipeline retry should clear it.

Written with AI assistance.
