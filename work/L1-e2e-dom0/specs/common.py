import json, sys

BUILD_SCRIPT = open("/tmp/opencode/completion-20261212/L1/specs/build-core-dom0.sh").read()

ENV = ("Bare-metal Qubes OS 4.3.2 test machine (Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, 32 GiB), "
       "dom0 stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin/qubes-core-admin-client 4.3.36, "
       "qubes-core-qrexec-dom0 4.3.15; test qubes based on fedora-44-xfce.")


def core_build(before_ref, before_rpm, before_sha, after_ref, after_rpm, after_sha, note=""):
    return f"""# Packages built the way they ship: rpmbuild of rpm_spec/core-dom0.spec.in in a Fedora 41
# container (the dom0 release) that has the qubes-core-dom0 build dependencies.
# Check of the method: rebuilding tag v4.3.53 this way gives the same file digests as the signed
# qubes-core-dom0-4.3.53-1.fc41.noarch.rpm from yum.qubes-os.org (all files except .pyc and docs).
{note}
before: {before_ref}
  {before_rpm}  sha256 {before_sha}
after:  {after_ref}
  {after_rpm}  sha256 {after_sha}
restore: qubes-core-dom0-4.3.53-1.fc41.noarch.rpm (signed, yum.qubes-os.org r4.3 current)  sha256 a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6

# install step used in dom0 for each arm (inside the test host's lock):
rpm -Uvh --oldpackage --replacepkgs <rpm>; systemctl restart qubesd
# restore step: the same with the signed stock RPM, then rpm -V qubes-core-dom0

$ cat build-core-dom0.sh
{BUILD_SCRIPT}"""


def write(name, spec):
    json.dump(spec, open(f"/tmp/opencode/completion-20261212/L1/specs/{name}.json", "w"), indent=1)
