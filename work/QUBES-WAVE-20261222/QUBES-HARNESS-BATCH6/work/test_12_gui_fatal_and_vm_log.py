import os
import re
import shutil
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET

WORK = os.path.dirname(os.path.abspath(__file__))

def test_gui_fatal(rel):
    base = f"<lanes>/qubeswave/trees/{rel}"
    rpc_dir = f"{base}/qubes-core-agent-linux/qubes-rpc"
    qlib_dir = f"{base}/qubes-linux-utils/qrexec-lib"
    bin_gf = f"{WORK}/bin_12_gui_fatal_{rel}"

    r_cc = subprocess.run([
        "gcc", "-O1", "-g", "-Wall", "-Wextra",
        "-fsanitize=address,undefined", "-fno-omit-frame-pointer",
        "-Wl,--wrap=execlp",
        f"-I{rpc_dir}", f"-I{qlib_dir}",
        f"{WORK}/test_12_gui_fatal_drv.c",
        f"{rpc_dir}/gui-fatal.c",
        f"{qlib_dir}/pack.c",
        f"{qlib_dir}/ioall.c",
        f"{qlib_dir}/crc32.c",
        f"{qlib_dir}/copy-file.c",
        "-o", bin_gf,
    ], capture_output=True, text=True)
    if r_cc.returncode != 0:
        print("GUI-FATAL CC FAILED:", r_cc.stderr)
        sys.exit(1)
    warn_cnt = len([l for l in r_cc.stderr.splitlines() if l.strip()])
    print(f"[{rel}] Q44-G-0150-03 ASan/UBSan gui-fatal+pack compile: rc=0 warning_lines={warn_cnt}")

    r_zen = subprocess.run([bin_gf], env={**os.environ, "ASAN_OPTIONS": "detect_leaks=0"}, capture_output=True, text=True, check=True)
    r_kd = subprocess.run([bin_gf], env={**os.environ, "MOCK_ZENITY_ENOENT": "1", "ASAN_OPTIONS": "detect_leaks=0"}, capture_output=True, text=True, check=True)

    zen_line = [l for l in r_zen.stdout.splitlines() if l.startswith("EXEC_INTERCEPT")][0]
    kd_line = [l for l in r_kd.stdout.splitlines() if l.startswith("EXEC_INTERCEPT")][0]

    m = re.search(r"argv\[3\]=<<(.*)>> has_no_markup=", zen_line)
    dialog_msg = m.group(1) if m else ""
    root_el = ET.fromstring(f"<pango>{dialog_msg}</pango>")
    tags = [el.tag for el in root_el.iter() if el.tag != "pango"]
    hrefs = [el.attrib.get("href") for el in root_el.iter() if "href" in el.attrib]

    print(f"[{rel}] Zenity path: {zen_line}")
    print(f"[{rel}] KDialog fallback: {kd_line}")
    print(f"[{rel}] Parsed XML/Pango/QtRichText elements in dialog_msg: tags={tags} hrefs={hrefs}")

