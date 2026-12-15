#!/usr/bin/env python3
"""
Defensive reproducer & regression suite for EXP-U13-05:
QubesOS/qubes-builderv2:
  Case 1: `get-and-verify-source.py` with `--minimum-distinct-maintainers 0`
          accepts a completely UNSIGNED git annotated tag (`git tag -a`)
          without `--insecure-skip-checking`!
  Case 2: `example-configs/{archlinux,kali,gentoo}.yml` omit `git.maintainers`
          and `FetchPlugin.run()` / `get-and-verify-source.py` fail late with an
          empty keyring instead of failing closed upfront when `maintainers` is empty.
  Case 3: `tools/windows/edit-iso-dispvm.sh` password substitution into
          `autounattend.xml` breaks `sed` or produces malformed/corrupted XML
          whenever random `WIN_PASS` contains `/`, `\\`, `&`, `<`, or `>` (~58.3% probability).
  Case 4: Regression check (`minimum_distinct_maintainers=1` with real GPG-signed tag PASSES).
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--tree", type=Path, required=True)
    args = ap.parse_args()
    sys.path.insert(0, str(args.tree))
    gavs = args.tree / "qubesbuilder/plugins/fetch/scripts/get-and-verify-source.py"
    failures = []

    # --- Case 1 & Case 4: get-and-verify-source.py unsigned tag with --minimum-distinct-maintainers 0 vs signed tag with 1 ---
    with tempfile.TemporaryDirectory() as td_s:
        td = Path(td_s)
        gnupg_home = td / "gnupg"
        shutil.copytree(args.tree / "tests/gnupg", gnupg_home)
        os.chmod(gnupg_home, 0o700)
        env = dict(os.environ, GNUPGHOME=str(gnupg_home), HOME=str(td))

        # Find a secret key fingerprint in tests/gnupg
        fpr_out = subprocess.check_output(
            ["gpg", "--with-colons", "--list-secret-keys"], env=env, text=True
        )
        key_id = [
            line.split(":")[9]
            for line in fpr_out.splitlines()
            if line.startswith("fpr:")
        ][0]
        keys_dir = td / "keys"
        keys_dir.mkdir()
        armored = subprocess.check_output(["gpg", "--armor", "--export", key_id], env=env)
        (keys_dir / f"{key_id}.asc").write_bytes(armored)

        # Remote repo with UNSIGNED annotated tag `v1.0.0`
        unsigned_remote = td / "unsigned_remote"
        unsigned_remote.mkdir()
        subprocess.check_call(["git", "-C", str(unsigned_remote), "init", "-q", "-b", "main"])
        (unsigned_remote / "version").write_text("1.0.0\n")
        subprocess.check_call(["git", "-C", str(unsigned_remote), "add", "version"])
        subprocess.check_call(["git", "-C", str(unsigned_remote), "-c", "user.name=u", "-c", "user.email=u@u", "commit", "-q", "-m", "unsigned commit"])
        subprocess.check_call(["git", "-C", str(unsigned_remote), "-c", "user.name=u", "-c", "user.email=u@u", "tag", "-a", "v1.0.0", "-m", "unsigned tag"])

        res1 = subprocess.run([
            sys.executable, str(gavs),
            f"file://{unsigned_remote}",
            str(td / "clone_unsigned"),
            str(td / "keyring1"),
            str(keys_dir),
            "--git-branch", "main",
            "--maintainer", key_id,
            "--minimum-distinct-maintainers", "0",
        ], env=env, capture_output=True, text=True)
        unsigned_accepted = res1.returncode == 0
        print(f"[Case 1: unsigned annotated tag with --minimum-distinct-maintainers 0] rc={res1.returncode} unsigned_tag_accepted={unsigned_accepted}")
        if unsigned_accepted:
            failures.append("Case 1")

        # --- Case 2: empty maintainers without --trust-all-keys or --insecure-skip-checking + example-configs check ---
        res2 = subprocess.run([
            sys.executable, str(gavs),
            f"file://{unsigned_remote}",
            str(td / "clone_nomaint"),
            str(td / "keyring2"),
            str(keys_dir),
            "--git-branch", "main",
        ], env=env, capture_output=True, text=True)
        from qubesbuilder.config import Config
        missing_cfg_maint = []
        for cname in ("archlinux.yml", "kali.yml", "gentoo.yml"):
            c = Config(args.tree / "example-configs" / cname)
            if not c.get("git", {}).get("maintainers"):
                missing_cfg_maint.append(cname)
        rejected_upfront = (res2.returncode != 0) and not (td / "clone_nomaint/.git").exists()
        print(f"[Case 2: empty maintainers upfront rejection & example-configs] rejected_before_clone={rejected_upfront} missing_git_maintainers={missing_cfg_maint}")
        if not rejected_upfront or missing_cfg_maint:
            failures.append("Case 2")

        # --- Case 4 (Regression): validly signed tag with --minimum-distinct-maintainers 1 ---
        signed_remote = td / "signed_remote"
        signed_remote.mkdir()
        subprocess.check_call(["git", "-C", str(signed_remote), "init", "-q", "-b", "main"])
        (signed_remote / "version").write_text("1.0.0\n")
        subprocess.check_call(["git", "-C", str(signed_remote), "add", "version"])
        subprocess.check_call(["git", "-C", str(signed_remote), "-c", "user.name=m", "-c", "user.email=m@m", "commit", "-q", "-m", "init"])
        subprocess.check_call(["git", "-C", str(signed_remote), "-c", f"user.signingkey={key_id}", "-c", "user.name=m", "-c", "user.email=m@m", "tag", "-s", "v1.0.0", "-m", "signed v1.0.0"], env=env)

        res4 = subprocess.run([
            sys.executable, str(gavs),
            f"file://{signed_remote}",
            str(td / "clone_signed"),
            str(td / "keyring4"),
            str(keys_dir),
            "--git-branch", "main",
            "--maintainer", key_id,
            "--minimum-distinct-maintainers", "1",
        ], env=env, capture_output=True, text=True)
        reg_ok = res4.returncode == 0 and (td / "clone_signed/version").read_text().strip() == "1.0.0"
        print(f"[Case 4: regression valid GPG-signed tag] rc={res4.returncode} PASS={reg_ok}")
        if not reg_ok:
            failures.append("Case 4 (regression)")

    # --- Case 3: tools/windows/edit-iso-dispvm.sh password substitution ---
    with tempfile.TemporaryDirectory() as td_s:
        td = Path(td_s)
        iso_script = (args.tree / "tools/windows/edit-iso-dispvm.sh").read_text()
        # Extract the exact substitution snippet after WIN_PASS=... up to echo "[*] Generating final image..."
        sub_body = iso_script.split("set -e\n", 1)[1].split('echo "[*] Generating final image..."', 1)[0]
        # Replace `sudo ` with `` for unprivileged harness execution
        if sub_body.startswith("sudo "):
            sub_body = sub_body[len("sudo "):]

        out_dir = td / "out"
        out_dir.mkdir()
        xml_file = out_dir / "autounattend.xml"
        tricky_pw = "A/B&C<D>\"E'F\\G1!"
        xml_file.write_text("<unattend><Password><Value>@PASSWORD@</Value></Password></unattend>\n")

        res3 = subprocess.run(
            ["bash", "-e", "-c", sub_body],
            env=dict(os.environ, WIN_PASS=tricky_pw, OUTPUT_DIR=str(out_dir)),
            capture_output=True,
            text=True,
        )
        parsed_pw = None
        if res3.returncode == 0:
            try:
                root = ET.fromstring(xml_file.read_text())
                parsed_pw = root.findtext(".//Value")
            except ET.ParseError:
                parsed_pw = None
        pw_ok = (res3.returncode == 0) and (parsed_pw == tricky_pw)
        print(f"[Case 3: edit-iso-dispvm.sh special-char WIN_PASS] rc={res3.returncode} xml_parsed_exact_match={pw_ok}")
        if not pw_ok:
            failures.append("Case 3")

    if failures:
        print(f"OVERALL: FAIL ({', '.join(failures)})")
        sys.exit(1)
    print("OVERALL: PASS (all 3 source-verify/XML bugs fixed & regression clean)")


if __name__ == "__main__":
    main()
