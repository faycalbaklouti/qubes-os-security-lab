import glob
import os
import shutil
import subprocess
import sys
import tempfile

WORK_DIR = os.path.dirname(os.path.abspath(__file__))


def compile_c_harness(tree: str) -> str:
    base = f"<lanes>/qubeswave/trees/{tree}"
    qrexec_dir = f"{base}/qubes-core-qrexec"
    vchan_inc = f"{base}/qubes-core-vchan-xen/vchan"
    libqrexec_srcs = sorted(glob.glob(f"{qrexec_dir}/libqrexec/*.c"))
    out_bin = os.path.join(WORK_DIR, f"bin_h03_{tree}")
    cmd = [
        "gcc",
        "-std=gnu11",
        "-D_GNU_SOURCE=1",
        "-Wall",
        "-Wextra",
        "-fsanitize=address,undefined",
        "-pthread",
        "-g",
        "-O1",
        f"-I{qrexec_dir}/daemon",
        f"-I{qrexec_dir}/libqrexec",
        f"-I{vchan_inc}",
        os.path.join(WORK_DIR, "h03_prehandshake_dom0_rpc.c"),
        f"{qrexec_dir}/daemon/qrexec-daemon-common.c",
        *libqrexec_srcs,
        "-o",
        out_bin,
    ]
    res = subprocess.run(cmd, capture_output=True, text=True)
    print(f"[{tree}] gcc ASan/UBSan compile rc={res.returncode} stderr_lines={len(res.stderr.splitlines())}")
    if res.returncode != 0:
        print(res.stderr)
        sys.exit(1)
    return out_bin


def check_default_dom0_policy(tree: str) -> None:
    pol_path = f"<lanes>/qubeswave/trees/{tree}/qubes-core-admin/qubes-rpc-policy/90-default.policy"
    hits = []
    with open(pol_path, "r", encoding="utf-8") as f:
        for idx, line in enumerate(f, 1):
            s = line.strip()
            if s.startswith(("qubes.GetDate ", "qubes.GetRandomizedTime ", "qubes.SyncAppMenus ")) and "allow" in s:
                hits.append(f"L{idx}: {s}")
    print(f"[{tree}] 90-default.policy default-allow dom0 services ({len(hits)}): " + " | ".join(hits))


def main() -> None:
    for tree in ("r44", "r43"):
        print("=" * 72)
        print(f"Q43-D-0016-01 HARNESS — TREE={tree}")
        print("=" * 72)
        check_default_dom0_policy(tree)
        c_bin = compile_c_harness(tree)
        tmp_root = tempfile.mkdtemp(prefix=f"h03_{tree}_", dir="/tmp")
        try:
            svc_dir = os.path.join(tmp_root, "svc")
            cfg_dir = os.path.join(tmp_root, "cfg")
            os.makedirs(svc_dir, exist_ok=True)
            os.makedirs(cfg_dir, exist_ok=True)
            svc_path = os.path.join(svc_dir, "test.Dom0SlowSvc")
            shebang = "#!" + "/bin/sh\n"
            with open(svc_path, "w", encoding="utf-8") as f:
                f.write(shebang + 'printf "%d\\n" "$$" > "$H03_PID_FIFO"\nexec sleep 30\n')
            os.chmod(svc_path, 0o755)

            env = os.environ.copy()
            env["ASAN_OPTIONS"] = "detect_leaks=0"
            res = subprocess.run([c_bin, tmp_root, svc_dir, cfg_dir, "265"], env=env, capture_output=True, text=True)
            print(res.stdout, end="")
            if res.returncode != 0:
                print("STDERR:\n" + res.stderr)
                sys.exit(res.returncode)
            assert "MODE_1(vchan_init_null): run_qrexec_to_dom0_rc=125 pending_slots=0 spawned_dom0_rpc=1 alive=1 orphaned_to_subreaper=1" in res.stdout
            assert "MODE_2(async_finish_fail): run_qrexec_to_dom0_rc=125 pending_slots=0 spawned_dom0_rpc=1 alive=1 orphaned_to_subreaper=1" in res.stdout
            assert "MODE_3(bad_msg_hello): run_qrexec_to_dom0_rc=125 pending_slots=0 spawned_dom0_rpc=1 alive=1 orphaned_to_subreaper=1" in res.stdout
            assert "exceeded_MAX_CLIENTS=YES" in res.stdout
            print(f"[{tree}] PASS: Q43-D-0016-01 reproduced across all 3 failure paths + 265 > MAX_CLIENTS(256) bypass!")
        finally:
            shutil.rmtree(tmp_root, ignore_errors=True)


if __name__ == "__main__":
    main()
