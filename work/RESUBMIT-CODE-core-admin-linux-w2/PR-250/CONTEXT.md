# Context: QubesOS/qubes-core-admin-linux#250 as it is today (head c8d37420d5a801efe305394182af142cb7da33c7, base a2ff2c3b28, main now 2532b67)

## Commit messages
--- b48ca005e25f3bc724a4915b1e0472e9267e9327
vmupdate: accept only progress values from 0 to 100

qubes-vm-update takes the last word of each line that the update agent
in a qube writes to stderr as the qube's progress if float() accepts
it. That includes "nan", "inf", "-Infinity", "1e999" and numbers below
0 or above 100. Such values went on to the progress bars: a bar that
got nan stays at nan, and --just-print-progress printed lines such as
"<qube> updating inf", on which int(float(...)) in the updater GUI
raises OverflowError. A line of only spaces made the stderr reader fail
with IndexError, and the update of that qube was reported as failed.

Take as progress only a number from 0 to 100 at the end of a line, and
pass any other line on as text, like other lines that are not progress.
The agent scales its stages to 0.00-100.00, which is handled as before,
and progress parsing still ends at 100.

Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>

--- c8d37420d5a801efe305394182af142cb7da33c7
vmupdate: print only the progress bar that changed

With --just-print-progress, which the updater GUI and qubes-dom0-update
use, each progress update of any qube printed the line of every bar,
twice (once for the description, once for the progress). The agent
reports up to 10000 progress values per qube (two decimals), so N
qubes could print up to about 2 * N * N * 10000 lines, 1.28 million
for 8 qubes, and the GUI parses each line and queues two GTK updates
for each progress line.

Let each bar print only its own line, and only when its status or its
whole percent changes. The line format is unchanged, and each qube's
row in the GUI shows the same percent and status as before. The GUI
recomputes its total bar only when an "updating" line arrives, so the
total now follows a finished qube's jump to 100 at the next whole
percent of another qube instead of at its next progress value. The
"<qube> pending None" lines and empty lines repeated for the other
bars are gone, and the caller of qubes-dom0-update now gets the dom0
progress in steps of 1%. int() is safe here: since the previous commit,
only values from 0 to 100 reach the bars.

TerminalMultiBar is no longer used; remove it and its mock from the
tests, which now run the real printing.

Related to QubesOS/qubes-issues#10473

Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>

## Diff against the base
~~~diff
diff --git a/vmupdate/qube_connection.py b/vmupdate/qube_connection.py
index 2f7bf8a..2ac7873 100644
--- a/vmupdate/qube_connection.py
+++ b/vmupdate/qube_connection.py
@@ -339,16 +339,12 @@ class QubeConnection:
             if not line:
                 continue
             if not progress_finished:
-                try:
-                    progress = float(line)
-                except ValueError:
-                    try:
-                        progress = float(line.split()[-1])
-                    except ValueError:
-                        self.status_notifier.put(
-                            FormatedLine(self.qube.name, "err", line)
-                        )
-                        continue
+                progress = self._parse_progress(line)
+                if progress is None:
+                    self.status_notifier.put(
+                        FormatedLine(self.qube.name, "err", line)
+                    )
+                    continue
 
                 if progress == 100.0:
                     progress_finished = True
@@ -365,6 +361,23 @@ class QubeConnection:
 
         return b""
 
+    @staticmethod
+    def _parse_progress(line: str) -> Optional[float]:
+        """
+        Return the percentage at the end of a line from the qube, or None if
+        the line does not end with a number from 0 to 100.
+        """
+        words = line.split()
+        if not words:
+            return None
+        try:
+            progress = float(words[-1])
+        except ValueError:
+            return None
+        if not 0.0 <= progress <= 100.0:
+            return None
+        return progress
+
     def _collect_stdout(self, proc: subprocess.Popen) -> bytes:
         if proc.stdout is None:
             return b""
diff --git a/vmupdate/tests/test_qube_connection.py b/vmupdate/tests/test_qube_connection.py
index 1ebf340..16a225a 100644
--- a/vmupdate/tests/test_qube_connection.py
+++ b/vmupdate/tests/test_qube_connection.py
@@ -21,6 +21,9 @@
 import io
 from unittest.mock import Mock, patch
 
