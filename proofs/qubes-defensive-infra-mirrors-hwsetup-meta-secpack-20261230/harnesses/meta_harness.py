#!/usr/bin/env python3
"""Checks of qubes-meta-packages: the RPM scriptlets and the Arch packaging.

REPO_DIR is a checkout of qubes-meta-packages. The VM and dom0 RPM packages
are built with rpmbuild, the scriptlets of the built packages are read back
with rpm and run with stand-ins for rpm, systemd-run, timeout and sleep that
record what the scriptlet asks for. The functions of the Arch PKGBUILD and
install script are run in a scratch root. Exit status 0 only when every
check passes.
"""
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

REPO = pathlib.Path(os.environ["REPO_DIR"]).resolve()
TMP = pathlib.Path(tempfile.mkdtemp(prefix="meta-harness"))
FAILED = []
RUNAWAY_LIMIT = 60

FAKE_RPM = """#!/bin/sh
n=$(cat "$FAKE_STATE/count" 2>/dev/null || echo 0)
n=$((n + 1))
echo "$n" > "$FAKE_STATE/count"
echo "rpm $*" >> "$FAKE_LOG"
if [ "$n" -ge %d ]; then
    touch "$FAKE_STATE/runaway"
    case "$1" in -q) exit 1 ;; *) exit 0 ;; esac
fi
case "$1" in
    -q) [ -e "$FAKE_STATE/key-$2" ] ;;
    -e) if [ -e "$FAKE_STATE/key-$2" ]; then rm "$FAKE_STATE/key-$2"; else exit 1; fi ;;
    --import) : ;;
esac
""" % RUNAWAY_LIMIT


def check(name, ok, detail=""):
    detail = str(detail).replace(str(TMP), "<tmp>")
    print(("ok   " if ok else "FAIL ") + name + (" -- " + detail if detail and not ok else ""))
    if not ok:
        FAILED.append(name)


def run(cmd, **kwargs):
    return subprocess.run(cmd, capture_output=True, text=True, **kwargs)


def build(kind):
    top = TMP / f"rpm-{kind}"
    (top / "SOURCES").mkdir(parents=True)
    name = f"qubes-{kind}-meta-packages"
    tarball = top / "SOURCES" / f"{name}-4.4.0.tar.gz"
    run(["tar", "--exclude=.git", "--transform", f"s,^\\.,{name}-4.4.0,", "-czf", str(tarball), "-C", str(REPO), "."], check=True)
    spec = (REPO / "rpm_spec" / f"{name}.spec.in").read_text().replace("@VERSION@", "4.4.0").replace("@CHANGELOG@", "")
    (top / f"{name}.spec").write_text(spec)
    res = run(["rpmbuild", "--define", f"_topdir {top}", "--nodeps", "-bb", str(top / f"{name}.spec")])
    return top, res


def scriptlet(rpm_path, tag):
    return run(["rpm", "-qp", "--qf", "%{" + tag + "}", str(rpm_path)]).stdout


def run_scriptlet(script, arg, keys_present=()):
    state = TMP / "state"
    shutil.rmtree(state, ignore_errors=True)
    state.mkdir()
    for key in keys_present:
        (state / f"key-{key}").touch()
    log = TMP / "log"
    log.write_text("")
    bins = TMP / "bin"
    bins.mkdir(exist_ok=True)
    programs = {
        "rpm": FAKE_RPM,
        "systemd-run": '#!/bin/sh\nwhile case "$1" in --*) true ;; *) false ;; esac; do shift; done\nexec "$@"\n',
        "timeout": '#!/bin/sh\nshift\nexec "$@"\n',
        "sleep": "#!/bin/sh\nexit 0\n",
    }
    for name, body in programs.items():
        (bins / name).write_text(body)
        (bins / name).chmod(0o755)
    env = dict(os.environ, PATH=f"{bins}:{os.environ['PATH']}", FAKE_STATE=str(state), FAKE_LOG=str(log))
    res = run(["/bin/sh", "-c", script, "scriptlet", str(arg)], env=env)
    calls = [l for l in log.read_text().splitlines() if l]
    return res, calls, (state / "runaway").exists(), sorted(p.name for p in state.glob("key-*"))


