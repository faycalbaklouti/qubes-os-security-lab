import glob
import os
import shutil
import struct
import subprocess
import sys
import tempfile

WORK_DIR = os.path.dirname(os.path.abspath(__file__))
LIBXENVCHAN_A = "/usr/lib/x86_64-linux-gnu/libxenvchan.a"


def compile_binaries(tree: str) -> tuple[str, str]:
    base = f"<lanes>/qubeswave/trees/{tree}"
    qrexec_dir = f"{base}/qubes-core-qrexec"
    vchan_inc = f"{base}/qubes-core-vchan-xen/vchan"
    libqrexec_srcs = sorted(glob.glob(f"{qrexec_dir}/libqrexec/*.c"))

    daemon_bin = os.path.join(WORK_DIR, f"bin_h06_daemon_{tree}")
    agent_bin = os.path.join(WORK_DIR, f"bin_h06_agent_{tree}")

    wrap_flags = [
        "-Wl,--wrap=xenevtchn_notify",
        "-Wl,--wrap=xenevtchn_fd",
        "-Wl,--wrap=xenevtchn_pending",
        "-Wl,--wrap=xenevtchn_unmask",
    ]

    cmd_d = [
        "gcc", "-std=gnu11", "-D_GNU_SOURCE=1", "-Wall", "-Wextra",
        "-fsanitize=address,undefined", "-g", "-O1",
        f"-I{WORK_DIR}", f"-I{qrexec_dir}/daemon", f"-I{qrexec_dir}/libqrexec", f"-I{vchan_inc}",
        os.path.join(WORK_DIR, "h06_daemon_driver.c"),
        f"{qrexec_dir}/daemon/qrexec-daemon-common.c",
        *libqrexec_srcs,
        LIBXENVCHAN_A,
        "-lxengnttab", "-lxenevtchn", "-lxenstore",
        *wrap_flags,
        "-o", daemon_bin,
    ]
    r_d = subprocess.run(cmd_d, capture_output=True, text=True)
    print(f"[{tree}] gcc daemon ASan/UBSan + real libxenvchan.a rc={r_d.returncode} stderr_lines={len(r_d.stderr.splitlines())}")
    if r_d.returncode != 0:
        print(r_d.stderr)
        sys.exit(1)

    cmd_a = [
        "gcc", "-std=gnu11", "-D_GNU_SOURCE=1", "-UHAVE_PAM", "-Wall", "-Wextra",
        "-fsanitize=address,undefined", "-g", "-O1",
        f"-I{WORK_DIR}", f"-I{qrexec_dir}/agent", f"-I{qrexec_dir}/libqrexec", f"-I{vchan_inc}",
        os.path.join(WORK_DIR, "h06_agent_driver.c"),
        f"{qrexec_dir}/agent/qrexec-agent-data.c",
        *libqrexec_srcs,
        LIBXENVCHAN_A,
        "-lxengnttab", "-lxenevtchn", "-lxenstore",
        *wrap_flags,
        "-o", agent_bin,
    ]
    r_a = subprocess.run(cmd_a, capture_output=True, text=True)
    print(f"[{tree}] gcc agent ASan/UBSan + real libxenvchan.a rc={r_a.returncode} stderr_lines={len(r_a.stderr.splitlines())}")
    if r_a.returncode != 0:
        print(r_a.stderr)
        sys.exit(1)

    return daemon_bin, agent_bin


def init_vchan_shm(path: str, order: int) -> None:
    ring_bytes = 1 << order
    total_len = 4096 + 2 * ring_bytes
    hdr = struct.pack("<IIIIHHBBBB", 0, 0, 0, 0, order, order, 1, 1, 0, 0)
    with open(path, "wb") as f:
        f.write(hdr)
        f.write(b"\x00" * (total_len - len(hdr)))


def check_policy_and_systemd(tree: str) -> None:
    base = f"<lanes>/qubeswave/trees/{tree}"
    code = f"""
import asyncio, inspect, sys
sys.path.insert(0, {base!r} + '/qubes-core-qrexec')
import qrexec.policy.parser as qparser
with open({base!r} + '/qubes-core-admin/qubes-rpc-policy/90-default.policy', 'r', encoding='utf-8') as f:
    policy = qparser.StringPolicy(policy=f.read())
sys_info = {{
    'domains': {{
        'dom0': {{'tags': [], 'type': 'AdminVM', 'default_dispvm': None, 'template_for_dispvms': False, 'guivm': None, 'icon': 'adminvm-black', 'uuid': '00000000-0000-0000-0000-000000000000'}},
        'template-attacker': {{'tags': [], 'type': 'TemplateVM', 'default_dispvm': None, 'template_for_dispvms': False, 'guivm': 'dom0', 'icon': 'templatevm-black', 'uuid': '11111111-1111-1111-1111-111111111111'}},
        'sys-net': {{'tags': [], 'type': 'AppVM', 'default_dispvm': None, 'template_for_dispvms': False, 'guivm': 'dom0', 'icon': 'appvm-red', 'uuid': '22222222-2222-2222-2222-222222222222'}},
        'sys-whonix': {{'tags': [], 'type': 'AppVM', 'default_dispvm': None, 'template_for_dispvms': False, 'guivm': 'dom0', 'icon': 'appvm-red', 'uuid': '33333333-3333-3333-3333-333333333333'}},
    }}
}}
req = qparser.Request('qubes.UpdatesProxy', '+' + ('A' * 4065), 'template-attacker', '@default', system_info=sys_info)
res = policy.evaluate(req)
wire = asyncio.run(res.execute()) if inspect.iscoroutinefunction(res.execute) else res.execute()
svc_unit = open({base!r} + '/qubes-core-qrexec/systemd/qubes-qrexec-agent.service', encoding='utf-8').read()
has_restart = any(line.strip().startswith('Restart=') for line in svc_unit.splitlines())
print(f'[{tree}] 0. 90-default.policy eval (4065B arg TemplateVM->@default): parser={{qparser.__file__}} resolution={{type(res).__name__}} target={{res.target!r}} wire_bytes={{len(wire)}} (<4096) | qubes-qrexec-agent.service has Restart=: {{has_restart}}')
assert type(res).__name__ == 'AllowResolution' and res.target == 'sys-net' and len(wire) < 4096 and not has_restart
"""
    r = subprocess.run([sys.executable, "-c", code], capture_output=True, text=True)
    print(r.stdout, end="")
    if r.returncode != 0:
        print(r.stderr)
        sys.exit(r.returncode)