+import pytest
+
+from vmupdate.agent.source.status import FormatedLine, StatusInfo
 from vmupdate.qube_connection import QubeConnection
 
 
@@ -117,6 +120,44 @@ def test_limited_lines_last_line_without_newline():
     assert lines == [b"a\n", b"b"]
 
 
+@pytest.mark.parametrize(
+    "stderr, progress, text",
+    [
+        (
+            b"0\n10.5\nnan\ninf\n-Infinity\n1e999\n-3\n250\n42\n100\n7\n",
+            [0.0, 10.5, 42.0, 100.0],
+            ["nan", "inf", "-Infinity", "1e999", "-3", "250", "7"],
+        ),
+        (
+            b"dom0 updating 0.0\ngarbage\n   \n12 monkeys\n1.2.3\n0x10\n\x1b[31m5\n50\n",
+            [0.0, 50.0],
+            ["garbage", "   ", "12 monkeys", "1.2.3", "0x10", "[31m5"],
+        ),
+    ],
+    ids=["numbers", "text"],
+)
+def test_only_numbers_from_0_to_100_are_progress(stderr, progress, text):
+    qube = Mock()
+    qube.name = "untrusted"
+    qube.klass = "TemplateVM"
+    proc = Mock(stdout=io.BytesIO(b""), stderr=io.BytesIO(stderr))
+    proc.wait.return_value = 0
+    qube.run_service.return_value = proc
+    status_notifier = Mock()
+    qconn = QubeConnection(
+        qube,
+        "/run/qubes-update/",
+        cleanup=False,
+        logger=Mock(),
+        show_progress=True,
+        status_notifier=status_notifier,
+    )
+    qconn.run_entrypoint(["entrypoint"], agent_args=None)
+    msgs = [call.args[0] for call in status_notifier.put.call_args_list]
+    assert [m.info for m in msgs if isinstance(m, StatusInfo)] == progress
+    assert [m.message for m in msgs if isinstance(m, FormatedLine)] == text
+
+
 @patch.object(QubeConnection, "MAX_OUTPUT_BYTES", 4)
 def test_read_limited():
     assert QubeConnection._read_limited(io.BytesIO(b"abcd")) == b"abcd"
diff --git a/vmupdate/tests/test_vmupdate.py b/vmupdate/tests/test_vmupdate.py
index 7b0b4d5..ebb7a99 100644
--- a/vmupdate/tests/test_vmupdate.py
+++ b/vmupdate/tests/test_vmupdate.py
@@ -20,14 +20,18 @@
 # USA.
 import itertools
 
-from unittest.mock import patch
+from unittest.mock import Mock, patch
 
 import pytest
 
 import qubesadmin
 from vmupdate.agent.source.common.exit_codes import EXIT
 from vmupdate.tests.conftest import generate_vm_variations, TestVM, Features
-from vmupdate.agent.source.status import FinalStatus
+from vmupdate.agent.source.status import FinalStatus, StatusInfo
+from vmupdate.update_manager import (
+    MultipleUpdateMultipleProgressBar,
+    SimpleTerminalBar,
+)
 from vmupdate.vmupdate import main
 from vmupdate import vmupdate
 
@@ -53,7 +57,93 @@ class Subproc:
         pass
 
 
