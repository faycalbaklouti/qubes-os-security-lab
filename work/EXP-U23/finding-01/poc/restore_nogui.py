#!/usr/bin/python3
"""qvm-backup-restore --paranoid-mode adapted to this nested lab, in two places only.

1. The progress window: the shipped tool runs the inner restore inside xterm in the restore
   DisposableVM. This lab cannot show that window (dom0's guid fails to connect to the qube's
   gui-agent), so xterm exits 1. Here the same command line writes the same log through sh.
2. qubes.WaitForSession: the service still runs and still waits until the qube's user session has
   started, but its exit code 1 is not fatal. In this lab the restore DisposableVM's user session is
   "degraded" because qubes-notification-agent fails (its notifications are routed to a halted
   sys-gui), and "systemctl --user --wait is-system-running" then exits 1.

Everything else is the shipped qubesadmin code: the DisposableVM, its backup-restore-mgmt tag, the
85-admin-backup-restore policy, and the inner qvm-backup-restore restoring through the Admin API.
"""
import subprocess
import sys

import qubesadmin.backup.dispvm
import qubesadmin.tools.qvm_backup_restore as tool


class RestoreWithoutWindow(qubesadmin.backup.dispvm.RestoreInDisposableVM):
    def __init__(self, app, args):
        super().__init__(app, args)
        self.terminal_app = (
            "/bin/sh", "-c",
            '("$0" "$@" 2>&1; echo exit code: $?) > {}'.format(self.backup_log_path),
        )

    def create_dispvm(self):
        super().create_dispvm()
        run_service_for_stdio = self.dispvm.run_service_for_stdio

        def wait_tolerant(service, *args, **kwargs):
            try:
                return run_service_for_stdio(service, *args, **kwargs)
            except subprocess.CalledProcessError as err:
                if service != "qubes.WaitForSession":
                    raise
                print("lab: qubes.WaitForSession exited {} (user session degraded), "
                      "continuing".format(err.returncode), file=sys.stderr)
                return b"", b""

        self.dispvm.run_service_for_stdio = wait_tolerant


tool.RestoreInDisposableVM = RestoreWithoutWindow
sys.exit(tool.main())
