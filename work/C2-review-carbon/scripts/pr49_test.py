#!/usr/bin/env python3
import os
import pathlib
import subprocess
import tempfile

LANE = "/srv/qubes-lab/runs/completion-20261212/C2-review-carbon"
REPO = "/srv/qubes-lab/repos/qubes-antievilmaid"
BASE_WT = f"{LANE}/worktrees/aem-base"
PR_WT = f"{LANE}/worktrees/aem-pr49"


def setup_wt():
    for wt, ref in [(BASE_WT, "refs/c2/base-49"), (PR_WT, "refs/c2/pr-49")]:
        if os.path.exists(wt):
            subprocess.run(["git", "-C", REPO, "worktree", "remove", "--force", wt], check=False)
        subprocess.run(["git", "-C", REPO, "worktree", "add", "--detach", wt, ref], check=True)


def cleanup_wt():
    for wt in [BASE_WT, PR_WT]:
        subprocess.run(["git", "-C", REPO, "worktree", "remove", "--force", wt], check=False)


def main():
    setup_wt()
    try:
        # 1. Test validlabel across C and C.UTF-8 locales
        script = r"""
source "$PR_WT/sbin/anti-evil-maid-lib"
check() {
  local expected="$1" val="$2" desc="$3"
  if validlabel "$val"; then got=accept; else got=reject; fi
  if [ "$got" != "$expected" ]; then
    echo "FAIL [$desc]: val=[$val] expected=$expected got=$got"
    exit 1
  else
    echo "OK   [$desc]: expected=$expected got=$got"
  fi
}
check accept "aem" "default bare label"
check accept "aem.sd" "sd suffix"
check accept "aem.rm=1" "removable hint"
check accept "aem-0123456789AB" "max 16 chars (3+13)"
check reject "aem-0123456789ABC" "17 chars (3+14)"
check reject "" "empty"
check reject "boot" "wrong prefix"
check reject "aem/../../../lib" "slash path traversal"
check reject "aem/.." "slash dotdot"
check reject "aem b" "space"
check reject $'aem\nfoo' "embedded newline"
check reject $'aem\n' "trailing newline"
check reject "aem;id" "semicolon"
check reject 'aem$foo' "dollar"
check reject "aem_under" "underscore not in install alphabet"
"""
        for loc in ["C", "C.UTF-8"]:
            print(f"--- Testing validlabel under LC_ALL={loc} ---")
            env = {**os.environ, "LC_ALL": loc, "PR_WT": PR_WT}
            subprocess.run(["bash", "-euo", "pipefail", "-c", script], env=env, check=True)

        # 2. Pre-fix vs Post-fix label check on aem/../../../lib
        prefix_check = r"""
LABEL_PREFIX=aem
LABEL="aem/../../../lib"
if [[ "$LABEL" != "$LABEL_PREFIX"* ]]; then
  echo "PRE-FIX: rejected"
else
  echo "PRE-FIX: ACCEPTED traversal label $LABEL -> MNT=$(realpath -m /mnt/anti-evil-maid/$LABEL)"
fi
"""
        r_pre = subprocess.run(["bash", "-c", prefix_check], capture_output=True, text=True, check=True)
        print(r_pre.stdout.strip())
        assert "ACCEPTED traversal label" in r_pre.stdout

        # 3. Pre-fix vs Post-fix slot assignment glob bug
        slot_test = r"""
source "$LIB"
AEM_DIR="$TMP/aem"
mkdir -p "$AEM_DIR"
assignslottosuffix ""
assignslottosuffix ".usb2"
assignslottosuffix ".usb3"
s1=$(cat "$AEM_DIR/aem/tpm-freshness-slot")
s2=$(cat "$AEM_DIR/aem.usb2/tpm-freshness-slot")
s3=$(cat "$AEM_DIR/aem.usb3/tpm-freshness-slot")
echo "slots=$s1,$s2,$s3"
"""
        with tempfile.TemporaryDirectory() as tmp:
            r_base = subprocess.run(
                ["bash", "-c", slot_test],
                env={**os.environ, "LIB": f"{BASE_WT}/sbin/anti-evil-maid-lib", "TMP": tmp + "/b"},
                capture_output=True, text=True, check=True,
            )
            r_pr = subprocess.run(
                ["bash", "-c", slot_test],
                env={**os.environ, "LIB": f"{PR_WT}/sbin/anti-evil-maid-lib", "TMP": tmp + "/p"},
                capture_output=True, text=True, check=True,
            )
            print("PRE-FIX slots:", r_base.stdout.strip())
            print("POST-FIX slots:", r_pr.stdout.strip())
            assert r_base.stdout.strip() == "slots=0,0,0"
            assert r_pr.stdout.strip() == "slots=0,1,2"

        # 4. Symlink rejection in synctpms and unseal find check
        with tempfile.TemporaryDirectory() as tmp:
            p = pathlib.Path(tmp)
            (p / "mnt/aem").mkdir(parents=True)
            (p / "mnt/aem/tpms").symlink_to("/etc")
            (p / "tpms/id1/aem").mkdir(parents=True)
            (p / "tpms/id1/aem/secret.txt.sealed2").write_text("blob")
            sync_script = r"""
source "$PR_WT/sbin/anti-evil-maid-lib"
TPMS_DIR="$P/tpms"
if synctpms "aem" "$P/mnt"; then
  echo "FAIL: synctpms accepted symlink"
  exit 1
else
  echo "OK: synctpms rejected symlink on mnt/aem/tpms"
fi
"""
            subprocess.run(["bash", "-c", sync_script], env={**os.environ, "PR_WT": PR_WT, "P": str(p)}, check=True)

            # Also check unseal find when mnt/aem itself is a symlink vs nested symlink
            for case_name, setup_fn in [
                ("top_aem_symlink", lambda root: root.joinpath("aem").symlink_to("/etc")),
                ("nested_symlink", lambda root: (root.joinpath("aem/tpms/id1").mkdir(parents=True), root.joinpath("aem/tpms/id1/secret").symlink_to("/etc/shadow"))),
            ]:
                cdir = p / case_name
                cdir.mkdir()
                setup_fn(cdir)
                r = subprocess.run(
                    ["bash", "-c", 'if [ -n "$(find "$MNT/aem" -type l -print -quit)" ]; then echo REJECTED; else echo ACCEPTED; fi'],
                    env={**os.environ, "MNT": str(cdir)},
                    capture_output=True, text=True, check=True,
                )
                print(f"unseal find [{case_name}]: {r.stdout.strip()}")
                assert r.stdout.strip() == "REJECTED"

        # 5. Probe missed OLD_LABEL check in sbin/anti-evil-maid-install lines 182-186
        with tempfile.TemporaryDirectory() as tmp:
            p = pathlib.Path(tmp)
            aem_dir = p / "var/lib/anti-evil-maid"
            qubes_dir = p / "var/lib/qubes"
            aem_dir.mkdir(parents=True)
            qubes_dir.mkdir(parents=True)
            (qubes_dir / "qubes.xml").write_text("<qubes/>")
            install_lines = pathlib.Path(f"{PR_WT}/sbin/anti-evil-maid-install").read_text().splitlines()
            snippet = "\n".join(install_lines[181:186])
            print("--- Probing sbin/anti-evil-maid-install lines 182-186 with OLD_LABEL='../qubes' ---")
            print(snippet)
            subprocess.run(
                ["bash", "-euo", "pipefail", "-c", snippet],
                env={**os.environ, "OLD_LABEL": "../qubes", "AEM_DIR": str(aem_dir), "LABEL": "aem"},
                check=True,
            )
            in_qubes = (qubes_dir / "qubes.xml").exists()
            in_aem = (aem_dir / "aem/qubes.xml").exists()
            print(f"Result: /var/lib/qubes/qubes.xml exists={in_qubes}, moved to /var/lib/anti-evil-maid/aem/qubes.xml={in_aem}")

        print("ALL_PR49_PROBES_COMPLETED")
    finally:
        cleanup_wt()


if __name__ == "__main__":
    main()
