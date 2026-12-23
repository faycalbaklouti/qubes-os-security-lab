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
    vchan_dir = f"{base}/qubes-core-vchan-xen/vchan"
    libqrexec_srcs = sorted(glob.glob(f"{qrexec_dir}/libqrexec/*.c"))
    out_bin = os.path.join(WORK_DIR, f"bin_h08_{tree}")

    wraps = [
        "xs_open", "xs_close", "xs_read", "xs_rm", "xs_watch", "xs_unwatch",
        "xs_check_watch", "xs_fileno",
        "xs_directory", "xs_transaction_start", "xs_transaction_end",
        "xc_interface_open", "xc_interface_close", "xc_domain_getinfo",
        "xc_evtchn_notify", "xc_evtchn_status",
        "libxenvchan_server_init", "libxenvchan_client_init", "libxenvchan_close",
        "libxenvchan_fd_for_select", "libxenvchan_is_open", "libxenvchan_wait",
        "libxenvchan_data_ready", "libxenvchan_buffer_space",
        "libxenvchan_recv", "libxenvchan_send", "libxenvchan_read", "libxenvchan_write",
        "libvchan_close", "clock_gettime",
    ]
    wrap_flags = [f"-Wl,--wrap={w}" for w in wraps]

    cmd = [
        "gcc",
        "-std=gnu11",
        "-D_GNU_SOURCE=1",
        "-Wall",
        "-Wextra",
        "-fsanitize=address,undefined",
        "-g",
        "-O1",
        f"-I{qrexec_dir}/agent",
        f"-I{qrexec_dir}/libqrexec",
        f"-I{vchan_dir}",
        os.path.join(WORK_DIR, "h08_handle_data_client_leak.c"),
        f"{qrexec_dir}/agent/qrexec-agent-data.c",
        *libqrexec_srcs,
        f"{vchan_dir}/init.c",
        f"{vchan_dir}/io.c",
        *wrap_flags,
        "-o",
        out_bin,
    ]
    res = subprocess.run(cmd, capture_output=True, text=True)
    print(f"[{tree}] gcc ASan/UBSan compile rc={res.returncode} stderr_lines={len(res.stderr.splitlines())}")
    if res.returncode != 0:
        print(res.stderr)
        sys.exit(1)
    return out_bin


def check_sibling_timeout_close(tree: str) -> None:
    base = f"<lanes>/qubeswave/trees/{tree}/qubes-core-qrexec"
    qc = open(f"{base}/daemon/qrexec-client.c", encoding="utf-8").read()
    qdc = open(f"{base}/daemon/qrexec-daemon-common.c", encoding="utf-8").read()
    qad = open(f"{base}/agent/qrexec-agent-data.c", encoding="utf-8").read()
    idx = qad.find("int handle_data_client(")
    fn_body = qad[idx:idx + 1400]
    has_close_in_timeout = "libvchan_close" in fn_body.split("buffer_init")[0]
    print(
        f"[{tree}] Sibling comparison: qrexec-client.c has libvchan_close on timeout={'libvchan_close(data_vchan)' in qc} | "
        f"qrexec-daemon-common.c has libvchan_close on timeout={'libvchan_close(data_vchan)' in qdc} | "
        f"agent/qrexec-agent-data.c:handle_data_client calls libvchan_close before exit(1)={has_close_in_timeout}"
    )
    assert not has_close_in_timeout


def main() -> None:
    for tree in ("r44", "r43"):
        print("=" * 72)
        print(f"Q43-D-0012-03 HARNESS — TREE={tree}")
        print("=" * 72)
        check_sibling_timeout_close(tree)
        c_bin = compile_c_harness(tree)
        xs_dir = tempfile.mkdtemp(prefix=f"h08_xs_{tree}_", dir="/tmp")
        try:
            env = os.environ.copy()
            env["ASAN_OPTIONS"] = "detect_leaks=0"
            res = subprocess.run([c_bin, xs_dir], env=env, capture_output=True, text=True)
            print(res.stdout, end="")
            if res.returncode != 0:
                print("STDERR:\n" + res.stderr)
                sys.exit(res.returncode)
            assert "TEST1_TIMEOUT_EXIT: child_exit=1 leaked_xs_nodes_port513=3" in res.stdout
            assert "TEST2_STALE_PORT_REUSE: client_init_async_finish_ret=-1 libxenvchan_client_init_attempts=1" in res.stdout
            assert "TEST3_CONTROL_WITH_LIBVCHAN_CLOSE: nodes_before=3 nodes_after=0 xs_rm_calls=1 client_async_finish_ret=1" in res.stdout
            assert "TEST4_MULTI_PORT_LEAK: timed_out_ports=6 total_leaked_xs_entries=18 (3 per port)" in res.stdout
            print(f"[{tree}] PASS: Q43-D-0012-03 reproduced on real qrexec-agent-data.c + vchan_timeout.c + vchan-xen init.c/io.c!")
        finally:
            shutil.rmtree(xs_dir, ignore_errors=True)


if __name__ == "__main__":
    main()
