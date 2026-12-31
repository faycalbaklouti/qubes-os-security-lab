import glob
import os
import stat
import subprocess

from common import Harness, export_tree, tmpdir

REPO = "qubes-installer-qubes-os"

FAKE_RPM = """#!/bin/sh
case "$1" in
--checksig) printf '%s: %s\\n' "$2" "$(cat "$(dirname "$0")/mode")" ;;
--import) shift; printf '%s\\n' "$@" >> "$(dirname "$0")/imports" ;;
esac
exit 0
"""


def setup(ref):
    base = tmpdir("inst-")
    tree = os.path.join(base, "checkout")
    export_tree(REPO, ref, tree)
    script = os.path.join(tree, "scripts", "rpm_verify")
    with open(script) as f:
        text = f.read()
    rpmdb = os.path.join(base, "rpmdb")
    os.makedirs(rpmdb)
    with open(script, "w") as f:
        f.write(text.replace("/var/lib/rpm", rpmdb))
    for name in ("RPM-GPG-KEY-qubes-4.3-primary", "RPM-GPG-KEY-qubes-4.3-templates-community"):
        os.makedirs(os.path.join(base, "qubes-release"), exist_ok=True)
        open(os.path.join(base, "qubes-release", name), "w").close()
    fake = os.path.join(base, "bin")
    os.makedirs(fake)
    with open(os.path.join(fake, "rpm"), "w") as f:
        f.write(FAKE_RPM)
    os.chmod(os.path.join(fake, "rpm"), 0o755)
    pkg = os.path.join(base, "pkg.rpm")
    open(pkg, "w").close()
    return base, tree, fake, pkg


def run(base, fake, mode, argv, **env):
    with open(os.path.join(fake, "mode"), "w") as f:
        f.write(mode)
    imports = os.path.join(fake, "imports")
    if os.path.exists(imports):
        os.unlink(imports)
    environment = {"PATH": fake + ":" + os.environ["PATH"], **env}
    proc = subprocess.run(["/bin/sh"] + argv, capture_output=True, text=True,
                          env=environment)
    imported = open(imports).read().split() if os.path.exists(imports) else []
    return proc.returncode, imported


def phase(ref):
    base, tree, fake, pkg = setup(ref)
    script = os.path.join(tree, "scripts", "rpm_verify")
    res = {}
    res["missing"] = run(base, fake, "digests signatures OK",
                         [script, os.path.join(base, "none.rpm")])[0]
    res["new-signed"] = run(base, fake, "digests signatures OK", [script, pkg])[0]
    res["old-signed"] = run(base, fake, "rsa sha1 (md5) pgp md5 OK", [script, pkg])[0]
    res["unsigned"] = run(base, fake, "digests OK", [script, pkg])[0]
    res["unsigned-no-sign"] = run(base, fake, "digests OK", [script, pkg], NO_SIGN="1")[0]
    imported = run(base, fake, "digests signatures OK",
                   [os.path.join(tree, "rpm_verify"), pkg])[1]
    res["key-dirs"] = {os.path.dirname(os.path.normpath(p)) for p in imported}
    res["tree"] = tree
    res["base"] = base
    ks = glob.glob(os.path.join(tree, "conf", "iso-*online*.ks"))
    res["http"] = sum(open(f).read().count("http://yum.qubes-os.org/") for f in ks)
    res["https"] = sum(open(f).read().count("https://yum.qubes-os.org/") for f in ks)
    return res


def main():
    h = Harness("qubes-installer-qubes-os: rpm_verify and online kickstarts")
    before = phase("origin/main")
    after = phase("HEAD")
    h.check("missing file makes rpm_verify fail",
            before["missing"] == 0, after["missing"] == 0)
    h.check("package signed per rpm 4.14 output passes (digests signatures OK)",
            before["new-signed"] != 0, after["new-signed"] != 0)
    h.keep("package signed per old rpm output passes (pgp)",
           before["old-signed"] == 0, after["old-signed"] == 0)
    h.keep("unsigned package is refused",
           before["unsigned"] != 0, after["unsigned"] != 0)
    h.check("NO_SIGN=1 accepts an unsigned package under /bin/sh",
            before["unsigned-no-sign"] != 0, after["unsigned-no-sign"] != 0)
    h.check("top-level rpm_verify symlink imports keys from outside the checkout",
            before["key-dirs"] != {os.path.join(before["tree"], "qubes-release")},
            after["key-dirs"] != {os.path.join(after["tree"], "qubes-release")})
    h.check("online kickstarts fetch yum.qubes-os.org over plain http",
            before["http"] > 0, after["http"] > 0)
    h.keep("online kickstarts still name yum.qubes-os.org",
           before["http"] + before["https"] > 0, after["https"] > 0)
    h.finish()


if __name__ == "__main__":
    main()
