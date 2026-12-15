# RESUBMIT-CODE-core-admin-linux: feed lines that qubes-vm-update printed with --just-print-progress into the
# updater GUI's own stderr handler (ProgressPage.handle_err_line of the installed qubes-desktop-linux-manager),
# with stand-ins for the GUI rows, and print which lines make it raise. No window is created.
import sys

from qui.updater.progress_page import ProgressPage


class Row:
    progress = 0

    def set_update_progress(self, progress):
        self.progress = progress

    def get_update_progress(self):
        return self.progress

    def set_status(self, status):
        pass


class Page:
    _sanitize_line = staticmethod(ProgressPage._sanitize_line)

    def set_total_progress(self, progress):
        pass


rows = {"test-upd-odd": Row(), "test-upd-normal": Row()}
for untrusted_line in sys.stdin.buffer:
    text = untrusted_line.decode().rstrip()
    try:
        ProgressPage.handle_err_line(Page(), untrusted_line, rows)
    except Exception as exc:
        print(f"raises {type(exc).__name__}: {exc}  <- {text}")
    else:
        print(f"ok  <- {text}")
