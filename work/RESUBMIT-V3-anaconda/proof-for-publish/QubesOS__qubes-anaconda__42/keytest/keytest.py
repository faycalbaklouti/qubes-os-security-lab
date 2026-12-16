#!/usr/bin/python3
"""Run the installer's own key import against a scratch root and list the keys it leaves.

Runs inside a Fedora 41 container that has the anaconda-core RPM under test
installed. For each qubes-release RPM given, it builds a root with rpm and that
qubes-release (the Fedora release and key packages removed, as qubes-release
obsoletes them in dom0), empties the root's RPM keyring, then does what Anaconda does at
the end of an installation: ImportRPMKeysTask with the Qubes profile's
default_rpm_gpg_keys, and after it the packaged post-script 50-qubes.ks when
the package under test ships one (run by Anaconda's own script class).
"""
import glob
import logging
import os
import shutil
import subprocess
import sys
import warnings

warnings.simplefilter("ignore")
logging.basicConfig(stream=sys.stdout, level=logging.WARNING, format="    %(levelname)s:%(name)s:%(message)s")
logging.getLogger("anaconda.modules.payloads.payload.dnf.installation").setLevel(logging.INFO)

from pykickstart.constants import KS_SCRIPT_POST  # noqa: E402
from pyanaconda.core.configuration.anaconda import conf  # noqa: E402
from pyanaconda.kickstart import AnacondaInternalScript, AnacondaKSHandler, AnacondaKSParser  # noqa: E402
from pyanaconda.modules.payloads.payload.dnf.installation import ImportRPMKeysTask  # noqa: E402

POST_SCRIPTS = "/usr/share/anaconda/post-scripts"
KEYS_QUERY = ["-qa", "gpg-pubkey", "--qf", "%{VERSION}  %{SUMMARY}\n"]


def sh(*cmd):
    return subprocess.run(cmd, check=True, capture_output=True, text=True).stdout


def keys(root):
    return sorted(sh("rpm", "--root", root, *KEYS_QUERY).splitlines())


def make_root(base, release_rpm, root):
    shutil.copytree(base, root, symlinks=True)
    sh("rpm", "--root", root, "-i", "--nodeps", "--replacefiles", "--force", "--nosignature", release_rpm)
    for key in sh("rpm", "--root", root, "-qa", "gpg-pubkey").split():
        sh("rpm", "--root", root, "-e", key)


def run_packaged_key_script(root):
    path = os.path.join(POST_SCRIPTS, "50-qubes.ks")
    if not os.path.exists(path):
        print("  50-qubes.ks: not shipped by this package")
        return
    handler = AnacondaKSHandler()
    AnacondaKSParser(handler, scriptClass=AnacondaInternalScript).readKickstartFromString(
        open(path).read(), reset=False
    )
    for script in handler.scripts:
        if script.type == KS_SCRIPT_POST:
            print("  50-qubes.ks: running its %post in the root:", script.script.strip())
            script.run(root)


def main():
    base, expected_arg, release_rpms = sys.argv[1], sys.argv[2], sys.argv[3:]
    expected = dict(item.split("=") for item in expected_arg.split(";"))
    print("package under test:", sh("rpm", "-q", "anaconda-core").strip())
    print("packaged post-scripts:", " ".join(sorted(os.path.basename(p) for p in glob.glob(POST_SCRIPTS + "/*ks"))))
    conf.set_from_profile("qubesos")
    print("default_rpm_gpg_keys in the installed Qubes profile:")
    for key in conf.payload.default_rpm_gpg_keys:
        print("   ", key)
    failed = False
    for number, release_rpm in enumerate(release_rpms):
        root = "/mnt/root%d" % number
        make_root(base, release_rpm, root)
        version_id = [line for line in open(root + "/etc/os-release") if line.startswith("VERSION_ID=")][0].strip()
        print("\n=== root with", os.path.basename(release_rpm), "(%s)" % version_id)
        print("  key files:", " ".join(sorted(os.listdir(root + "/etc/pki/rpm-gpg"))))
        print("  keys before:", keys(root) or "none")
        print("  ImportRPMKeysTask:")
        ImportRPMKeysTask(sysroot=root, gpg_keys=conf.payload.default_rpm_gpg_keys).run()
        run_packaged_key_script(root)
        found = keys(root)
        print("  keys after:")
        for line in found:
            print("    " + line)
        want = sorted(expected[version_id.split("=")[1]].split(","))
        got = sorted(line.split()[0] for line in found)
        ok = got == want
        failed = failed or not ok
        print("  RESULT %s: %s (expected exactly %s)" % (version_id, "PASS" if ok else "FAIL", " ".join(want)))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
