#!/usr/bin/env python3
import os
import pathlib
import shutil
import subprocess
import tempfile
import jinja2
import yaml

LANE = "/srv/qubes-lab/runs/completion-20261212/C2-review-carbon"
REPO = "/srv/qubes-lab/repos/qubes-mirage-firewall"
BASE_WT = f"{LANE}/worktrees/mir-base"
PR241_WT = f"{LANE}/worktrees/mir-pr241"
PR242_WT = f"{LANE}/worktrees/mir-pr242"


def setup_wt():
    for wt, ref in [
        (BASE_WT, "refs/c2/base-242"),
        (PR241_WT, "refs/c2/pr-241"),
        (PR242_WT, "refs/c2/pr-242"),
    ]:
        if os.path.exists(wt):
            subprocess.run(["git", "-C", REPO, "worktree", "remove", "--force", wt], check=False)
        subprocess.run(["git", "-C", REPO, "worktree", "add", "--detach", wt, ref], check=True)


def cleanup_wt():
    for wt in [BASE_WT, PR241_WT, PR242_WT]:
        subprocess.run(["git", "-C", REPO, "worktree", "remove", "--force", wt], check=False)


def test_ocamlformat():
    print("=== 1. Testing ocamlformat 0.27.0 on PR #241 and PR #242 ===")
    for label, wt in [("PR #241", PR241_WT), ("PR #242", PR242_WT)]:
        with tempfile.TemporaryDirectory() as tmp:
            dst = os.path.join(tmp, "src")
            shutil.copytree(wt, dst, ignore=shutil.ignore_patterns(".git"))
            r = subprocess.run(
                [
                    "podman", "run", "--rm",
                    "-v", f"{dst}:/src",
                    "-w", "/src",
                    "localhost/verify-fable-e3-ocamlformat:latest",
                    "sh", "-exc",
                    "opam exec -- ocamlformat --version && opam exec -- ocamlformat --check *.ml *.mli",
                ],
                capture_output=True, text=True,
            )
            print(f"[{label}] ocamlformat rc={r.returncode}")
            if r.stdout:
                print(r.stdout.strip())
            if r.stderr:
                print(r.stderr.strip())
            assert r.returncode == 0, f"ocamlformat failed on {label}!"


def test_salt_script_pr242():
    print("\n=== 2. Testing SaltScriptToDownloadAndInstallMirageFirewallInQubes.sls in PR #242 ===")
    sls_text = pathlib.Path(f"{PR242_WT}/SaltScriptToDownloadAndInstallMirageFirewallInQubes.sls").read_text()

    def render_sls(default_tpl, default_dvm, latest_url, installed_ver=""):
        def cmd_shell(cmd):
            if cmd == "qubes-prefs default_template":
                return default_tpl + "\n"
            if cmd == "qubes-prefs default_dispvm":
                return default_dvm + "\n"
            if "releases/latest" in cmd:
                return latest_url + "\n"
            if "version.txt" in cmd:
                return installed_ver + "\n"
            raise AssertionError(f"Unexpected cmd.shell: {cmd}")

        env = jinja2.Environment()
        rendered = env.from_string(sls_text).render(salt={"cmd.shell": cmd_shell})
        return yaml.safe_load(rendered)

    # Valid v0.9.6 and dotted Qubes 4.3 VM names
    d_ok = render_sls("fedora-41.1-xfce", "default-dvm", "https://github.com/mirage/qubes-mirage-firewall/releases/tag/v0.9.6")
    assert "create-downloader-VM" in d_ok and "abort-invalid-mirage-release-metadata" not in d_ok
    # Verify dom0 verification shell snippet syntax with sh -n
    dom0_verify_sh = d_ok["copy-mirage-kernel-to-dom0"]["cmd.run"][0]["name"]
    subprocess.run(["sh", "-n", "-c", dom0_verify_sh], check=True)
    print("Valid v0.9.6 + dotted template name + dom0 verification sh -n: PASS")

    # Already up-to-date -> empty (None) YAML
    d_same = render_sls("fedora-41-xfce", "default-dvm", "https://github.com/mirage/qubes-mirage-firewall/releases/tag/v0.9.6", installed_ver="v0.9.6")
    assert d_same is None
    print("Already up-to-date v0.9.6 no-op: PASS")

    # Hostile release tag / hostile VM names -> fail closed!
    for desc, tpl, dvm, url in [
        ("cmd_inj_tag", "fedora-41", "dvm", "https://example/releases/tag/v0.9.6;id"),
        ("non_v_tag", "fedora-41", "dvm", "https://example/releases/tag/0.9.6"),
        ("cmd_inj_dvm", "fedora-41", "dvm;id", "https://example/releases/tag/v0.9.6"),
        ("empty_tpl", "", "dvm", "https://example/releases/tag/v0.9.6"),
    ]:
        d_bad = render_sls(tpl, dvm, url)
        assert list(d_bad.keys()) == ["abort-invalid-mirage-release-metadata"], f"Failed to block {desc}: {d_bad}"
        print(f"Hostile [{desc}]: BLOCKED cleanly via test.fail_without_changes")