-@patch("vmupdate.update_manager.TerminalMultiBar.print")
+@pytest.mark.parametrize("download_only", [False, True])
+@patch("multiprocessing.Pool")
+@patch("multiprocessing.Manager")
+def test_progress_printed_once_per_whole_percent(
+    mp_manager, mp_pool, test_manager, test_pool, capsys, download_only
+):
+    # what --just-print-progress prints when 6 qubes report 200 steps each
+    mp_manager.return_value = test_manager
+    mp_pool.return_value = test_pool
+    qubes = []
+    for i in range(6):
+        qube = Mock()
+        qube.name = f"vm{i}"
+        qubes.append(qube)
+    SimpleTerminalBar.reinit_class(download_only)
+    progress_bar = MultipleUpdateMultipleProgressBar(
+        dummy=False,
+        output=SimpleTerminalBar,
+        max_concurrency=1,
+        printer=None,
+    )
+    try:
+        for qube in qubes:
+            progress_bar.add_bar(qube.name)
+        for step in range(1, 201):
+            for qube in qubes:
+                progress_bar.status_notifier.put(
+                    StatusInfo.updating(qube, step / 2)
+                )
+        for qube in qubes:
+            progress_bar.status_notifier.put(
+                StatusInfo.done(qube, FinalStatus.SUCCESS)
+            )
+        progress_bar.feeding()
+    finally:
+        progress_bar.close()
+        SimpleTerminalBar.reinit_class()
+    lines = capsys.readouterr().err.splitlines()
+    # each qube: its own line at 0, 1, ..., 100 % and, unless it only
+    # downloads, its final status; no other and no empty lines
+    done = [] if download_only else ["done success"]
+    assert len(lines) == 6 * (101 + len(done))
+    for qube in qubes:
+        own = [line for line in lines if line.startswith(f"{qube.name} ")]
+        assert own == [
+            f"{qube.name} updating {float(percent)}" for percent in range(101)
+        ] + [f"{qube.name} {status}" for status in done]
+
+
+@patch("multiprocessing.Pool")
+@patch("multiprocessing.Manager")
+def test_reset_bar_starts_at_first_value(
+    mp_manager, mp_pool, test_manager, test_pool, capsys
+):
+    # dom0's bar is reset as in UpdateManager.run(): its progress continues
+    # that of another process, so it must not print 0 % first
+    mp_manager.return_value = test_manager
+    mp_pool.return_value = test_pool
+    dom0 = Mock()
+    dom0.name = "dom0"
+    SimpleTerminalBar.reinit_class()
+    progress_bar = MultipleUpdateMultipleProgressBar(
+        dummy=False,
+        output=SimpleTerminalBar,
+        max_concurrency=1,
+        printer=None,
+    )
+    try:
+        progress_bar.add_bar(dom0.name)
+        progress_bar.progress_bars[dom0.name].reset()
+        for value in (55.0, 55.5, 70.25, 100.0):
+            progress_bar.status_notifier.put(StatusInfo.updating(dom0, value))
+        progress_bar.status_notifier.put(
+            StatusInfo.done(dom0, FinalStatus.SUCCESS)
+        )
+        progress_bar.feeding()
+    finally:
+        progress_bar.close()
+    assert capsys.readouterr().err.splitlines() == [
+        "dom0 pending None",
+        "dom0 updating 55.0",
+        "dom0 updating 70.25",
+        "dom0 updating 100.0",
+        "dom0 done success",
+    ]
+
+
 @patch("os.chmod")
 @patch("os.chown")
 @patch("logging.FileHandler")