def run_victim_pair(tree: str, label: str, daemon_bin: str, agent_bin: str, arg_len: int, tmp_root: str) -> None:
    shm_path = os.path.join(tmp_root, f"victim_{label}.shm")
    init_vchan_shm(shm_path, 12)
    c2s_r, c2s_w = os.pipe()
    s2c_r, s2c_w = os.pipe()
    os.set_inheritable(c2s_r, True)
    os.set_inheritable(c2s_w, True)
    os.set_inheritable(s2c_r, True)
    os.set_inheritable(s2c_w, True)

    env = os.environ.copy()
    env["ASAN_OPTIONS"] = "detect_leaks=0"

    p_agent = subprocess.Popen(
        [agent_bin, shm_path, "12", str(c2s_r), str(s2c_w)],
        pass_fds=(c2s_r, s2c_w),
        env=env,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )
    ready_line = p_agent.stdout.readline().strip()
    assert "VICTIM_AGENT_READY" in ready_line

    p_daemon = subprocess.Popen(
        [daemon_bin, "victim_daemon", shm_path, "12", str(s2c_r), str(c2s_w), str(arg_len)],
        pass_fds=(s2c_r, c2s_w),
        env=env,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )
    os.close(c2s_r)
    os.close(c2s_w)
    os.close(s2c_r)
    os.close(s2c_w)

    d_out, d_err = p_daemon.communicate(timeout=10)
    a_out, a_err = p_agent.communicate(timeout=10)
    d_err_line = [l for l in d_err.splitlines() if "Error while vchan" in l]
    a_err_line = [l for l in a_err.splitlines() if "Error while vchan" in l]
    print(f"[{tree}] {label} (victim stock order=12, 4096B ring, arg_len={arg_len}):")
    print(f"    victim_daemon: rc={p_daemon.returncode} stdout={d_out.strip()!r} err={d_err_line}")
    print(f"    victim_agent:  rc={p_agent.returncode} ready={ready_line!r} err={a_err_line}")
    assert p_agent.returncode == 1
    assert any("read exec params" in l for l in a_err_line)
    assert p_daemon.returncode == 1
    assert any("send buf" in l for l in d_err_line)


def run_attacker_daemon(tree: str, label: str, daemon_bin: str, order: int, arg_len: int, tmp_root: str) -> None:
    shm_path = os.path.join(tmp_root, f"atk_{label}.shm")
    init_vchan_shm(shm_path, order)
    r_fd, w_fd = os.pipe()
    os.set_inheritable(r_fd, True)
    os.set_inheritable(w_fd, True)
    env = os.environ.copy()
    env["ASAN_OPTIONS"] = "detect_leaks=0"
    res = subprocess.run(
        [daemon_bin, "attacker_daemon", shm_path, str(order), str(r_fd), str(w_fd), str(arg_len)],
        pass_fds=(r_fd, w_fd),
        env=env,
        capture_output=True,
        text=True,
        timeout=10,
    )
    os.close(r_fd)
    os.close(w_fd)
    err_lines = [l for l in res.stderr.splitlines() if "Error while vchan" in l]
    print(f"[{tree}] {label} (order={order}, ring={1<<order}, arg_len={arg_len}): rc={res.returncode} stdout={' | '.join(res.stdout.splitlines())} err={err_lines}")
    if order == 12:
        assert res.returncode == 1
        assert any("recv params4" in l for l in err_lines)
    else:
        assert res.returncode == 0
        assert "ATTACKER_DAEMON_ALIVE order=16" in res.stdout and "policy_child_spawned=1" in res.stdout


def main() -> None:
    for tree in ("r44", "r43"):
        print("=" * 72)
        print(f"Q43-D-0013-01 HARNESS — TREE={tree}")
        print("=" * 72)
        check_policy_and_systemd(tree)
        daemon_bin, agent_bin = compile_binaries(tree)
        tmp_root = tempfile.mkdtemp(prefix=f"h06_{tree}_", dir="/tmp")
        try:
            run_attacker_daemon(tree, "1_control_stock_caller_4KiB", daemon_bin, 12, 4040, tmp_root)
            run_attacker_daemon(tree, "2_enlarged_caller_64KiB", daemon_bin, 16, 4040, tmp_root)
            run_victim_pair(tree, "3a_victim_hdr4100_in_4097_4108", daemon_bin, agent_bin, 4040, tmp_root)
            run_victim_pair(tree, "3b_victim_hdr4560_over_4108", daemon_bin, agent_bin, 4500, tmp_root)
            print(f"[{tree}] PASS: Q43-D-0013-01 cross-qube termination reproduced with real libxenvchan.a + qrexec-daemon.c + qrexec-agent.c!")
        finally:
            shutil.rmtree(tmp_root, ignore_errors=True)


if __name__ == "__main__":
    main()
