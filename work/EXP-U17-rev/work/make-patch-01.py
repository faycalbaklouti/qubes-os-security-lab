#!/usr/bin/env python3
import pathlib
import subprocess
import sys

WORK = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/EXP-U17-rev/work")
PATCH_DIR = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/EXP-U17-rev/patches")
WORK.mkdir(parents=True, exist_ok=True)
PATCH_DIR.mkdir(parents=True, exist_ok=True)

repo = WORK / "qubes-mgmt-salt"
if repo.exists():
    subprocess.run(["rm", "-rf", str(repo)], check=True)

subprocess.run([
    "git", "clone", "--no-hardlinks", "/srv/qubes-lab/repos/qubes-mgmt-salt", str(repo)
], check=True)
subprocess.run(["git", "-C", str(repo), "checkout", "-B", "fix/u17-01-unique-disp-mgmt", "origin/main"], check=True)

init_py = repo / "qubessalt" / "__init__.py"
src = init_py.read_text(encoding="utf-8")

old_imp = "import os\nimport shlex\n"
new_imp = "import os\nimport secrets\nimport shlex\n"
assert src.count(old_imp) == 1, "import block mismatch"
src = src.replace(old_imp, new_imp, 1)

old_alloc = """        name = 'disp-mgmt-{}'.format(self.vm.name)
        # name is limited to 31 chars
        if len(name) > 31:
            name = name[:31]
        try:
            dispvm = self.app.domains[name]
        except KeyError:
            dispvm = self.app.add_new_vm('DispVM',
                template=appvmtpl,
                label=appvmtpl.label,
                name=name)
            dispvm.features['internal'] = True
            dispvm.features['gui'] = False
            dispvm.netvm = None
            dispvm.auto_cleanup = True
        return_data = "NO RESULT"
        try:
            qrexec_policy(dispvm.name, self.vm.name, True)"""

new_alloc = """        # name is limited to 31 chars; always allocate a fresh DispVM so a
        # pre-existing domain or a concurrent run sharing a prefix is never
        # reused
        prefix = 'disp-mgmt-{}'.format(self.vm.name)[:22].rstrip('-')
        return_data = "NO RESULT"
        for _ in range(10):
            name = '{}-{}'.format(prefix, secrets.token_hex(4))
            try:
                dispvm = self.app.add_new_vm('DispVM',
                    template=appvmtpl,
                    label=appvmtpl.label,
                    name=name)
                break
            except qubesadmin.exc.QubesDaemonCommunicationError:
                raise
            except qubesadmin.exc.QubesException:
                self.app.domains.clear_cache()
                if name in self.app.domains:
                    continue
                raise
        else:
            raise qubesadmin.exc.QubesException(
                'Failed to allocate unique management DispVM name for {}'
                .format(self.vm.name))
        try:
            dispvm.features['internal'] = True
            dispvm.features['gui'] = False
            dispvm.netvm = None
            dispvm.auto_cleanup = True
            qrexec_policy(dispvm.name, self.vm.name, True)"""

assert src.count(old_alloc) == 1, "alloc block mismatch"
src = src.replace(old_alloc, new_alloc, 1)

old_clean = """                try:
                    dispvm.kill()
                except (qubesadmin.exc.QubesVMNotStartedError,
                        qubesadmin.exc.QubesDaemonNoResponseError):
                    pass"""

new_clean = """                try:
                    dispvm.kill()
                except qubesadmin.exc.QubesVMNotStartedError:
                    try:
                        del self.app.domains[dispvm.name]
                    except KeyError:
                        pass
                except (qubesadmin.exc.QubesVMNotFoundError,
                        qubesadmin.exc.QubesDaemonNoResponseError):
                    pass"""

assert src.count(old_clean) == 1, "clean block mismatch"
src = src.replace(old_clean, new_clean, 1)

init_py.write_text(src, encoding="utf-8")

msg = """qubessalt: create a fresh unique DispVM per salt_call()

ManageVM.salt_call() previously looked up self.app.domains[name] for
('disp-mgmt-' + vm.name)[:31] and reused whatever domain existed with
that name without checking its class, template, or network isolation.
A pre-existing untrusted domain with that name (for example an AppVM
planted during a paranoid-mode backup restore) or a concurrent qubesctl
run targeting two VMs sharing a 21-character prefix would receive
qubes.VMRootShell (user=root) into the target VM and its rendered Salt
pillars.

Always create a new DispVM with a random suffix within the 31-character
limit, retrying only when the candidate name already exists in
self.app.domains (so both R4.3 QubesValueError and R4.4
QubesVMAlreadyExistsError collisions retry while misconfigured-template
errors propagate immediately). Configure the DispVM inside the try
block and delete unstarted disposables in finally so failures before
start do not leak a VM.
"""

env = {
    "GIT_AUTHOR_NAME": "faycalbaklouti",
    "GIT_AUTHOR_EMAIL": "133955468+faycalbaklouti@users.noreply.github.com",
    "GIT_COMMITTER_NAME": "faycalbaklouti",
    "GIT_COMMITTER_EMAIL": "133955468+faycalbaklouti@users.noreply.github.com",
    "PATH": "/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin",
}
subprocess.run(["git", "-C", str(repo), "add", "qubessalt/__init__.py"], check=True, env=env)
subprocess.run(["git", "-C", str(repo), "-c", "commit.gpgsign=false", "commit", "-m", msg], check=True, env=env)

sha = subprocess.check_output(["git", "-C", str(repo), "rev-parse", "HEAD"], text=True).strip()
tree = subprocess.check_output(["git", "-C", str(repo), "rev-parse", "HEAD^{tree}"], text=True).strip()
parent = subprocess.check_output(["git", "-C", str(repo), "rev-parse", "HEAD^"], text=True).strip()

patch = subprocess.check_output(["git", "-C", str(repo), "format-patch", "-1", "--stdout", "HEAD"], text=True)
(PATCH_DIR / "finding-01-qubes-mgmt-salt.patch").write_text(patch, encoding="utf-8")
subprocess.run([
    "git", "-C", str(repo), "bundle", "create",
    str(PATCH_DIR / "finding-01-qubes-mgmt-salt.bundle"),
    "origin/main..HEAD"
], check=True)

print(f"COMMIT={sha}")
print(f"TREE={tree}")
print(f"PARENT={parent}")
print("=== PATCH ===")
print(patch)
