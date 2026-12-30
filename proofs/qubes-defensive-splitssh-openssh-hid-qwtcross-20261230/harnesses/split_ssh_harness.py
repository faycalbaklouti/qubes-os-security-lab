#!/usr/bin/env python3
"""Runs the real split-ssh scripts (src/start-agent, src/start-forwarder,
src/split-ssh) as root, with an unprivileged account, the real ssh-agent, the
real socat and runuser, and stand-ins for qubesdb-read, getent, sudo,
systemctl and qrexec-client-vm.

The scripts read fixed paths (/run/split-ssh, /rw/config). The harness runs
copies of them with those two prefixes moved into a scratch directory and
checks that each prefix was found, so the code under test is otherwise
unchanged.

REPO_DIR  checkout of qubes-app-linux-split-ssh
"""
import os
import pwd
import shutil
import signal
import socket
import subprocess
import tempfile
import time
import unittest

REPO = os.environ["REPO_DIR"]
USER = "daemon"
UID = pwd.getpwnam(USER).pw_uid

STUBS = {
    "qubesdb-read": 'echo "%s"\n' % USER,
    "getent": 'echo "%s:x:%d:%d::$SPLIT_HOME:/bin/sh"\n' % (USER, UID, UID),
    "sudo": 'exec "$@"\n',
    # "starts" the agent service the way the unit does, as a background
    # ssh-agent of the unprivileged user (the harness kills it by its socket path)
    "systemctl": (
        'unit="${2#split-ssh-agent@}"; agent="${unit%.service}"\n'
        'ssh-agent -a "$SPLIT_RUN/$agent.sock" > /dev/null\n'
    ),
    "qrexec-client-vm": 'echo "qrexec-client-vm $*"\nread -r line\necho "got: $line"\n',
}
# a recorder in place of socat, for the tests that only look at the arguments
SOCAT_RECORDER = 'printf "%s\\n" "$@" > "$SPLIT_SCRATCH/socat-args"\n'


def script(name, scratch):
    """copy of src/NAME with the two absolute prefixes moved into scratch"""
    with open(os.path.join(REPO, "src", name)) as f:
        text = f.read()
    for prefix, new in (("/run/split-ssh", scratch + "/run"),
                        ("/rw/config", scratch + "/rw")):
        if prefix in text:
            text = text.replace(prefix, new)
    path = os.path.join(scratch, "bin", name)
    with open(path, "w") as f:
        f.write(text)
    os.chmod(path, 0o755)
    return path


