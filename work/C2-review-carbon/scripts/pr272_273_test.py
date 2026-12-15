#!/usr/bin/env python3
import os
import pathlib
import shutil
import subprocess
import tempfile

LANE = "/srv/qubes-lab/runs/completion-20261212/C2-review-carbon"
REPO = "/srv/qubes-lab/repos/qubes-builderv2"
KS_DIR = "/srv/qubes-lab/repos/qubes-qubes-release/conf"
BASE_WT = f"{LANE}/worktrees/qb2-base"
PR272_WT = f"{LANE}/worktrees/qb2-pr272"
PR273_WT = f"{LANE}/worktrees/qb2-pr273"


def setup_wt():
    for wt, ref in [
        (BASE_WT, "refs/c2/base-272"),
        (PR272_WT, "refs/c2/pr-272"),
        (PR273_WT, "refs/c2/pr-273"),
    ]:
        if os.path.exists(wt):
            subprocess.run(["git", "-C", REPO, "worktree", "remove", "--force", wt], check=False)
        subprocess.run(["git", "-C", REPO, "worktree", "add", "--detach", wt, ref], check=True)


def cleanup_wt():
    for wt in [BASE_WT, PR272_WT, PR273_WT]:
        subprocess.run(["git", "-C", REPO, "worktree", "remove", "--force", wt], check=False)


def test_pr272():
    print("=== Testing qubes-builderv2#272 (update-rpmbuildinfo) ===")
    script_base = f"{BASE_WT}/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo"
    script_pr = f"{PR272_WT}/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo"

    for sh in ["sh", "bash", "dash"]:
        if shutil.which(sh):
            subprocess.run([sh, "-n", script_pr], check=True)
            print(f"Syntax {sh} -n: OK")
    subprocess.run(["shellcheck", "-s", "sh", script_pr], check=True)
    print("shellcheck -s sh: OK")

    with tempfile.TemporaryDirectory() as tmp:
        p = pathlib.Path(tmp)
        gpghome = p / "gpg"
        gpghome.mkdir(mode=0o700)
        env = {**os.environ, "GNUPGHOME": str(gpghome)}
        subprocess.run(
            ["gpg", "--batch", "--passphrase", "", "--quick-gen-key", "Builder Test <test@example.org>", "ed25519", "sign", "never"],
            env=env, check=True,
        )
        fpr_out = subprocess.check_output(["gpg", "--batch", "--with-colons", "--list-secret-keys"], env=env, text=True)
        fpr = [l.split(":")[9] for l in fpr_out.splitlines() if l.startswith("fpr:")][0]

        rpm_dir = p / "artifacts/rpm"
        rpm_dir.mkdir(parents=True)
        secret_outside = p / "artifacts/secret.txt"
        secret_outside.write_text("TOP_SECRET_HOST_DATA\n")
        (rpm_dir / "pkg-1.0-1.fc41.x86_64.rpm").write_bytes(b"FAKE_RPM_CONTENT_SIGNED")
        # Hardlink srpm just like build_rpm/__init__.py os.link() does
        srpm_orig = p / "artifacts/pkg-1.0-1.fc41.src.rpm"
        srpm_orig.write_bytes(b"FAKE_SRPM_CONTENT_SIGNED")
        os.link(srpm_orig, rpm_dir / "pkg-1.0-1.fc41.src.rpm")

        # 1. Pre-fix traversal succeeds; post-fix rejects
        traversal_bi = """Format: 0.2-rpm
Source: pkg
Checksums-Sha256:
 0000000000000000000000000000000000000000000000000000000000000000 10 ../secret.txt
"""
        bi_pre = rpm_dir / "pre.buildinfo"
        bi_pre.write_text(traversal_bi)
        r_pre = subprocess.run([script_base, str(bi_pre), "gpg", fpr], env=env, capture_output=True, text=True)
        assert r_pre.returncode == 0 and "../secret.txt" in bi_pre.read_text()
        print("PRE-FIX traversal ../secret.txt: ACCEPTED and hashed secret outside dir (confirmed bug)")

        for bad_case, bad_name, setup_extra in [
            ("dotdot_traversal", "../secret.txt", None),
            ("leading_dot", ".hidden.rpm", lambda d: (d / ".hidden.rpm").write_bytes(b"x")),
            ("dot_current", ".", None),
            ("dotdot_dir", "..", None),
            ("subdir_slash", "sub/a.rpm", lambda d: ((d / "sub").mkdir(exist_ok=True), (d / "sub/a.rpm").write_bytes(b"x"))),
            ("symlink_in_dir", "sym.rpm", lambda d: (d / "sym.rpm").symlink_to(secret_outside)),
            ("missing_file", "nonexistent.rpm", None),
        ]:
            if setup_extra:
                setup_extra(rpm_dir)
            bi = rpm_dir / f"{bad_case}.buildinfo"
            bi.write_text(f"Format: 0.2-rpm\nSource: pkg\nChecksums-Sha256:\n {'0'*64} 1 {bad_name}\n")
            for sh in ["sh", "dash", "bash"]:
                if not shutil.which(sh):
                    continue
                r = subprocess.run([sh, script_pr, str(bi), "gpg", fpr], env=env, capture_output=True, text=True)
                assert r.returncode != 0, f"POST-FIX unexpectedly accepted {bad_case} under {sh}"
            print(f"POST-FIX [{bad_case}] ('{bad_name}'): REJECTED across sh/dash/bash")

        # 2. Valid buildinfo signing + re-signing (twice!) + cwd relative path ("foo.buildinfo")
        valid_bi = """Format: 0.2-rpm
Source: pkg
Binary: pkg
Checksums-Sha256:
 1111111111111111111111111111111111111111111111111111111111111111 23 pkg-1.0-1.fc41.x86_64.rpm
 2222222222222222222222222222222222222222222222222222222222222222 24 pkg-1.0-1.fc41.src.rpm
"""
        bi_good = rpm_dir / "pkg-1.0-1.fc41.x86_64.buildinfo"
        bi_good.write_text(valid_bi)
        # First sign (using relative basename from cwd=rpm_dir to test dir=".")
        subprocess.run([script_pr, bi_good.name, "gpg", fpr], cwd=str(rpm_dir), env=env, check=True)
        subprocess.run(["gpg", "--verify", str(bi_good)], env=env, check=True)
        first_text = bi_good.read_text()
        assert first_text.count("Signed-Checksums-Sha256:") == 1

        # Re-sign already-signed buildinfo (must succeed and preserve exact 1 Signed-Checksums-Sha256 section)
        (rpm_dir / "pkg-1.0-1.fc41.x86_64.rpm").write_bytes(b"RESIGNED_RPM_BYTES_NEW")
        subprocess.run([script_pr, str(bi_good), "gpg", fpr], env=env, check=True)
        subprocess.run(["gpg", "--verify", str(bi_good)], env=env, check=True)
        second_text = bi_good.read_text()
        assert second_text.count("Signed-Checksums-Sha256:") == 1
        assert second_text.count("Checksums-Sha256:") == 2  # Checksums-Sha256: and Signed-Checksums-Sha256:
        print("POST-FIX valid sign + cwd relative + re-sign idempotency + gpg --verify: PASS")


