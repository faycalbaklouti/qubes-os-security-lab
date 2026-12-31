import os
import subprocess
import sys
import types

from common import Harness, export_tree, git, repo_path, tmpdir

SRC = "anaconda-src"
PATH = "pyanaconda/modules/users/installation.py"
PATCH_REPO = "qubes-anaconda"


class FakeUser:
    def __init__(self, name, groups):
        self.name = name
        self.groups = groups
        self.password = ""
        self.is_crypted = False
        self.lock = False
        self.homedir = ""
        self.shell = ""
        self.gecos = ""

    def get_uid(self):
        return None

    def get_gid(self):
        return None


def created_groups(source):
    calls = []
    users = types.ModuleType("pyanaconda.core.users")
    users.create_user = lambda **kw: calls.append(kw)
    stubs = {name: types.ModuleType(name) for name in (
        "pyanaconda", "pyanaconda.core", "pyanaconda.modules",
        "pyanaconda.modules.common", "pyanaconda.modules.common.task",
        "pyanaconda.anaconda_loggers")}
    stubs["pyanaconda.core.users"] = users
    stubs["pyanaconda.core"].users = users
    stubs["pyanaconda.modules.common.task"].Task = object
    stubs["pyanaconda.anaconda_loggers"].get_module_logger = (
        lambda name: types.SimpleNamespace(warning=print))
    saved = {k: sys.modules.get(k) for k in stubs}
    sys.modules.update(stubs)
    try:
        namespace = {"__name__": "installation_under_test"}
        exec(compile(source, PATH, "exec"), namespace)
        task = namespace["CreateUsersTask"](
            "/sysroot", [FakeUser("alice", []), FakeUser("bob", ["audio"]),
                         FakeUser("carol", ["wheel", "qubes"])])
        task.run()
    finally:
        for key, value in saved.items():
            if value is None:
                sys.modules.pop(key, None)
            else:
                sys.modules[key] = value
    return {c["username"]: c["groups"] for c in calls}


def main():
    h = Harness("qubes-anaconda: groups of users created by the installer")
    before = created_groups(git(SRC, "show", "HEAD~1:" + PATH))
    after = created_groups(git(SRC, "show", "HEAD:" + PATH))
    h.check("first user gets wheel and qubes",
            not {"wheel", "qubes"} <= set(before["alice"]),
            not {"wheel", "qubes"} <= set(after["alice"]))
    h.check("further user gets qubes",
            "qubes" not in before["bob"], "qubes" not in after["bob"])
    h.keep("further user does not get wheel",
           "wheel" not in before["bob"], "wheel" not in after["bob"])
    h.keep("requested groups are kept",
           "audio" in before["bob"], "audio" in after["bob"])
    h.keep("no group is added twice",
           before["carol"].count("qubes") == 1 and before["carol"].count("wheel") == 1,
           after["carol"].count("qubes") == 1 and after["carol"].count("wheel") == 1)
    tree = tmpdir("anaconda-")
    export_tree(SRC, "HEAD~1", tree)
    patch = os.path.join(repo_path(PATCH_REPO), "0048-Add-created-users-to-the-qubes-group.patch")
    applied = subprocess.run(["patch", "-p1", "-s", "-d", tree, "-i", patch]).returncode == 0
    with open(os.path.join(tree, PATH)) as f:
        same = f.read() == git(SRC, "show", "HEAD:" + PATH)
    h.once("patch 0048 applies to the tree of patches 0001 to 0047", applied)
    h.once("the patched file is the file tested above", same)
    spec = open(os.path.join(repo_path(PATCH_REPO), "anaconda.spec.in")).read()
    h.once("spec lists Patch0048", "Patch0048: 0048-Add-created-users-to-the-qubes-group.patch" in spec)
    h.note("the clock check of patch 0040 stays in the GUI date spoke: the text "
           "interface has no way to set the date, so a hard stop there would "
           "block the installation with no way out")
    h.finish()


if __name__ == "__main__":
    main()