def test_mirage_build_and_internals():
    print("\n=== 3. Inspecting Mirage 4 main.ml RNG init, mirage-nat ICMP tuple, and reproducible Xen build ===")
    # Copy PR 241 and PR 242 into temp dirs inside container (or mount copy) to inspect opam monorepo & build!
    # Stay under disk budget: copy only ~200KB source dir into tmp, remove build dir immediately after sha256 check.
    for label, wt in [("PR #241", PR241_WT), ("PR #242", PR242_WT)]:
        expected_sha_line = pathlib.Path(f"{wt}/qubes-firewall.sha256").read_text().strip()
        print(f"--- Building {label} in localhost/verify-fable-e3-mirage-builder (expected: {expected_sha_line}) ---")
        with tempfile.TemporaryDirectory(dir=LANE) as tmp:
            build_dir = os.path.join(tmp, "orb")
            shutil.copytree(wt, build_dir, ignore=shutil.ignore_patterns(".git"))
            cmd = r"""
set -eu
opam exec -- mirage configure -t xen --extra-repos=opam-overlays:https://github.com/dune-universe/opam-overlays.git#632df22c65362cb34fd792f701d7d2a6518cdb60
echo "=== Generated mirage/main.ml (checking RNG init before Unikernel.start) ==="
grep -n -C 5 -E "Mirage_crypto_rng|Unikernel" mirage/main.ml || cat mirage/main.ml
if [ ! -d duniverse ]; then
  opam exec -- make depend
fi
echo "=== Checking mirage-nat ICMP is_port_free implementation in duniverse ==="
grep -rn -C 12 "is_port_free" duniverse/mirage-nat*/ 2>/dev/null || true
opam exec -- make unikernel
ACTUAL=$(sha256sum dist/qubes-firewall.xen)
EXPECTED=$(cat qubes-firewall.sha256)
echo "ACTUAL:   $ACTUAL"
echo "EXPECTED: $EXPECTED"
test "$ACTUAL" = "$EXPECTED"
echo "REPRODUCIBLE_XEN_SHA256_MATCH: PASS"
"""
            r = subprocess.run(
                [
                    "podman", "run", "--rm",
                    "-v", f"{build_dir}:/tmp/orb-build",
                    "-w", "/tmp/orb-build",
                    "localhost/verify-fable-e3-mirage-builder:latest",
                    "sh", "-c", cmd,
                ],
                capture_output=True, text=True,
            )
            print(r.stdout[-4000:] if len(r.stdout) > 4000 else r.stdout)
            if r.returncode != 0:
                print("STDERR:", r.stderr[-4000:])
                raise RuntimeError(f"Mirage build failed for {label}!")


def main():
    setup_wt()
    try:
        test_ocamlformat()
        test_salt_script_pr242()
        test_mirage_build_and_internals()
    finally:
        cleanup_wt()


if __name__ == "__main__":
    main()
