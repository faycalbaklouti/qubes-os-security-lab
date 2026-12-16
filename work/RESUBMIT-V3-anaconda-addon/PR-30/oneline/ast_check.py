import ast, hashlib, subprocess, sys

REPO = "/srv/lanes/RESUBMIT-V3-anaconda-addon/tmp/wt-oneline"
PATH = "org_qubes_os_initial_setup/gui/spokes/qubes_os.py"
OLD = "10761f1d38a72fb4e28b0c4fc748de4ecdbb5215"


def tree(rev):
    src = subprocess.check_output(["git", "-C", REPO, "show", rev + ":" + PATH])
    return ast.dump(ast.parse(src), include_attributes=False)


old, new = tree(OLD), tree("HEAD")
print("python", sys.version.split()[0])
print("old head", OLD, "ast.dump sha256", hashlib.sha256(old.encode()).hexdigest())
print("new head", subprocess.check_output(["git", "-C", REPO, "rev-parse", "HEAD"]).decode().strip(),
      "ast.dump sha256", hashlib.sha256(new.encode()).hexdigest())
print("ast.dump equal:", old == new)
