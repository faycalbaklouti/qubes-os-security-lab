#!/usr/bin/env python3
"""Behaviour checks for the shell and Python services that the repositories
have no test fixture for.

Each check copies the service script into a scratch directory, points its
absolute paths at stubs there, and runs it.  Nothing outside the scratch
directory is touched.

Environment:
  QREXEC_DIR       checkout of qubes-core-qrexec
  AGENT_DIR        checkout of qubes-core-agent-linux
  ADMIN_LINUX_DIR  checkout of qubes-core-admin-linux

The checks pass on the patched checkouts and fail on the base commits.
"""

import os
import pathlib
import subprocess
import sys
import tempfile
import unittest

QREXEC_DIR = pathlib.Path(os.environ["QREXEC_DIR"])
AGENT_DIR = pathlib.Path(os.environ["AGENT_DIR"])
ADMIN_LINUX_DIR = pathlib.Path(os.environ["ADMIN_LINUX_DIR"])


def write_exe(path, text):
    path.write_text(text, encoding="utf-8")
    path.chmod(0o755)
    return path


class ScratchTestCase(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = pathlib.Path(tmp.name)
        self.bin = self.root / "bin"
        self.bin.mkdir()

    def script_copy(self, source, name, replacements=()):
        text = source.read_text(encoding="utf-8")
        for old, new in replacements:
            self.assertIn(old, text)
            text = text.replace(old, str(new))
        return write_exe(self.root / name, text)


class TestWaitForSession(ScratchTestCase):
    """qvm-run --user root --gui must wait for the session of the GUI user."""

    def run_service(self, fake_uid, systemctl_rc):
        run_qubes = self.root / "run-qubes"
        run_qubes.mkdir()
        (run_qubes / "qrexec-server.user.sock").write_text("")
        log = self.root / "calls.log"
        write_exe(
            self.bin / "id",
            "#!/bin/sh\n"
            'if [ "$1" = -u ] && [ -n "$2" ]; then echo 1000; '
            'else echo "$FAKE_UID"; fi\n',
        )
        write_exe(
            self.bin / "qubesdb-read",
            "#!/bin/sh\n"
            'case "$*" in\n'
            "  *qubes-gui-enabled*) echo True ;;\n"
            "  */default-user*) echo user ;;\n"
            "esac\n",
        )
        write_exe(
            self.bin / "runuser",
            "#!/bin/sh\n"
            'echo "runuser $*" >> "$CALL_LOG"\n'
            "shift 3\n"
            'exec "$@"\n',
        )
        write_exe(
            self.bin / "systemctl",
            "#!/bin/sh\n"
            'echo "systemctl bus=$DBUS_SESSION_BUS_ADDRESS $*" >> "$CALL_LOG"\n'
            'exit "$SYSTEMCTL_RC"\n',
        )
        script = self.script_copy(
            QREXEC_DIR / "qubes-rpc-base" / "qubes.WaitForSession",
            "qubes.WaitForSession",
            [("/var/run/qubes", run_qubes)],
        )
        env = {
            "PATH": "{}:/usr/bin:/bin".format(self.bin),
            "FAKE_UID": str(fake_uid),
            "SYSTEMCTL_RC": str(systemctl_rc),
            "CALL_LOG": str(log),
        }
        proc = subprocess.run(
            ["/bin/sh", str(script)],
            env=env,
            capture_output=True,
            text=True,
            check=False,
        )
        calls = log.read_text().splitlines() if log.exists() else []
        return proc, calls

    def test_root_waits_for_gui_user_session(self):
        proc, calls = self.run_service(fake_uid=0, systemctl_rc=0)
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertEqual(
            calls,
            [
                "runuser -u user -- systemctl --user --wait is-system-running",
                "systemctl bus=unix:path=/run/user/1000/bus "
                "--user --wait is-system-running",
            ],
        )

    def test_root_failed_session_lists_failed_units_and_fails(self):
        proc, calls = self.run_service(fake_uid=0, systemctl_rc=1)
        self.assertEqual(proc.returncode, 1, proc.stderr)
        self.assertEqual(
            [c for c in calls if c.startswith("systemctl")],
            [
                "systemctl bus=unix:path=/run/user/1000/bus "
                "--user --wait is-system-running",
                "systemctl bus=unix:path=/run/user/1000/bus "
                "--user --failed --legend=no",
            ],
        )

    def test_regular_user_uses_own_session(self):
        proc, calls = self.run_service(fake_uid=1000, systemctl_rc=0)
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertEqual(
            calls,
            [
                "systemctl bus=unix:path=/run/user/1000/bus "
                "--user --wait is-system-running"
            ],
        )


class TestReposEnable(ScratchTestCase):
    """qubes.repos.Enable must report bad input without a traceback."""

    def setUp(self):
        super().setUp()
        (self.root / "dnf.py").write_text(
            "import json, os\n"
            "class _Repo:\n"
            "    repofile = '/stub.repo'\n"
            "    id = 'known-repo'\n"
            "class _Conf:\n"
            "    reposdir = []\n"
            "    substitutions = {}\n"
            "    def write_raw_configfile(self, *args):\n"
            "        with open(os.environ['CONF_LOG'], 'w') as f:\n"
            "            json.dump(args[-1], f)\n"
            "class Base:\n"
            "    def __init__(self):\n"
            "        self.conf = _Conf()\n"
            "        self.repos = {'known-repo': _Repo()}\n"
            "    def read_all_repos(self):\n"
            "        pass\n"
        )
        self.script = self.script_copy(
            ADMIN_LINUX_DIR / "qubes-rpc" / "qubes.repos.Enable",
            "qubes.repos.Enable",
            [("os.getuid() != 0", "False")],
        )
        self.env = dict(
            os.environ,
            PYTHONPATH=str(self.root),
            CONF_LOG=str(self.root / "conf.json"),
        )

    def run_service(self, *args):
        return subprocess.run(
            [sys.executable, str(self.script), *args],
            env=self.env,
            capture_output=True,
            text=True,
            check=False,
        )

    def test_no_argument(self):
        proc = self.run_service()
        self.assertEqual(proc.returncode, 1)
        self.assertIn("usage", proc.stderr)
        self.assertNotIn("Traceback", proc.stderr)

    def test_unknown_repository(self):
        proc = self.run_service("no-such-repo")
        self.assertEqual(proc.returncode, 1)
        self.assertIn("unknown repository", proc.stderr)
        self.assertNotIn("Traceback", proc.stderr)

    def test_known_repository_is_enabled(self):
        proc = self.run_service("known-repo")
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertEqual(proc.stdout, "ok\n")
        self.assertIn("enabled", (self.root / "conf.json").read_text())


class TestRestoreById(ScratchTestCase):
    """qubes.RestoreById: cleanup after early EPIPE, spaces in the location."""

    def setUp(self):
        super().setUp()
        self.runtime = self.root / "runtime"
        (self.runtime / "qubes-backup-location").mkdir(parents=True)
        self.scratch_tmp = self.root / "scratch-tmp"
        self.scratch_tmp.mkdir()
        self.argv1 = self.root / "tar2qfile-argv1"
        # stops reading after one byte, like tar2qfile with a selected file
        self.tar2qfile = write_exe(
            self.bin / "tar2qfile",
            "#!/bin/sh\n"
            'printf %s "$1" > "$TAR2QFILE_ARGV1"\n'
            'if [ -p "$1" ]; then head -c 1 "$1" > /dev/null; fi\n',
        )
        self.script = self.script_copy(
            AGENT_DIR / "qubes-rpc" / "qubes.RestoreById",
            "qubes.RestoreById",
            [("/usr/lib/qubes/tar2qfile", self.tar2qfile)],
        )

    def register(self, location):
        # the registry file is made by qubes.RegisterBackupLocation, which
        # needs a live process to point at: this test process
        pid = os.getpid()
        stat = pathlib.Path("/proc/{}/stat".format(pid)).read_text()
        starttime = stat.rsplit(")", 1)[1].split()[19]
        location_id = "TESTID01"
        (self.runtime / "qubes-backup-location" / location_id).write_text(
            "{} {}\n{}\n".format(pid, starttime, location)
        )
        return location_id

    def restore(self, location):
        location_id = self.register(location)
        env = {
            "PATH": "/usr/bin:/bin",
            "XDG_RUNTIME_DIR": str(self.runtime),
            "TMPDIR": str(self.scratch_tmp),
            "TAR2QFILE_ARGV1": str(self.argv1),
        }
        return subprocess.run(
            ["/bin/bash", str(self.script), location_id],
            input="\n",
            env=env,
            capture_output=True,
            text=True,
            check=False,
        )

    def test_early_epipe_keeps_status_and_removes_fifo_directory(self):
        proc = self.restore("yes")
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertEqual(list(self.scratch_tmp.iterdir()), [])

    def test_location_with_surrounding_spaces_is_kept(self):
        location = self.root / " spaced backup "
        location.write_text("data")
        proc = self.restore(str(location))
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertEqual(self.argv1.read_text(), str(location))


class TestTemplateRepoQuery(ScratchTestCase):
    """qvm-template-repo-query must not glob the mirror URLs."""

    def test_urls_are_not_globbed(self):
        scratch_tmp = self.root / "scratch-tmp"
        scratch_tmp.mkdir()
        cwd = self.root / "cwd"
        cwd.mkdir()
        (cwd / "mirror1").write_text("")
        (cwd / "mirror2").write_text("")
        write_exe(
            self.bin / "dnf5",
            "#!/bin/sh\n"
            'case "$*" in\n'
            "  *'download --help'*) echo '--allmirrors' ;;\n"
            "  *download*) echo 'mirror? http://m1.invalid/a.rpm' ;;\n"
            "esac\n",
        )
        write_exe(
            self.bin / "curl",
            "#!/bin/sh\n"
            'while [ "$1" != -L ]; do shift; done\n'
            'echo "$2" >> "$CURL_URLS"\n'
            "exit 1\n",
        )
        script = self.script_copy(
            AGENT_DIR / "qubes-rpc" / "qvm-template-repo-query",
            "qvm-template-repo-query",
            [("/tmp/qvm-template-", "{}/qvm-template-".format(scratch_tmp))],
        )
        env = dict(
            os.environ,
            TMPDIR=str(scratch_tmp),
            PATH="{}:{}".format(self.bin, os.environ["PATH"]),
            CURL_URLS=str(self.root / "curl-urls"),
        )
        proc = subprocess.run(
            ["/usr/bin/bash", str(script), "download"],
            input="qubes-template-minimal\n---\n[repo]\nname=repo\n",
            cwd=str(cwd),
            env=env,
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(proc.returncode, 1, proc.stderr)
        urls = sorted((self.root / "curl-urls").read_text().split())
        self.assertEqual(urls, ["http://m1.invalid/a.rpm", "mirror?"])


class TestCopyToVmGnome(ScratchTestCase):
    """qvm-copy-to-vm.gnome must end the options for qfile-agent."""

    def test_double_dash_before_file_names(self):
        argv_log = self.root / "qrexec-client-vm-argv"
        check = write_exe(self.bin / "fs-tree-check", "#!/bin/sh\necho 0\n")
        client = write_exe(
            self.bin / "qrexec-client-vm",
            '#!/bin/sh\nprintf "%s\\n" "$@" > "$ARGV_LOG"\n',
        )
        script = self.script_copy(
            AGENT_DIR / "qubes-rpc" / "qvm-copy-to-vm.gnome",
            "qvm-copy-to-vm.gnome",
            [
                ("/usr/lib/qubes/qubes-fs-tree-check", check),
                ("/usr/lib/qubes/qrexec-client-vm", client),
            ],
        )
        subprocess.run(
            ["/bin/bash", str(script), "--ignore-symlinks"],
            cwd=str(self.root),
            env=dict(os.environ, ARGV_LOG=str(argv_log)),
            capture_output=True,
            text=True,
            check=True,
        )
        argv = argv_log.read_text().splitlines()
        index = argv.index("/usr/lib/qubes/qfile-agent")
        self.assertEqual(argv[index + 1 :], ["--", "--ignore-symlinks"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
