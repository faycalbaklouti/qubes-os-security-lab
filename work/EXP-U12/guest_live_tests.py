#!/usr/bin/env python3
import asyncio
import glob
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile
import time
from unittest import mock

STAGE = pathlib.Path("/tmp/u12-stage")


def run_info():
    print("=== GUEST ENVIRONMENT (LIVE QUBES OS 4.3.2 APPVM) ===", flush=True)
    print("hostname:", subprocess.check_output(["hostname"], text=True).strip())
    print("whoami:", subprocess.check_output(["id"], text=True).strip())
    print("boot_id:", pathlib.Path("/proc/sys/kernel/random/boot_id").read_text().strip())
    print("kernel:", subprocess.check_output(["uname", "-r"], text=True).strip())
    pkgs = subprocess.run([
        "rpm", "-q",
        "qubes-core-agent", "qubes-core-agent-thunar",
        "qubes-pdf-converter", "qubes-img-converter", "python3-qubesimgconverter",
        "exo", "xdg-utils", "xfce4-panel"
    ], capture_output=True, text=True, check=False).stdout
    print(pkgs.strip())
    print("XDG_CURRENT_DESKTOP:", os.environ.get("XDG_CURRENT_DESKTOP"))
    print("DISPLAY:", os.environ.get("DISPLAY"), flush=True)


def send_openinvm_payload(header_name: str, body: bytes) -> bytes:
    hdr = header_name.encode("ascii")
    assert len(hdr) < 256
    return hdr + b"\x00" * (256 - len(hdr)) + body