def test_vm_log():
    r43_vmlog = "<lanes>/qubeswave/trees/r43/qubes-core-agent-linux/qubes-rpc/vm-log.c"
    r44_base = "<lanes>/qubeswave/trees/r44"
    r44_vmlog = f"{r44_base}/qubes-core-agent-linux/qubes-rpc/vm-log.c"
    print(f"[r43] Q44-G-0156-01 vm-log.c exists={os.path.exists(r43_vmlog)}")
    print(f"[r44] Q44-G-0156-01 vm-log.c exists={os.path.exists(r44_vmlog)}")

    inc_shim = os.path.join(WORK, "_inc_qubes")
    os.makedirs(os.path.join(inc_shim, "qubes"), exist_ok=True)
    dst_h = os.path.join(inc_shim, "qubes", "pure.h")
    if not os.path.lexists(dst_h):
        os.symlink(f"{r44_base}/qubes-linux-utils/qrexec-lib/pure.h", dst_h)

    bin_vl = f"{WORK}/bin_12_vm_log_r44"
    r_cc = subprocess.run([
        "gcc", "-O1", "-g", "-Wall", "-Wextra",
        "-fsanitize=address,undefined", "-fno-omit-frame-pointer",
        f"-I{r44_base}/qubes-core-qubesdb/include",
        f"-I{inc_shim}",
        r44_vmlog,
        f"{r44_base}/qubes-linux-utils/qrexec-lib/qube-name.c",
        f"{r44_base}/qubes-linux-utils/qrexec-lib/unicode.c",
        f"{WORK}/test_12_vmlog_qdb_stub.c",
        "-o", bin_vl,
    ], capture_output=True, text=True)
    if r_cc.returncode != 0:
        print("VM-LOG CC FAILED:", r_cc.stderr)
        sys.exit(1)
    warn_cnt = len([l for l in r_cc.stderr.splitlines() if l.strip()])
    print(f"[r44] Q44-G-0156-01 ASan/UBSan vm-log compile: rc=0 warning_lines={warn_cnt}")

    tdir = tempfile.mkdtemp(prefix="vmlog12_", dir=WORK)
    try:
        for msg_len in (24, 200, 1000):
            lp = os.path.join(tdir, f"strace_{msg_len}.log")
            inp = "<6>" + ("A" * msg_len) + "\n"
            r_st = subprocess.run(
                ["strace", "-e", "trace=write", bin_vl],
                input=inp,
                env={
                    **os.environ,
                    "QREXEC_REMOTE_DOMAIN": "untrusted-vm",
                    "MOCK_LOG_BACKEND": f"file://{lp}",
                    "ASAN_OPTIONS": "detect_leaks=0",
                },
                capture_output=True, text=True,
            )
            file_writes = [l.strip() for l in r_st.stderr.splitlines() if l.startswith("write(") and not l.startswith("write(1,")]
            print(f"[r44] strace write() calls on log fd for msg_len={msg_len}: count={len(file_writes)} calls={[w[:85] for w in file_writes]}")

        shared_log = os.path.join(tdir, "shared.log")
        line_a = "<6>dom0 <6> <6>FORGED_COL0_FROM_START " + ("X" * 160) + "dom0 <6> <6>FORGED_AT_STAGE128\n"
        line_b = "<6>" + ("Y" * 108) + "dom0 <6> <6>FORGED_EXACT_128_BOUNDARY\n"
        payload_a = line_a * 2000
        payload_b = line_b * 2000

        procs = []
        for idx, pay in enumerate([payload_b, payload_b, payload_b, payload_b]):
            p = subprocess.Popen(
                [bin_vl],
                stdin=subprocess.PIPE,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                env={
                    **os.environ,
                    "QREXEC_REMOTE_DOMAIN": "untrusted-vm",
                    "MOCK_LOG_BACKEND": f"file://{shared_log}",
                    "ASAN_OPTIONS": "detect_leaks=0",
                },
                text=True,
            )
            procs.append((p, pay))

        import threading
        def feed(proc, data):
            proc.stdin.write(data)
            proc.stdin.close()
        threads = [threading.Thread(target=feed, args=(p, pay)) for p, pay in procs]
        for t in threads:
            t.start()
        for t in threads:
            t.join()
        for p, _ in procs:
            p.wait(timeout=30)

        with open(shared_log) as lf:
            out_lines = lf.readlines()

        col0_dom0 = [l.strip() for l in out_lines if l.startswith("dom0 <6> ")]
        unprefixed = [l.strip() for l in out_lines if not l.startswith("untrusted-vm <6> ")]
        midline_split = [l.strip() for l in out_lines if l.count("untrusted-vm <6> ") > 1]
        print(f"[r44] Single-sender (4x concurrent 'untrusted-vm' -> shared file://): "
              f"total_lines={len(out_lines)} unprefixed_lines={len(unprefixed)} "
              f"midline_interleaved={len(midline_split)} col0_forged_as_dom0={len(col0_dom0)}")
        if col0_dom0:
            print(f"[r44] Verbatim forged col-0 line sample: {col0_dom0[0][:140]!r}")
        elif unprefixed:
            print(f"[r44] Verbatim unprefixed line sample: {unprefixed[0][:140]!r}")
    finally:
        shutil.rmtree(tdir, ignore_errors=True)

if __name__ == "__main__":
    for rel in ("r44", "r43"):
        print(f"================ {rel.upper()} GUI-FATAL VERIFICATION ================")
        test_gui_fatal(rel)
    print("================ VM-LOG VERIFICATION (R44 vs R43) ================")
    test_vm_log()
