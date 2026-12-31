import grp
import hashlib
import os
import pwd
import subprocess
import sys
import types
import urllib.request
from unittest import mock

from common import WORK, Harness, export_tree, repo_path, tmpdir

REPO = "qubes-initial-setup"
TARBALL_URL = "https://ftp.qubes-os.org/distfiles/initial-setup-0.3.101.tar.gz"
PATCHES = ("0001-Move-actual-setup-to-a-separate-task.patch",
           "0002-Add-ProgressSpoke.patch",
           "0003-Fix-checking-if-users-groups-are-already-configured-.patch")


class Value:
    def __init__(self, value):
        self._value = value

    def unpack(self):
        return self._value


def tarball(tmp):
    path = os.path.join(WORK, "src", "is.tgz")
    if not os.path.exists(path):
        path = os.path.join(tmp, "is.tgz")
        urllib.request.urlretrieve(TARBALL_URL, path)
    with open(path, "rb") as f, open(repo_path(REPO) + "/initial-setup-0.3.101.tar.gz.sha512") as s:
        assert hashlib.sha512(f.read()).hexdigest() == s.read().split()[0]
    return path


def spoke_source(ref):
    tmp = tmpdir("is-")
    patches = os.path.join(tmp, "patches")
    export_tree(REPO, ref, patches)
    src = os.path.join(tmp, "src")
    os.makedirs(src)
    subprocess.run(["tar", "xzf", tarball(tmp), "--strip-components=1", "-C", src], check=True)
    for name in PATCHES:
        subprocess.run(["patch", "-p1", "-s", "-d", src, "-i", os.path.join(patches, name)], check=True)
    with open(os.path.join(src, "initial_setup/gui/spokes/setup_progress.py")) as f:
        return f.read()


def flags(source, groups, users, existing_groups, existing_users):
    proxy = types.SimpleNamespace(
        Groups=[{"name": Value(g)} for g in groups],
        Users=[{"name": Value(u)} for u in users],
        IsRootPasswordSet=False)

    class Spoke:
        builder = mock.MagicMock()

        def __init__(self, data, storage, payload):
            pass

    names = ["gi", "gi.repository", "initial_setup", "initial_setup.gui",
             "initial_setup.gui.hubs", "pyanaconda", "pyanaconda.core",
             "pyanaconda.core.i18n", "pyanaconda.core.product",
             "pyanaconda.core.configuration", "pyanaconda.core.configuration.anaconda",
             "pyanaconda.core.constants", "pyanaconda.modules",
             "pyanaconda.modules.common", "pyanaconda.modules.common.constants",
             "pyanaconda.modules.common.constants.services",
             "pyanaconda.ui", "pyanaconda.ui.common", "pyanaconda.ui.gui",
             "pyanaconda.ui.gui.spokes", "pyanaconda.ui.gui.utils"]
    stubs = {n: mock.MagicMock() for n in names}
    stubs["pyanaconda.ui.common"].FirstbootOnlySpokeMixIn = type("Mixin", (), {})
    stubs["pyanaconda.ui.gui.spokes"].StandaloneSpoke = Spoke
    stubs["pyanaconda.modules.common.constants.services"].USERS.get_proxy.return_value = proxy

    def getgrnam(name):
        if name not in existing_groups:
            raise KeyError(name)

    def getpwnam(name):
        if name not in existing_users:
            raise KeyError(name)

    with mock.patch.dict(sys.modules, stubs), \
            mock.patch.object(grp, "getgrnam", getgrnam), \
            mock.patch.object(pwd, "getpwnam", getpwnam):
        namespace = {"__name__": "setup_progress_under_test"}
        exec(compile(source, "setup_progress.py", "exec"), namespace)
        spoke = namespace["ProgressSpoke"](None, None, None)
    return spoke._groups_already_configured, spoke._users_already_configured


def main():
    h = Harness("qubes-initial-setup: users and groups already configured")
    before = spoke_source("origin/main")
    after = spoke_source("HEAD")
    case = dict(groups=["qubes", "audit"], users=["alice", "bob"],
                existing_groups={"qubes"}, existing_users={"alice"})
    b = flags(before, **case)
    a = flags(after, **case)
    h.check("partly present groups are not treated as configured",
            b[0], a[0])
    h.check("partly present users are not treated as configured",
            b[1], a[1])
    case = dict(groups=["qubes", "audit"], users=["alice", "bob"],
                existing_groups={"qubes", "audit"}, existing_users={"alice", "bob"})
    h.keep("all present groups and users are treated as configured",
           flags(before, **case) == (True, True), flags(after, **case) == (True, True))
    case = dict(groups=[], users=[], existing_groups=set(), existing_users=set())
    h.keep("nothing requested is not treated as configured",
           flags(before, **case) == (False, False), flags(after, **case) == (False, False))
    h.finish()


if __name__ == "__main__":
    main()
