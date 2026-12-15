p = 'vmupdate/qube_connection.py'
s = open(p).read()
old = '''        arch_format = ".tar.gz"

        arch_dir = tempfile.mkdtemp()
        root_dir = os.path.dirname(src_dir)
        base_dir = os.path.basename(src_dir.strip(os.sep))
        src_arch = join(arch_dir, base_dir + arch_format)
        dest_arch = join(self.dest_dir, base_dir + arch_format)
        shutil.make_archive(
            base_name=join(arch_dir, base_dir),
            format="gztar",
            root_dir=root_dir,
            base_dir=base_dir,
        )

        command = ["mkdir", "-p", self.dest_dir]
        result = self._run_shell_command_in_qube(self.qube, command)
        if result:
            return result

        result += self._copy_file_from_dom0(src_arch, dest_arch)
        if result:
'''
new = '''        arch_format = ".tar.gz"

        root_dir = os.path.dirname(src_dir)
        base_dir = os.path.basename(src_dir.strip(os.sep))
        dest_arch = join(self.dest_dir, base_dir + arch_format)

        command = ["mkdir", "-p", self.dest_dir]
        result = self._run_shell_command_in_qube(self.qube, command)
        if result:
            return result

        with tempfile.TemporaryDirectory() as arch_dir:
            src_arch = join(arch_dir, base_dir + arch_format)
            shutil.make_archive(
                base_name=join(arch_dir, base_dir),
                format="gztar",
                root_dir=root_dir,
                base_dir=base_dir,
            )
            result += self._copy_file_from_dom0(src_arch, dest_arch)
        if result:
'''
assert s.count(old) == 1
s = s.replace(old, new)
open(p, 'w').write(s)

t = 'vmupdate/tests/test_qube_connection.py'
s = open(t).read()
s = s.replace('''import io
from unittest.mock import Mock, patch

from vmupdate.qube_connection import QubeConnection
''', '''import io
import os
import tempfile
from unittest.mock import Mock, patch

from vmupdate.agent.source.common.process_result import ProcessResult
from vmupdate.qube_connection import QubeConnection
''', 1)
anchor = '''@patch.object(QubeConnection, "MAX_LINE_BYTES", 4)
@patch.object(QubeConnection, "MAX_OUTPUT_LINES", 3)
@patch.object(QubeConnection, "MAX_OUTPUT_BYTES", 100)
'''
assert s.count(anchor) >= 1
test = '''def test_transfer_agent_removes_local_archive(tmp_path, monkeypatch):
    monkeypatch.setattr(tempfile, "tempdir", str(tmp_path))
    src_dir = os.path.join(os.path.dirname(__file__), "..", "agent")
    copied = []
    vm = Mock()
    vm.name = "test-vm"
    vm.is_running.return_value = True

    with QubeConnection(
        vm,
        "/run/qubes/update",
        cleanup=False,
        logger=Mock(),
        show_progress=False,
        status_notifier=Mock(),
    ) as qconn:
        with patch.object(
            qconn, "_run_shell_command_in_qube", return_value=ProcessResult()
        ), patch.object(
            qconn,
            "_copy_file_from_dom0",
            side_effect=lambda src, dest: copied.append(os.path.getsize(src))
            or ProcessResult(),
        ):
            assert not qconn.transfer_agent(src_dir)

    assert copied and copied[0] > 0
    assert not os.listdir(tmp_path)


'''
s = s.replace(anchor, test + anchor, 1)
open(t, 'w').write(s)