def rpm_checks():
    print("# RPM scriptlets")
    packages = {}
    for kind in ("vm", "dom0"):
        top, res = build(kind)
        check(f"the {kind} meta packages build", res.returncode == 0, res.stderr[-400:])
        if res.returncode == 0:
            for sub in ("contrib", "devel"):
                path = next((top / "RPMS" / "noarch").glob(f"qubes-repo-{sub}-*.rpm"))
                packages[kind, sub] = path
    for (kind, sub), path in sorted(packages.items()):
        label = f"{kind} qubes-repo-{sub}"
        postun = scriptlet(path, "POSTUN")
        key = re.search(r"gpg-pubkey-[0-9a-f]+-[0-9a-f]+", postun).group(0)
        res, calls, runaway, _ = run_scriptlet(postun, 0)
        check(f"{label}: removing the package without the key in the database does not loop", not runaway,
              f"{len(calls)} rpm calls")
        check(f"{label}: the key is looked up once and not removed", calls == [f"rpm -q {key}"], calls[:3])
        res, calls, runaway, left = run_scriptlet(postun, 0, [key])
        check(f"{label}: removing the package removes the key", left == [] and not runaway, f"{calls} {left}")
        res, calls, runaway, left = run_scriptlet(postun, 1, [key])
        check(f"{label}: upgrading the package keeps the key", calls == [] and left == [f"key-{key}"], f"{calls} {left}")
    for sub, keyfile in (("contrib", "RPM-GPG-KEY-qubes-devel-contrib-fedora"), ("devel", "RPM-GPG-KEY-qubes-devel-fedora")):
        posttrans = scriptlet(packages["vm", sub], "POSTTRANS")
        res, calls, runaway, _ = run_scriptlet(posttrans, 1)
        check(f"vm qubes-repo-{sub}: the key file is imported when the package is installed",
              f"rpm --import /etc/pki/rpm-gpg/{keyfile}" in calls and not runaway, calls)
        files = run(["rpm", "-qpl", str(packages["vm", sub])]).stdout.split()
        check(f"vm qubes-repo-{sub}: the imported file is in the package", f"/etc/pki/rpm-gpg/{keyfile}" in files, files)
    posttrans = scriptlet(packages["vm", "contrib"], "POSTTRANS")
    res, calls, runaway, left = run_scriptlet(posttrans, 1, ["gpg-pubkey-be71fab7-693c1ee1"])
    check("vm qubes-repo-contrib: the old key is still removed", left == [] and not runaway, f"{calls} {left}")
    for sub, keyfile in (("contrib", "RPM-GPG-KEY-qubes-devel-contrib-host"), ("devel", "RPM-GPG-KEY-qubes-devel-primary")):
        res, calls, runaway, _ = run_scriptlet(scriptlet(packages["dom0", sub], "POSTTRANS"), 1)
        check(f"dom0 qubes-repo-{sub}: the key file is still imported", f"rpm --import /etc/pki/rpm-gpg/{keyfile}" in calls, calls)


def arch_checks():
    print("# Archlinux packaging")
    root = TMP / "arch"
    pkgdir, srcdir = root / "pkg", root / "src"
    pkgdir.mkdir(parents=True)
    pkgbuild = (REPO / "archlinux/PKGBUILD.in").read_text().replace("@VERSION@", "4.4.0").replace("@REL@", "1")
    (root / "PKGBUILD").write_text(pkgbuild)
    names = run(["bash", "-c", f'source {root}/PKGBUILD; printf "%s\\n" "${{pkgname[@]}}"']).stdout.split()
    defined = run(["bash", "-c", f"source {root}/PKGBUILD; declare -F | sed -n 's/^declare -f package_//p'"]).stdout.split()
    check("makepkg builds every package that has a package function", sorted(defined) == sorted(names), f"{names} {defined}")
    nvr = f"{names[0]}-4.4.0-1"
    (srcdir / nvr).mkdir(parents=True)
    shutil.copytree(REPO / "repos", srcdir / nvr / "repos")
    res = run(["bash", "-c", f'source {root}/PKGBUILD; srcdir={srcdir}; pkgdir={pkgdir}; cd "$srcdir"; package_qubes-vm-keys'])
    keys = sorted(p.name for p in (pkgdir / "usr/share/qubes/keys").glob("*"))
    check("package_qubes-vm-keys installs the two master keys", res.returncode == 0 and keys == ["3mdeb-master-key.asc", "qubes-master-key.asc"],
          f"{res.stderr.strip()} {keys}")

    install = (REPO / "archlinux/PKGBUILD-repo.install").read_text()
    pacman_root = root / "installroot"
    install_file = root / "repo.install"
    install_file.write_text(install.replace("/etc/", f"{pacman_root}/etc/"))
    link = pacman_root / "etc/pacman.d/90-qubes-current.conf"

    def upgrade(prepare):
        shutil.rmtree(pacman_root, ignore_errors=True)
        (pacman_root / "etc/pacman.d").mkdir(parents=True)
        (pacman_root / "etc/pacman.conf").write_text("# REPOSITORIES\n")
        (pacman_root / "etc/pacman.d/90-qubes-current.conf.disabled").write_text("[qubes]\n")
        prepare()
        return run(["bash", "-c", f"source {install_file}; post_upgrade"], cwd=pacman_root)

    res = upgrade(lambda: None)
    check("a first install links the disabled config", link.is_symlink() and res.stderr == "", res.stderr)
    res = upgrade(lambda: link.write_text("[mine]\n"))
    check("a config file of the user is left alone", link.read_text() == "[mine]\n" and not link.is_symlink(), link.read_text())
    check("and the upgrade reports no error", res.stderr == "", res.stderr)
    res = upgrade(lambda: link.symlink_to("/nonexistent/elsewhere"))
    check("a symlink of the user is left alone", os.readlink(link) == "/nonexistent/elsewhere" and res.stderr == "", f"{res.stderr}")


def main():
    try:
        rpm_checks()
        arch_checks()
    finally:
        shutil.rmtree(TMP, ignore_errors=True)
    print("%d check(s) failed" % len(FAILED) if FAILED else "all checks passed")
    sys.exit(1 if FAILED else 0)


if __name__ == "__main__":
    main()