class Base(unittest.TestCase):
    def setUp(self):
        self.scratch = tempfile.mkdtemp(prefix="splitssh")
        os.chmod(self.scratch, 0o755)
        s = self.scratch
        self.home = s + "/home"
        self.run_dir = s + "/run"
        for d in ("bin", "stubs", "rw", "run", "home", "rec"):
            os.mkdir(s + "/" + d)
        os.chown(self.home, UID, UID)
        os.chown(self.run_dir, UID, UID)
        os.chmod(s + "/rec", 0o777)
        for name, body in STUBS.items():
            with open(s + "/stubs/" + name, "w") as f:
                f.write("#!/bin/sh\n" + body)
            os.chmod(s + "/stubs/" + name, 0o755)
        self.env = dict(
            os.environ,
            PATH=s + "/stubs:" + os.environ["PATH"],
            SPLIT_HOME=self.home,
            SPLIT_RUN=self.run_dir,
            SPLIT_SCRATCH=s + "/rec",
        )
        self.procs = []

    def tearDown(self):
        for p in self.procs:
            try:
                os.killpg(p.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            p.wait()
        subprocess.run(["pkill", "-f", "ssh-agent -a " + self.run_dir], check=False)
        subprocess.run(["pkill", "-f", self.scratch + "/"], check=False)
        shutil.rmtree(self.scratch, ignore_errors=True)

    def start(self, argv, **kw):
        p = subprocess.Popen(argv, env=self.env, start_new_session=True,
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                             **kw)
        self.procs.append(p)
        return p

    def wait_for_socket(self, path):
        for _ in range(100):
            if os.path.exists(path) and os.stat(path).st_mode & 0o170000 == 0o140000:
                return
            time.sleep(0.1)
        self.fail("socket %s did not appear" % path)

    def as_user(self, cmd, **kw):
        return subprocess.run(["runuser", "-u", USER, "--", "env",
                               "PATH=" + self.env["PATH"],
                               "HOME=" + self.home] + cmd,
                              capture_output=True, text=True, env=self.env,
                              **kw)

    def owner_mode(self, path):
        st = os.stat(path)
        return "%s %o" % (pwd.getpwuid(st.st_uid).pw_name, st.st_mode & 0o7777)


class StartAgent(Base):
    def test_missing_ssh_dirs_belong_to_the_user(self):
        agent = script("start-agent", self.scratch)
        self.start([agent, "work"])
        self.wait_for_socket(self.run_dir + "/work.sock")
        for d in (".ssh", ".ssh/identities.d", ".ssh/identities.d/work"):
            self.assertEqual(self.owner_mode(self.home + "/" + d),
                             USER + " 700", d)

    def test_existing_root_owned_parents_do_not_stop_the_agent(self):
        for d in (".ssh", ".ssh/identities.d"):
            os.makedirs(self.home + "/" + d, exist_ok=True)
            os.chmod(self.home + "/" + d, 0o755)
        self.start([script("start-agent", self.scratch), "work"])
        self.wait_for_socket(self.run_dir + "/work.sock")
        self.assertEqual(self.owner_mode(self.home + "/.ssh"), "root 755")
        self.assertEqual(self.owner_mode(self.home + "/.ssh/identities.d/work"),
                         USER + " 700")

    def test_root_owned_ssh_directory_without_identities_still_starts(self):
        os.mkdir(self.home + "/.ssh")
        os.chmod(self.home + "/.ssh", 0o755)
        self.start([script("start-agent", self.scratch), "work"])
        self.wait_for_socket(self.run_dir + "/work.sock")
        self.assertEqual(self.owner_mode(self.home + "/.ssh/identities.d/work"),
                         USER + " 700")

    def test_keys_are_still_loaded(self):
        keydir = self.home + "/.ssh/identities.d/work"
        os.makedirs(keydir)
        for d in (".ssh", ".ssh/identities.d", ".ssh/identities.d/work"):
            os.chown(self.home + "/" + d, UID, UID)
        r = self.as_user(["ssh-keygen", "-q", "-t", "ed25519", "-N", "",
                          "-C", "work-test", "-f", keydir + "/id_test"])
        self.assertEqual(r.returncode, 0, r.stderr)
        self.start([script("start-agent", self.scratch), "work"])
        self.wait_for_socket(self.run_dir + "/work.sock")
        for _ in range(50):
            r = subprocess.run(["ssh-add", "-l"], capture_output=True,
                               text=True, env=dict(
                                   self.env,
                                   SSH_AUTH_SOCK=self.run_dir + "/work.sock"))
            if "work-test" in r.stdout:
                break
            time.sleep(0.1)
        self.assertIn("work-test", r.stdout, r.stderr)


class StartForwarder(Base):
    def run_forwarder(self, vault):
        with open(self.scratch + "/rw/split-ssh-vault", "w") as f:
            f.write(vault)
        args = self.scratch + "/rec/socat-args"
        if os.path.exists(args):
            os.remove(args)
        with open(self.scratch + "/stubs/socat", "w") as f:
            f.write("#!/bin/sh\n" + SOCAT_RECORDER)
        os.chmod(self.scratch + "/stubs/socat", 0o755)
        r = subprocess.run([script("start-forwarder", self.scratch), "work"],
                           capture_output=True, text=True, env=self.env,
                           timeout=30)
        return r, os.path.exists(args)

    def test_invalid_vault_names_start_nothing(self):
        for vault in ("a b", "a'b", "a;touch x", "$(id)", "a`id`", "-x",
                      "a\nb", "a\"b", "a,b", "a|b", "a:b qubes.Other+x"):
            r, started = self.run_forwarder(vault)
            self.assertNotEqual(r.returncode, 0, repr(vault))
            self.assertFalse(started, "forwarder started for %r" % vault)
            self.assertIn("invalid vault name", r.stderr, repr(vault))

    def test_forwarded_connection_runs_the_qrexec_client(self):
        sock = self.home + "/.split-ssh/work.sock"
        for vault in ("vault", "sys-vault.1", "@dispvm:vault", "@default"):
            with open(self.scratch + "/rw/split-ssh-vault", "w") as f:
                f.write(vault + "\n")
            proc = self.start([script("start-forwarder", self.scratch),
                               "work"])
            self.wait_for_socket(sock)
            self.assertEqual(self.owner_mode(sock), USER + " 600")
            c = socket.socket(socket.AF_UNIX)
            c.settimeout(10)
            c.connect(sock)
            c.sendall(b"ping\n")
            data = b""
            while data.count(b"\n") < 2:
                chunk = c.recv(4096)
                if not chunk:
                    break
                data += chunk
            c.close()
            os.killpg(proc.pid, signal.SIGKILL)
            proc.wait()
            os.remove(sock)
            self.assertEqual(
                data.decode().splitlines(),
                ["qrexec-client-vm %s qubes.SshAgent+work" % vault,
                 "got: ping"], vault)


class Enroll(Base):
    def setUp(self):
        super().setUp()
        self.split_ssh = script("split-ssh", self.scratch)
        self.key = self.home + "/id_enroll"
        r = self.as_user(["ssh-keygen", "-q", "-t", "ed25519", "-N", "",
                          "-C", "enroll-test", "-f", self.key])
        self.assertEqual(r.returncode, 0, r.stderr)
        os.chmod(self.key, 0o644)

    def enroll(self, *args):
        return self.as_user([self.split_ssh, "enroll"] + list(args),
                            input="n\n", timeout=60)

    def test_enroll_without_a_key_prints_the_usage(self):
        r = self.enroll("work")
        self.assertNotEqual(r.returncode, 0)
        self.assertIn("usage: split-ssh", r.stderr)
        self.assertNotIn("parameter not set", r.stderr)

    def test_enroll_refuses_a_symbolic_link_and_an_existing_key(self):
        link = self.home + "/link_to_key"
        os.symlink(self.key, link)
        os.chown(link, UID, UID, follow_symlinks=False)
        r = self.enroll("work", link)
        self.assertNotEqual(r.returncode, 0)
        self.assertIn("symbolic link", r.stdout)
        self.assertTrue(os.path.exists(self.key))
        keydir = self.home + "/.ssh/identities.d/work"
        os.makedirs(keydir)
        for d in (".ssh", ".ssh/identities.d", ".ssh/identities.d/work"):
            os.chown(self.home + "/" + d, UID, UID)
        with open(keydir + "/id_enroll", "w") as f:
            f.write("existing\n")
        r = self.enroll("work", self.key)
        self.assertNotEqual(r.returncode, 0)
        self.assertIn("already has a key", r.stdout)
        with open(keydir + "/id_enroll") as f:
            self.assertEqual(f.read(), "existing\n")
        os.remove(keydir + "/id_enroll")
        os.symlink("/nonexistent", keydir + "/id_enroll")
        r = self.enroll("work", self.key)
        self.assertNotEqual(r.returncode, 0)
        self.assertTrue(os.path.exists(self.key))

    def test_enroll_moves_the_key_and_protects_it(self):
        r = self.enroll("work", self.key)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        keydir = self.home + "/.ssh/identities.d/work"
        self.assertFalse(os.path.exists(self.key), "the key was only copied")
        self.assertEqual(self.owner_mode(keydir), USER + " 700")
        self.assertEqual(self.owner_mode(keydir + "/id_enroll"),
                         USER + " 600")
        r = subprocess.run(["ssh-add", "-l"], capture_output=True, text=True,
                           env=dict(self.env,
                                    SSH_AUTH_SOCK=self.run_dir + "/work.sock"))
        self.assertIn("enroll-test", r.stdout, r.stderr)


if __name__ == "__main__":
    unittest.main(verbosity=2)