def test_live_f01():
    print("\n=== LIVE FINDING 01: qubes.OpenInVM / qubes-open .desktop execution ===", flush=True)
    marker = pathlib.Path("/tmp/u12-live-desktop-marker")
    if marker.exists():
        marker.unlink()

    desktop_body = (
        "[Desktop Entry]\n"
        "Type=Application\n"
        "Name=BenignMarker\n"
        f"Exec=/usr/bin/touch {marker}\n"
    ).encode()

    # Check GIO MIME mapping on shipped fedora-44-xfce
    with tempfile.TemporaryDirectory(prefix="u12-gio-") as td:
        kd = pathlib.Path(td) / "report.kdelnk"
        kd.write_bytes(desktop_body)
        gio_info = subprocess.check_output(
            ["gio", "info", "-a", "standard::content-type", str(kd)], text=True
        ).strip()
        gio_mime = subprocess.check_output(
            ["gio", "mime", "application/x-desktop"], text=True
        ).splitlines()[0]
        print("[pre-f01] gio_info:", " | ".join(l.strip() for l in gio_info.splitlines()))
        print("[pre-f01] gio_mime:", gio_mime, flush=True)

    # 1. Pre-fix: invoke real /etc/qubes-rpc/qubes.OpenInVM with view-only-report.desktop
    env = {**os.environ, "QREXEC_REMOTE_DOMAIN": "untrusted"}
    payload = send_openinvm_payload("view-only-report.desktop", desktop_body)
    proc = subprocess.run(
        ["/etc/qubes-rpc/qubes.OpenInVM"],
        input=payload,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        env=env,
        timeout=20,
    )
    for _ in range(15):
        if marker.exists():
            break
        time.sleep(0.1)
    pre_executed = marker.exists()
    print(f"[pre-f01] OpenInVM(view-only-report.desktop) rc={proc.returncode} marker_created={pre_executed}", flush=True)
    assert pre_executed, "Expected unpatched fedora-44-xfce OpenInVM to execute .desktop!"
    marker.unlink()

    # 2. Install minimal patch inside throwaway AppVM
    import qubesagent.xdg as qxdg
    xdg_dst = pathlib.Path(qxdg.__file__)
    subprocess.check_call(["sudo", "install", "-m", "0644", str(STAGE / "patched_xdg.py"), str(xdg_dst)])
    subprocess.check_call(["sudo", "install", "-m", "0755", str(STAGE / "qubes-open"), "/usr/bin/qubes-open"])

    # 3. Post-fix: invoke real /etc/qubes-rpc/qubes.OpenInVM with view-only-report.desktop
    p_post = subprocess.Popen(
        ["/etc/qubes-rpc/qubes.OpenInVM"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        env=env,
    )
    assert p_post.stdin is not None
    p_post.stdin.write(payload)
    p_post.stdin.close()
    zenity_seen = False
    for _ in range(40):
        time.sleep(0.15)
        z = subprocess.run(["pgrep", "-af", "zenity --error"], capture_output=True, text=True)
        if z.returncode == 0:
            zenity_seen = True
            print("[post-f01] error_dialog_shown:", z.stdout.strip().splitlines()[0], flush=True)
            subprocess.run(["pkill", "-f", "zenity --error"], check=False)
            break
    p_post.wait(timeout=15)
    post_executed = marker.exists()
    print(f"[post-f01] OpenInVM(view-only-report.desktop) marker_created={post_executed} zenity_error_dialog={zenity_seen}", flush=True)
    assert not post_executed and zenity_seen, "Patched OpenInVM must block .desktop and show error dialog"

    with tempfile.TemporaryDirectory(prefix="u12-post-") as td:
        for fn in ("TEST.DESKTOP", "panel.kdelnk"):
            fp = pathlib.Path(td) / fn
            fp.write_bytes(desktop_body)
            r = subprocess.run(["/usr/bin/qubes-open", str(fp)], capture_output=True, text=True)
            print(f"[post-f01] qubes-open({fn}) rc={r.returncode} stderr={r.stderr.strip()!r}", flush=True)
            assert r.returncode != 0

    # 4. Normal-use regression check: real OpenInVM with view-only-hello.txt opens viewer on :0
    txt_payload = send_openinvm_payload("view-only-hello.txt", b"Hello from live bare-metal Qubes 4.3.2 regression test\n")
    p_reg = subprocess.Popen(
        ["/etc/qubes-rpc/qubes.OpenInVM"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        env=env,
    )
    assert p_reg.stdin is not None
    p_reg.stdin.write(txt_payload)
    p_reg.stdin.close()
    viewer_opened = False
    for _ in range(50):
        time.sleep(0.2)
        m = subprocess.run(["pgrep", "-af", "/tmp/untrusted-.*/hello.txt"], capture_output=True, text=True)
        lines = [ln for ln in m.stdout.splitlines() if not any(w in ln for w in ("pidwait", "pgrep", "qubes-open", "xdg-open", "exo-open"))]
        if lines:
            viewer_opened = True
            print("[post-f01-regression] viewer_process:", lines[0], flush=True)
            os.kill(int(lines[0].split()[0]), 15)
            break
    p_reg.wait(timeout=15)
    assert viewer_opened, "Regression check: view-only-hello.txt must still open in text viewer"


def run_f02_case(tag: str):
    helper = STAGE / "f02_case.py"
    helper.write_text('''import asyncio, pathlib, tempfile
from unittest import mock
from qubespdfconverter import client

with tempfile.TemporaryDirectory(dir="/tmp", prefix="u12-tmp-") as td_tmp, \\
     tempfile.TemporaryDirectory(dir="/home/user", prefix="u12-home-") as td_home:
    bundle = pathlib.Path(td_home) / "bundle"
    bundle.mkdir()
    canary = pathlib.Path(td_home) / "canary.txt"
    canary.write_text("VAULT_SECRET_INTACT\\n")
    src = bundle / "doc.pdf"
    src.write_bytes(b"%PDF-1.4\\n%%EOF\\n")
    (bundle / "doc.trusted.pdf").symlink_to(canary)

    job = client.Job(src, 0)
    out = pathlib.Path(td_tmp) / "doc.trusted.pdf"
    out.write_bytes(b"%PDF-1.3\\nOVERWRITTEN\\n%%EOF\\n")
    job.output = out
    job.base = mock.MagicMock()
    job.base.sanitize = mock.AsyncMock(return_value=None)
    job.proc = mock.MagicMock()
    job.proc.returncode = 0
    job.proc.wait = mock.AsyncMock(return_value=0)
    err = None
    try:
        asyncio.run(job._start(pathlib.Path(td_home) / "arch", 4, False))
    except Exception as e:
        err = f"{type(e).__name__}: {e}"
    overwritten = canary.read_bytes() != b"VAULT_SECRET_INTACT\\n"
    print(f"err={err!r} canary_overwritten={overwritten}")
''')
    out = subprocess.check_output(["python3", str(helper)], text=True).strip()
    print(f"[{tag}] {out}", flush=True)
    return out


def test_live_f02():
    print("\n=== LIVE FINDING 02: qubes-pdf-converter cross-FS (/tmp -> /home/user) symlink overwrite ===", flush=True)
    dev_tmp = os.stat("/tmp").st_dev
    dev_home = os.stat("/home/user").st_dev
    print(f"[live-f02] st_dev(/tmp)={dev_tmp} st_dev(/home/user)={dev_home} cross_fs={dev_tmp != dev_home}", flush=True)
    assert dev_tmp != dev_home

    pre_out = run_f02_case("pre-f02")
    assert "canary_overwritten=True" in pre_out

    import qubespdfconverter.client as qpdfc
    subprocess.check_call(["sudo", "install", "-m", "0644", str(STAGE / "patched_client.py"), str(qpdfc.__file__)])

    post_out = run_f02_case("post-f02")
    assert "canary_overwritten=False" in post_out and "RepresentationError" in post_out


def test_live_f03():
    print("\n=== LIVE FINDING 03: qopen-in-vm >248-byte full-path truncation ===", flush=True)
    def run_qopen(bin_path: str, tag: str):
        with tempfile.TemporaryDirectory(dir="/home/user", prefix="u12-f03-") as td:
            base = pathlib.Path(td)
            pad = max(10, 246 - len(str(base)))
            long_p = base / ("d" * pad)
            ro = long_p / "readonly_dir"
            ro.mkdir(parents=True)
            f = ro / "notes.txt"
            f.write_text("ORIG\n")
            ro.chmod(0o555)
            try:
                bdir = base / "bin"
                bdir.mkdir()
                mz = bdir / "zenity"
                mz.write_text("#!/bin/sh\nexit 0\n")
                mz.chmod(0o755)
                before = set(glob.glob("/tmp/file_edited_in_dvm.*"))
                env = {**os.environ, "PATH": f"{bdir}:" + os.environ["PATH"]}
                p = subprocess.run([bin_path, str(f)], input=b"EDITED\n", capture_output=True, env=env)
                after = set(glob.glob("/tmp/file_edited_in_dvm.*")) - before
                saved = any(pathlib.Path(x).read_bytes() == b"EDITED\n" for x in after)
                for x in after:
                    os.unlink(x)
                leaked = [x.name for x in long_p.iterdir() if x.name != "readonly_dir"]
                out = f"rc={p.returncode} saved_to_tmp={saved} leaked={leaked}"
                print(f"[{tag}] {out}", flush=True)
                return out
            finally:
                ro.chmod(0o755)

    pre_out = run_qopen("/usr/lib/qubes/qopen-in-vm", "pre-f03")
    assert "rc=1" in pre_out and "saved_to_tmp=False" in pre_out

    subprocess.check_call(["sudo", "install", "-m", "0755", str(STAGE / "qopen-in-vm-patched"), "/usr/lib/qubes/qopen-in-vm"])
    post_out = run_qopen("/usr/lib/qubes/qopen-in-vm", "post-f03")
    assert "rc=0" in post_out and "saved_to_tmp=True" in post_out and "leaked=[]" in post_out


def test_live_f04():
    print("\n=== LIVE FINDING 04: initialize_home chown -h & Nautilus recent:// URI decoding ===", flush=True)
    helper = STAGE / "f04_root.py"
    helper.write_text('''import os, pathlib, subprocess, sys, tempfile
funcs_path, tag = sys.argv[1], sys.argv[2]
with tempfile.TemporaryDirectory(prefix="u12-f04-") as td:
    base = pathlib.Path(td)
    hroot = base / "rw_home"
    uhome = hroot / "user"
    uhome.mkdir(parents=True)
    outside = base / "root_owned_target"
    outside.write_text("root_secret\\n")
    os.chown(outside, 0, 0)
    os.chown(uhome, 1002, 1002)
    sym = uhome / "link"
    sym.symlink_to(outside)
    os.lchown(sym, 1002, 1002)
    cmd = f". {funcs_path}; initialize_home {hroot} ifneeded"
    subprocess.run(["/bin/bash", "-e", "-c", cmd], check=True)
    st = os.stat(outside)
    lst = os.lstat(sym)
    print(f"[{tag}] outside_uid:gid={st.st_uid}:{st.st_gid} symlink_lstat={lst.st_uid}:{lst.st_gid}")
    sys.exit(0 if ((tag == "pre-f04" and st.st_uid == 1000) or (tag == "post-f04" and st.st_uid == 0 and lst.st_uid == 1000)) else 1)
''')
    subprocess.check_call(["sudo", "python3", str(helper), "/usr/lib/qubes/init/functions", "pre-f04"])
    subprocess.check_call(["sudo", "python3", str(helper), str(STAGE / "functions"), "post-f04"])
    from gi.repository import Gio
    uri = "file:///home/user/My%20Report%202026.pdf"
    print(f"[pre-f04] target_uri[7:] -> {uri[7:]!r}")
    print(f"[post-f04] Gio.File.new_for_uri().get_path() -> {Gio.File.new_for_uri(uri).get_path()!r}", flush=True)


if __name__ == "__main__":
    run_info()
    test_live_f01()
    test_live_f02()
    test_live_f03()
    test_live_f04()
    print("\nALL 4 LIVE BARE-METAL QUBES OS 4.3.2 TESTS PASSED!", flush=True)