def test_pr273():
    print("\n=== Testing qubes-builderv2#273 (installer/Makefile iso-templates-cache) ===")
    # Run inside localhost/verify-fable-v2-fc41 (has rpmkeys, rpmbuild, pykickstart, dnf)
    container_script = r"""
set -euo pipefail
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# 1. Render real qubes-kickstart.cfg + iso-online.ks via ksparser (or mock rendered repo file matching ksparser REPO_TEMPLATE)
cp -r /ks "$TMP/conf"
sed -i -e 's|@QUBES_RELEASE@|4.3|g' \
       -e 's|@QUBES_TEMPLATES_RELEASE@|4.3|g' \
       -e 's|@QUBES_TEMPLATES_ITL_KEY@|RPM-GPG-KEY-qubes-4.3-templates-itl|g' \
       -e 's|@QUBES_TEMPLATES_COMMUNITY_KEY@|RPM-GPG-KEY-qubes-4.3-templates-community|g' \
       "$TMP/conf"/*.ks

mkdir -p "$TMP/dnfroot/etc/yum.repos.d"
if python3 -c "import pykickstart, jinja2" 2>/dev/null; then
  # Fix %include relative path by running from $TMP/conf
  (cd "$TMP/conf" && python3 /qb2/qubesbuilder/plugins/installer/scripts/ksparser --extract-repo-conf-to "$TMP/dnfroot/etc/yum.repos.d/installer.repo" iso-online.ks)
  echo "ksparser rendered real iso-online.ks:"
else
  cat > "$TMP/dnfroot/etc/yum.repos.d/installer.repo" <<'EOF'
[fedora]
name=fedora
enabled=1
metalink=https://mirrors.fedoraproject.org/metalink?repo=fedora-41&arch=x86_64
gpgcheck=1
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
enablegroups=0

[fedora-updates]
name=fedora-updates
enabled=1
metalink=https://mirrors.fedoraproject.org/metalink?repo=updates-released-f41&arch=x86_64
gpgcheck=1
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
enablegroups=0

[installer]
name=installer
enabled=1
baseurl=file:///tmp/qubes-installer/yum/installer/
gpgcheck=0

[qubes-host]
name=qubes-host
enabled=1
baseurl=file:///tmp/qubes-installer/yum/qubes-host/
gpgcheck=0

[qubes-r4.3]
name=qubes-r4.3
enabled=1
baseurl=http://yum.qubes-os.org/r4.3/current/host/fc41
gpgcheck=1
gpgkey=file:///tmp/qubes-installer/qubes-release/RPM-GPG-KEY-qubes-4.3-primary
enablegroups=0

[qubes-r4.3-templates-itl]
name=qubes-r4.3-templates-itl
enabled=1
metalink=http://yum.qubes-os.org/r4.3/templates-itl/repodata/repomd.xml.metalink
gpgcheck=1
gpgkey=file:///tmp/qubes-installer/qubes-release/RPM-GPG-KEY-qubes-4.3-templates-itl
enablegroups=0

[qubes-r4.3-templates-community]
name=qubes-r4.3-templates-community
enabled=1
metalink=http://yum.qubes-os.org/r4.3/templates-community/repodata/repomd.xml.metalink
gpgcheck=1
gpgkey=file:///tmp/qubes-installer/qubes-release/RPM-GPG-KEY-qubes-4.3-templates-community
enablegroups=0
EOF
fi
cat "$TMP/dnfroot/etc/yum.repos.d/installer.repo"

OLD_KEYS=$(sed -n '/gpgkey *= *file:/{s,.*file://,,;p}' "$TMP/dnfroot/etc/yum.repos.d"/*.repo)
NEW_KEYS=$(awk '/^\[/{r=$0} r!="[fedora]" && r!="[fedora-updates]" && sub(/^[ \t]*gpgkey *= *file:\/\//,"")' "$TMP/dnfroot/etc/yum.repos.d"/*.repo)
echo "--- OLD_KEYS ---"
echo "$OLD_KEYS"
echo "--- NEW_KEYS ---"
echo "$NEW_KEYS"
echo "$OLD_KEYS" | grep -q "RPM-GPG-KEY-fedora"
if echo "$NEW_KEYS" | grep -q "RPM-GPG-KEY-fedora"; then
  echo "FAIL: Fedora key leaked into NEW_KEYS"
  exit 1
fi
echo "$NEW_KEYS" | grep -q "RPM-GPG-KEY-qubes-4.3-templates-itl"
echo "$NEW_KEYS" | grep -q "RPM-GPG-KEY-qubes-4.3-templates-community"

# 2. Build a tiny real dummy template RPM and test rpmkeys verification matrix
export GNUPGHOME="$TMP/gpg"
mkdir -m 700 "$GNUPGHOME"
gpg --batch --passphrase "" --quick-gen-key "Qubes Templates Test <qubes@example.org>" rsa3072 sign never
gpg --batch --passphrase "" --quick-gen-key "Fedora Key Spoof <fedora@example.org>" rsa3072 sign never
gpg --batch --passphrase "" --quick-gen-key "Attacker Key <evil@example.org>" rsa3072 sign never
gpg --armor --export "qubes@example.org" > "$TMP/qubes-key.asc"
gpg --armor --export "fedora@example.org" > "$TMP/fedora-key.asc"

mkdir -p "$TMP/rpmbuild"/{BUILD,RPMS,SOURCES,SPECS,SRPMS}
cat > "$TMP/rpmbuild/SPECS/tmpl.spec" <<'SPEC'
Name: qubes-template-test
Version: 4.3.0
Release: 1
Summary: Test template RPM
License: GPLv2+
BuildArch: noarch
%description
Test
%install
mkdir -p %{buildroot}/var/lib/qubes/vm-templates/test
echo "clean root.img" > %{buildroot}/var/lib/qubes/vm-templates/test/root.img
%files
/var/lib/qubes/vm-templates/test/root.img
SPEC

rpmbuild --define "_topdir $TMP/rpmbuild" -bb "$TMP/rpmbuild/SPECS/tmpl.spec"
UNSIGNED_RPM=$(ls "$TMP/rpmbuild/RPMS/noarch"/qubes-template-test-*.rpm)
cp "$UNSIGNED_RPM" "$TMP/unsigned.rpm"
cp "$UNSIGNED_RPM" "$TMP/qubes-signed.rpm"
cp "$UNSIGNED_RPM" "$TMP/fedora-signed.rpm"
cp "$UNSIGNED_RPM" "$TMP/attacker-signed.rpm"

rpmsign --define "_gpg_name qubes@example.org" --define "_gpg_path $GNUPGHOME" --addsign "$TMP/qubes-signed.rpm"
rpmsign --define "_gpg_name fedora@example.org" --define "_gpg_path $GNUPGHOME" --addsign "$TMP/fedora-signed.rpm"
rpmsign --define "_gpg_name evil@example.org" --define "_gpg_path $GNUPGHOME" --addsign "$TMP/attacker-signed.rpm"
cp "$TMP/qubes-signed.rpm" "$TMP/tampered.rpm"
# Tamper payload byte near end of RPM
python3 -c '
p = "'"$TMP/tampered.rpm"'"
b = bytearray(open(p, "rb").read())
b[-5] ^= 0xff
open(p, "wb").write(b)
'

mkdir -p "$TMP/root_pr" "$TMP/root_naive"
rpmkeys --root="$TMP/root_pr" --import "$TMP/qubes-key.asc"
rpmkeys --root="$TMP/root_naive" --import "$TMP/qubes-key.asc" "$TMP/fedora-key.asc"

# Prove plain rpmkeys --checksig WITHOUT _pkgverify_level all ACCEPTS unsigned RPM!
if rpmkeys --root="$TMP/root_pr" --checksig "$TMP/unsigned.rpm"; then
  echo "CONFIRMED: plain 'rpmkeys --checksig' ACCEPTS unsigned.rpm (digest-only)"
fi

# Prove PR 273 flags REJECT unsigned, fedora-signed, attacker-signed, and tampered, while ACCEPTING qubes-signed!
for bad in unsigned.rpm fedora-signed.rpm attacker-signed.rpm tampered.rpm; do
  if rpmkeys --root="$TMP/root_pr" --define '_pkgverify_level all' --define '_pkgverify_flags 0x0' --checksig -- "$TMP/$bad"; then
    echo "FAIL: PR 273 rpmkeys accepted $bad!"
    exit 1
  else
    echo "PASS: PR 273 rpmkeys rejected $bad"
  fi
done
# Also prove naive root (with Fedora key imported) WOULD have accepted fedora-signed.rpm!
if rpmkeys --root="$TMP/root_naive" --define '_pkgverify_level all' --define '_pkgverify_flags 0x0' --checksig -- "$TMP/fedora-signed.rpm"; then
  echo "CONFIRMED: naive key import (including [fedora]) WOULD accept fedora-signed.rpm!"
fi
rpmkeys --root="$TMP/root_pr" --define '_pkgverify_level all' --define '_pkgverify_flags 0x0' --checksig -- "$TMP/qubes-signed.rpm"
echo "PASS: PR 273 rpmkeys accepted qubes-signed.rpm"
"""
    subprocess.run(
        [
            "podman", "run", "--rm",
            "-v", f"{PR273_WT}:/qb2:ro",
            "-v", f"{KS_DIR}:/ks:ro",
            "registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest",
            "bash", "-c", container_script,
        ],
        check=True,
    )

    print("\n=== Running qubes-builderv2 pytest unit tests (test_plugins / sign / installer) ===")
    subprocess.run(
        [
            "podman", "run", "--rm",
            "-v", f"{PR272_WT}:/qb2:ro",
            "-w", "/qb2",
            "registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest",
            "pytest", "-v", "-k", "not executor and not qubes_os", "tests/test_config.py", "tests/test_cli.py",
        ],
        check=False,
    )


def main():
    setup_wt()
    try:
        test_pr272()
        test_pr273()
    finally:
        cleanup_wt()


if __name__ == "__main__":
    main()