@@ -71,7 +161,6 @@ def test_preselection(
     _log_file,
     _chmod,
     _chown,
-    _print,
     test_qapp,
     test_manager,
     test_pool,
@@ -284,7 +373,6 @@ def test_preselection(
     assert not fails
 
 
-@patch("vmupdate.update_manager.TerminalMultiBar.print")
 @patch("os.chmod")
 @patch("os.chown")
 @patch("logging.FileHandler")
@@ -302,7 +390,6 @@ def test_selection(
     _log_file,
     _chmod,
     _chown,
-    _print,
     test_qapp,
     test_manager,
     test_pool,
@@ -375,7 +462,6 @@ def test_selection(
     assert not fails
 
 
-@patch("vmupdate.update_manager.TerminalMultiBar.print")
 @patch("os.chmod")
 @patch("os.chown")
 @patch("logging.FileHandler")
@@ -395,7 +481,6 @@ def test_restarting(
     _log_file,
     _chmod,
     _chown,
-    _print,
     test_qapp,
     test_manager,
     test_pool,
@@ -512,7 +597,6 @@ def test_restarting(
 stat = FinalStatus
 
 
-@patch("vmupdate.update_manager.TerminalMultiBar.print")
 @patch("os.chmod")
 @patch("os.chown")
 @patch("logging.FileHandler")
@@ -629,7 +713,6 @@ def test_return_codes(
     _log_file,
     _chmod,
     _chown,
-    _print,
     test_qapp,
     test_manager,
     test_pool,
@@ -669,7 +752,6 @@ def test_return_codes(
     assert retcode == expected_retcode
 
 
-@patch("vmupdate.update_manager.TerminalMultiBar.print")
 @patch("os.chmod")
 @patch("os.chown")
 @patch("logging.FileHandler")
@@ -685,7 +767,6 @@ def test_error(
     _log_file,
     _chmod,
     _chown,
-    _print,
     test_qapp,
     test_manager,
     test_pool,
@@ -714,7 +795,6 @@ def test_error(
     assert retcode == EXIT.ERR
 
 
-@patch("vmupdate.update_manager.TerminalMultiBar.print")
 @patch("os.chmod")
 @patch("os.chown")
 @patch("logging.FileHandler")
@@ -734,7 +814,6 @@ def test_error_apply(
     _log_file,
     _chmod,
     _chown,
-    _print,
     test_qapp,
     monkeypatch,
     action,
@@ -773,7 +852,6 @@ def test_error_apply(
     assert retcode == code
 
 
-@patch("vmupdate.update_manager.TerminalMultiBar.print")
 @patch("os.chmod")
 @patch("os.chown")
 @patch("logging.FileHandler")
@@ -783,7 +861,6 @@ def test_error_usage_wrong_param(
     _log_file,
     _chmod,
     _chown,
-    _print,
     test_qapp,
 ):
     _dom0 = TestVM("dom0", test_qapp, klass="AdminVM")
diff --git a/vmupdate/update_manager.py b/vmupdate/update_manager.py
index ac632d7..845fa36 100644
--- a/vmupdate/update_manager.py
+++ b/vmupdate/update_manager.py
@@ -172,36 +172,19 @@ class UpdateManager:
             print(*args, file=sys.stdout, flush=True)
 
 
-class TerminalMultiBar:
-    """
-    Handles multiple progress bars in terminal.
-    """
-
-    def __init__(self) -> None:
-        self.progresses: list[SimpleTerminalBar] = []
-
-    def print(self) -> None:
-        for progress in self.progresses:
-            print(progress, file=sys.stderr, flush=True)
-
-
 class SimpleTerminalBar:
     """
-    Simple progress bar for terminal output. Could be used by TerminalMultiBar.
+    Simple progress bar for terminal output, one line per change of the
+    status or of the whole percent.
     """
 
-    PARENT_MULTI_BAR = None
     DOWNLOAD_ONLY = False
 
-    def __init__(
-        self, total: int | float, position: int, desc: Optional[str]
-    ) -> None:
-        assert SimpleTerminalBar.PARENT_MULTI_BAR is not None
-        assert position == len(SimpleTerminalBar.PARENT_MULTI_BAR.progresses)
-        SimpleTerminalBar.PARENT_MULTI_BAR.progresses.append(self)
+    def __init__(self, total: int | float, position: int, desc: str) -> None:
         self.desc: str = desc
         self.progress: float | None = 0.0
         self.total: int | float = total
+        self._printed: tuple[str, int | None] | None = None
 
     def __str__(self) -> str:
         info = None
@@ -227,27 +210,36 @@ class SimpleTerminalBar:
         if total is not None:
             self.total = total
         self.progress = None
-        assert SimpleTerminalBar.PARENT_MULTI_BAR is not None
-        SimpleTerminalBar.PARENT_MULTI_BAR.print()
+        self._print()
 
     def update(self, progress: float) -> None:
         if self.progress is None:
             self.progress = 0.0
         self.progress += progress
-        assert SimpleTerminalBar.PARENT_MULTI_BAR is not None
-        SimpleTerminalBar.PARENT_MULTI_BAR.print()
+        self._print()
 
     def set_description(self, desc: str) -> None:
         self.desc = desc
-        assert SimpleTerminalBar.PARENT_MULTI_BAR is not None
-        SimpleTerminalBar.PARENT_MULTI_BAR.print()
+        self._print()
+
+    def _print(self) -> None:
+        """
+        Print the line of this bar if its status or its whole percent
+        changed since it was last printed.
+        """
+        percent = None if self.progress is None else int(self.progress)
+        if (self.desc, percent) == self._printed:
+            return
+        self._printed = (self.desc, percent)
+        line = str(self)
+        if line:
+            print(line, file=sys.stderr, flush=True)
 
     def close(self) -> None:
         """Implementation of tqdm API"""
 
     @staticmethod
     def reinit_class(download_only: bool = False) -> None:
-        SimpleTerminalBar.PARENT_MULTI_BAR = TerminalMultiBar()
         SimpleTerminalBar.DOWNLOAD_ONLY = download_only
 
 
~~~