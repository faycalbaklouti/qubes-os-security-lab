#!/usr/bin/env python3
"""Checks the changes to qubes-openssh against the real sources.

setUpClass takes openssh-9.3p1.tar.gz (OPENSSH_TARBALL, else downloaded and
checked against the signature and the key that the repository ships), applies
the Fedora patch series of openssh.spec.in in its order with patch --fuzz=0,
so a hunk with a wrong line count or context fails here. The text of
sanitize_pkcs11_provider() is then cut out of the patched ssh-agent.c and
run by openssh_sanitize_driver.c under AddressSanitizer and UBSan.
ssh-host-keys-migration.sh runs as root against stand-ins for sshd.

REPO_DIR         checkout of qubes-openssh
OPENSSH_TARBALL  openssh-9.3p1.tar.gz (optional)
"""
import os
import re
import shutil
import subprocess
import tempfile
import unittest
import urllib.request

REPO = os.environ["REPO_DIR"]
HERE = os.path.dirname(os.path.abspath(__file__))
MIRROR = "https://cdn.openbsd.org/pub/OpenBSD/OpenSSH/portable/"
TARBALL = "openssh-9.3p1.tar.gz"


def run(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, **kw)


def fetch_tarball(dest):
    given = os.environ.get("OPENSSH_TARBALL")
    if given:
        return given
    for name in (TARBALL, TARBALL + ".asc"):
        urllib.request.urlretrieve(MIRROR + name, os.path.join(dest, name))
    r = run(["gpgv", "--keyring", os.path.join(REPO, "gpgkey-736060BA.gpg"),
             os.path.join(dest, TARBALL + ".asc"), os.path.join(dest, TARBALL)])
    assert r.returncode == 0, r.stderr
    return os.path.join(dest, TARBALL)


def patch_order(spec):
    """(file, -pN) of every %patch of %prep in order, without pam_ssh_agent_auth"""
    files = dict(re.findall(r"^Patch(\d+):\s*(\S+)", spec, re.M))
    prep = spec[spec.index("%prep"):spec.index("%build")]
    return [(files[n], level) for n, level
            in re.findall(r"^%patch -P (\d+) (-p\d)", prep, re.M)
            if not 300 <= int(n) < 400]


class OpenSSH(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.work = tempfile.mkdtemp(prefix="openssh")
        tarball = fetch_tarball(cls.work)
        src = cls.src = cls.work + "/src"
        os.mkdir(src)
        r = run(["tar", "xzf", tarball, "-C", src, "--strip-components=1"])
        assert r.returncode == 0, r.stderr
        with open(REPO + "/openssh.spec.in") as f:
            series = patch_order(f.read())
        for name, level in series:
            r = run(["patch", level, "--fuzz=0", "--no-backup-if-mismatch",
                     "--silent", "-i", os.path.join(REPO, name)], cwd=src)
            assert r.returncode == 0, "%s: %s%s" % (name, r.stdout, r.stderr)
        cls.series_length = len(series)

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls.work, ignore_errors=True)

    def test_every_patch_of_the_series_applies_without_fuzz(self):
        self.assertGreater(self.series_length, 40)

    def test_pkcs11_provider_checks(self):
        with open(self.src + "/ssh-agent.c") as f:
            text = f.read()
        m = re.search(r"static char \*\nsanitize_pkcs11_provider\(.*?\n}\n",
                      text, re.S)
        self.assertIsNotNone(m)
        build = self.work + "/build"
        os.mkdir(build)
        shutil.copy(os.path.join(HERE, "openssh_sanitize_driver.c"), build)
        with open(build + "/sanitize.c", "w") as f:
            f.write(m.group(0))
        r = run(["gcc", "-g", "-O1", "-Wall", "-Wextra", "-Werror",
                 "-Wno-unused-function", "-fsanitize=address,undefined",
                 "-fno-sanitize-recover=all", "-D_GNU_SOURCE", "-I.",
                 "openssh_sanitize_driver.c", "-o", "driver"], cwd=build)
        self.assertEqual(r.returncode, 0, r.stderr)
        for d in ("lib", "other"):
            os.makedirs("%s/files/%s" % (build, d))
            open("%s/files/%s/p11.so" % (build, d), "w").close()
        r = run(["./driver", build + "/files"], cwd=build,
                env=dict(os.environ, ASAN_OPTIONS="detect_leaks=1"))
        print("\n".join("    " + line for line in
                        (r.stdout + r.stderr).splitlines()))
        self.assertEqual(r.returncode, 0)


class MigrationScript(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.mkdtemp(prefix="keys")
        self.keys = [self.dir + "/dir with space/ssh_host_rsa_key",
                     self.dir + "/ssh_host_ed25519_key"]
        os.mkdir(self.dir + "/dir with space")
        for key, mode in zip(self.keys, (0o660, 0o644)):
            open(key, "w").close()
            os.chmod(key, mode)
            os.chown(key, 12345, 12345)
        os.mkdir(self.dir + "/bin")
        with open(self.dir + "/bin/sshd", "w") as f:
            f.write("#!/bin/sh\n")
            for key, mode in zip(self.keys, ("0660", "0644")):
                f.write("echo \"Permissions %s for '%s' are too open.\"\n"
                        % (mode, key))
            f.write("exit 255\n")
        os.chmod(self.dir + "/bin/sshd", 0o755)

    def tearDown(self):
        shutil.rmtree(self.dir, ignore_errors=True)

    def test_keys_become_root_only_even_with_a_space_in_the_path(self):
        r = run(["bash", REPO + "/ssh-host-keys-migration.sh"],
                env=dict(os.environ, PATH=self.dir + "/bin:" + os.environ["PATH"]))
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        for key in self.keys:
            st = os.stat(key)
            self.assertEqual((st.st_uid, st.st_gid, st.st_mode & 0o7777),
                             (0, 0, 0o600), key)


if __name__ == "__main__":
    unittest.main(verbosity=2)
