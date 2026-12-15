#!/usr/bin/env python3
"""
Defensive reproducer & regression suite for EXP-U13-04:
QubesOS/qubes-builderv2 publish plugins state/unpublish/digest corruption:
  Case 1 (publish_rpm): source-hash change passes `dict` instead of `repository["name"]`
          to `unpublish()`, leaving stale RPMs in `current-testing` and creating a bogus
          `{'name': 'current-testing', ...}` repository directory.
  Case 2 (publish_archlinux): source-hash change passes `dict` to `unpublish()`,
          raising `TypeError: unsupported operand type(s) for /: 'PosixPath' and 'dict'`.
  Case 3 (publish_deb): `unpublish=True` checks `str in list[dict]` (`False`) and
          lacks `build_artifacts_dir` plumbing, never rolling back to the previous
          published Debian package version.
  Case 4 (publish_windows): `sign_digest()` hashes `SHA256SUMS` into itself on a
          second target / repeated digest run (`sha256sum -c SHA256SUMS` FAILS!).
"""
import argparse
import hashlib
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
import yaml


def make_config_and_component(td: Path, comp_name="demo-comp", version="1.0.0", rel="1"):
    from qubesbuilder.component import QubesComponent
    from qubesbuilder.config import Config
    from qubesbuilder.distribution import QubesDistribution

    artifacts = td / "artifacts"
    comp_src = artifacts / "sources" / comp_name
    comp_src.mkdir(parents=True, exist_ok=True)
    (comp_src / "version").write_text(f"{version}\n")
    (comp_src / "rel").write_text(f"{rel}\n")
    (comp_src / ".qubesbuilder").write_text(yaml.safe_dump({
        "host": {"rpm": {"build": ["demo.spec"]}},
        "vm": {
            "rpm": {"build": ["demo.spec"]},
            "deb": {"build": ["debian"]},
            "archlinux": {"build": ["archlinux"]},
            "windows": {"build": [" target1", "target2"] if False else ["win1", "win2"]},
        },
    }))
    (artifacts / "sources/qubes-release/comps").mkdir(parents=True, exist_ok=True)
    (artifacts / "sources/qubes-release/comps/comps-vm.xml").write_text("<comps/>\n")

    cfg_path = td / "builder.yml"
    cfg_path.write_text(yaml.safe_dump({
        "artifacts-dir": str(artifacts),
        "qubes-release": "r4.3",
        "gpg-client": "gpg",
        "sign-key": {
            "rpm": "TESTKEY1234567890",
            "deb": "TESTKEY1234567890",
            "archlinux": "TESTKEY1234567890",
            "windows": "TESTKEY1234567890",
        },
        "repository-publish": {"components": "current-testing"},
        "executor": {"type": "local"},
        "distributions": ["vm-fc41", "vm-bookworm", "vm-archlinux", "vm-win10"],
    }))
    cfg = Config(cfg_path)
    subprocess.check_call(["git", "-C", str(comp_src), "init", "-q"])
    subprocess.check_call(["git", "-C", str(comp_src), "-c", "user.name=t", "-c", "user.email=t@t", "commit", "--allow-empty", "-q", "-m", "init"])
    comp = QubesComponent(comp_src)
    return cfg, comp, artifacts


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--tree", type=Path, required=True)
    args = ap.parse_args()
    sys.path.insert(0, str(args.tree))

    from qubesbuilder.distribution import QubesDistribution
    from qubesbuilder.plugins.publish_rpm import RPMPublishPlugin
    from qubesbuilder.plugins.publish_archlinux import ArchlinuxPublishPlugin
    from qubesbuilder.plugins.publish_deb import DEBPublishPlugin
    from qubesbuilder.plugins.publish_windows import WindowsPublishPlugin

    failures = []

    # --- Case 1: RPMPublishPlugin source-hash change ---
    with tempfile.TemporaryDirectory() as td_s:
        td = Path(td_s)
        cfg, comp, artifacts = make_config_and_component(td)
        dist = QubesDistribution("vm-fc41")
        (artifacts / "rpmdb/TESTKEY1234567890").mkdir(parents=True)

        plug = RPMPublishPlugin(component=comp, dist=dist, config=cfg, stage="publish"); plug.check_dependencies = lambda: None
        # Stub metadata signing so we isolate target_dir & stale-RPM unlinking cleanly
        meta_repos = []
        plug.create_and_sign_repository_metadata = lambda repository_publish: meta_repos.append(repository_publish)
        plug.executor.run = lambda cmd, *a, **kw: None

        prep_dir = plug.get_dist_component_artifacts_dir("prep")
        build_dir = plug.get_dist_component_artifacts_dir("build")
        pub_dir = plug.get_dist_component_artifacts_dir("publish")
        (build_dir / "rpm").mkdir(parents=True)
        prep_dir.mkdir(parents=True)
        pub_dir.mkdir(parents=True)

        # Simulate old RPM published in current-testing under old_hash, then rebuilt with new_rpm under new_hash
        old_target_rpm_dir = plug.get_target_dir("current-testing") / "rpm"
        old_target_rpm_dir.mkdir(parents=True)
        stale_rpm_in_repo = old_target_rpm_dir / "demo-1.0.0-1.fc41.x86_64.rpm"
        stale_rpm_in_repo.write_bytes(b"OLD_BUILD_RPM_BYTES")

        (build_dir / "rpm/demo-1.0.0-1.fc41.x86_64.rpm").write_bytes(b"NEW_BUILD_RPM_BYTES")
        (prep_dir / "demo-1.0.0-1.fc41.src.rpm").write_bytes(b"NEW_SRPM_BYTES")
        (build_dir / "rpm/demo.buildinfo").write_bytes(b"BUILDINFO")

        plug.save_dist_artifacts_info("build", "demo.spec", {
            "rpms": ["demo-1.0.0-1.fc41.x86_64.rpm"],
            "srpm": "demo-1.0.0-1.fc41.src.rpm", "buildinfo": "demo.buildinfo",
            "source-hash": "NEW_HASH_222",
        })
        plug.save_dist_artifacts_info("publish", "demo.spec", {
            "rpms": ["demo-1.0.0-1.fc41.x86_64.rpm"],
            "srpm": "demo-1.0.0-1.fc41.src.rpm", "buildinfo": "demo.buildinfo",
            "source-hash": "OLD_HASH_111",
            "repository-publish": [{"name": "current-testing", "timestamp": "202612120100"}],
        })

        err1 = None
        try:
            plug.run(repository_publish="security-testing")
        except Exception as e:
            err1 = f"{type(e).__name__}: {e}"

        dict_passed = any(not isinstance(r, str) for r in meta_repos)
        stale_left = stale_rpm_in_repo.exists()
        print(f"[Case 1: publish_rpm source-hash change] err={err1!r} dict_passed={dict_passed} stale_rpm_left_in_repo={stale_left}")
        if err1 is not None or dict_passed or stale_left:
            failures.append("Case 1")

    # --- Case 2: ArchlinuxPublishPlugin source-hash change ---
    with tempfile.TemporaryDirectory() as td_s:
        td = Path(td_s)
        cfg, comp, artifacts = make_config_and_component(td)
        dist = QubesDistribution("vm-archlinux")
        plug = ArchlinuxPublishPlugin(component=comp, dist=dist, config=cfg, stage="publish"); plug.check_dependencies = lambda: None
        plug.sign_metadata = lambda *a, **kw: None
        plug.executor.run = lambda cmd, *a, **kw: None

        sign_dir = plug.get_dist_component_artifacts_dir("sign")
        (sign_dir / "keyring").mkdir(parents=True)
        build_dir = plug.get_dist_component_artifacts_dir("build")
        (build_dir / "pkgs").mkdir(parents=True)
        pkg_name = "demo-1.0.0-1-x86_64.pkg.tar.zst"
        (build_dir / "pkgs" / pkg_name).write_bytes(b"PKG")
        (build_dir / "pkgs" / f"{pkg_name}.sig").write_bytes(b"SIG")

        db_path = plug.get_repository_db("current-testing")
        db_path.parent.mkdir(parents=True, exist_ok=True)
        db_path.write_bytes(b"DB")

        plug.save_dist_artifacts_info("build", "archlinux", {
            "packages": [pkg_name],
            "source-hash": "NEW_HASH_222",
        })
        plug.save_dist_artifacts_info("publish", "archlinux", {
            "packages": [pkg_name],
            "source-hash": "OLD_HASH_111",
            "repository-publish": [{"name": "current-testing", "timestamp": "202612120100"}],
        })

        err2 = None
        try:
            plug.run(repository_publish="security-testing")
        except Exception as e:
            err2 = f"{type(e).__name__}: {e}"
        print(f"[Case 2: publish_archlinux source-hash change] err={err2!r}")
        if err2 is not None:
            failures.append("Case 2")

    # --- Case 3: DEBPublishPlugin unpublish rollback to previous published version ---
    with tempfile.TemporaryDirectory() as td_s:
        td = Path(td_s)
        # Current version 1.0.0-2, historical published version 1.0.0-1
        cfg, comp, artifacts = make_config_and_component(td, version="1.0.0", rel="2")
        dist = QubesDistribution("vm-bookworm")
        plug = DEBPublishPlugin(component=comp, dist=dist, config=cfg, stage="publish"); plug.check_dependencies = lambda: None
        plug.sign_metadata = lambda *a, **kw: None
        cmds_ran = []
        plug.executor.run = lambda cmd, *a, **kw: cmds_ran.extend(cmd)

        # Populate current 1.0.0-2 artifacts
        for stg in ("sign", "build", "publish"):
            plug.get_dist_component_artifacts_dir(stg).mkdir(parents=True, exist_ok=True)
        (plug.get_dist_component_artifacts_dir("sign") / "keyring").mkdir(exist_ok=True)
        cur_build = plug.get_dist_component_artifacts_dir("build")
        for f in ("demo_1.0.0-2.dsc", "demo_1.0.0-2_amd64.changes", "demo_1.0.0-2_amd64.buildinfo"):
            (cur_build / f).write_text("CUR")
        plug.save_dist_artifacts_info("build", "debian", {
            "dsc": "demo_1.0.0-2.dsc",
            "changes": "demo_1.0.0-2_amd64.changes",
            "buildinfo": "demo_1.0.0-2_amd64.buildinfo",
            "package-release-name-full": "demo_1.0.0-2",
            "source-hash": "H2",
        })
        plug.save_dist_artifacts_info("publish", "debian", {
            "changes": "demo_1.0.0-2_amd64.changes",
            "package-release-name-full": "demo_1.0.0-2",
            "source-hash": "H2",
            "repository-publish": [{"name": "current-testing", "timestamp": "202612120200"}],
        })

        # Populate historical 1.0.0-1 artifacts
        hist_base = artifacts / "components/demo-comp/1.0.0-1" / dist.distribution
        for stg in ("sign/keyring", "build", "publish"):
            (hist_base / stg).mkdir(parents=True, exist_ok=True)
        for f in ("demo_1.0.0-1.dsc", "demo_1.0.0-1_amd64.changes", "demo_1.0.0-1_amd64.buildinfo"):
            (hist_base / "build" / f).write_text("PREV")
        plug.save_artifacts_info("build", "debian", {
            "dsc": "demo_1.0.0-1.dsc",
            "changes": "demo_1.0.0-1_amd64.changes",
            "buildinfo": "demo_1.0.0-1_amd64.buildinfo",
            "package-release-name-full": "demo_1.0.0-1",
            "source-hash": "H1",
        }, artifacts_dir=hist_base / "build")
        plug.save_artifacts_info("publish", "debian", {
            "changes": "demo_1.0.0-1_amd64.changes",
            "package-release-name-full": "demo_1.0.0-1",
            "source-hash": "H1",
            "repository-publish": [{"name": "current-testing", "timestamp": "202612120100"}],
        }, artifacts_dir=hist_base / "publish")

        plug.run(repository_publish="current-testing", unpublish=True)
        republished_prev = any("include " in c and "demo_1.0.0-1_amd64.changes" in c for c in cmds_ran)
        republished_wrong_cur = any("include " in c and "demo_1.0.0-2_amd64.changes" in c for c in cmds_ran)
        print(f"[Case 3: publish_deb unpublish rollback] republished_1.0.0-1={republished_prev} republished_wrong_1.0.0-2={republished_wrong_cur}")
        if not republished_prev or republished_wrong_cur:
            failures.append("Case 3")

    # --- Case 4: WindowsPublishPlugin sign_digest() self-inclusion on 2nd build target ---
    with tempfile.TemporaryDirectory() as td_s:
        td = Path(td_s)
        cfg, comp, artifacts = make_config_and_component(td)
        dist = QubesDistribution("vm-win10")
        plug = WindowsPublishPlugin(component=comp, dist=dist, config=cfg, stage="publish")
        # Stub GPG command in executor to write detached .asc placeholder
        cfg_exec = cfg.get_executor_from_config("publish", plug)
        orig_get_exec = cfg.get_executor_from_config
        class DummyExec:
            def run(self, cmd):
                pass
        cfg.get_executor_from_config = lambda *a, **kw: DummyExec()

        comp_dir = td / "win_repo/demo-comp_1.0.0"
        (comp_dir / "bin").mkdir(parents=True)
        (comp_dir / "bin/a.exe").write_bytes(b"EXE_A")
        plug.sign_digest(component_dir=comp_dir, sign_key="TESTKEY1234567890")
        (comp_dir / "bin/b.exe").write_bytes(b"EXE_B")
        plug.sign_digest(component_dir=comp_dir, sign_key="TESTKEY1234567890")

        sums_txt = (comp_dir / "SHA256SUMS").read_text()
        self_hashed = "SHA256SUMS" in sums_txt
        chk = subprocess.run(["sha256sum", "-c", "SHA256SUMS"], cwd=comp_dir, capture_output=True, text=True)
        print(f"[Case 4: publish_windows multi-target sign_digest] self_hashed={self_hashed} sha256sum_check_rc={chk.returncode}")
        if self_hashed or chk.returncode != 0:
            failures.append("Case 4")

    if failures:
        print(f"OVERALL: FAIL ({', '.join(failures)})")
        sys.exit(1)
    print("OVERALL: PASS (all 4 publish plugin bugs fixed & sha256sum -c clean)")


if __name__ == "__main__":
    main()
