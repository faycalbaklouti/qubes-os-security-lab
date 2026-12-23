#!/usr/bin/env python3
import os, struct, subprocess, tempfile, time

R44_SERVICE = "<lanes>/qubeswave/trees/r44/qubes-app-linux-split-gpg/qubes.Gpg.service"
GPG_SERVER_BIN = "<lanes>/QUBES-HARNESS-BATCH3/work/gpg-server-asan"

def pack_command_hdr(args):
    body = b"\x00" + b"\x00".join(a.encode() for a in args)
    assert len(body) < 1024
    return struct.pack("<I1024s", len(body), body)

def pack_frame(fd_num, data=b""):
    return struct.pack("<iI", fd_num, len(data)) + data

def read_exact(stream, n):
    buf = bytearray()
    while len(buf) < n:
        chunk = stream.read(n - len(buf))
        if not chunk:
            break
        buf.extend(chunk)
    return bytes(buf)

def exchange_frames(proc, payload):
    proc.stdin.write(payload)
    proc.stdin.flush()
    out = {0: bytearray(), 1: bytearray()}
    exit_code = None
    while True:
        hdr_bytes = read_exact(proc.stdout, 8)
        if len(hdr_bytes) < 8:
            break
        fd_num, length = struct.unpack("<iI", hdr_bytes)
        if fd_num < 0:
            exit_code = -(fd_num + 1)
            break
        data = read_exact(proc.stdout, length) if length else b""
        out.setdefault(fd_num, bytearray()).extend(data)
    proc.stdin.close()
    err = proc.stderr.read().decode(errors="replace")
    proc.wait(timeout=10)
    return out, exit_code, err

def setup_sandbox(tmp):
    run_dir = os.path.join(tmp, "run")
    bin_dir = os.path.join(tmp, "bin")
    gnupg_dir = os.path.join(tmp, "gnupg")
    os.makedirs(run_dir)
    os.makedirs(bin_dir)
    os.makedirs(gnupg_dir, mode=0o700)
    log_file = os.path.join(tmp, "events.log")

    key_batch = """%no-protection
Key-Type: eddsa
Key-Curve: ed25519
Name-Real: Audit Test Key
Name-Email: test@example.invalid
%commit
"""
    env_gpg = os.environ.copy()
    env_gpg["GNUPGHOME"] = gnupg_dir
    subprocess.run(["gpg", "--batch", "--gen-key"], input=key_batch.encode(), env=env_gpg, check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)

    for tool in ["zenity", "notify-send", "wait-session"]:
        p = os.path.join(bin_dir, tool)
        with open(p, "w") as f:
            f.write(f"""#!/bin/sh
printf '%s %s %s\\n' "$(date +%s.%N)" "{tool}" "$*" >> "{log_file}"
exit 0
""")
        os.chmod(p, 0o755)

    orig = open(R44_SERVICE).read()
    lines = orig.splitlines()
    assert lines[31].strip() == 'if [ $(($stat_time + $QUBES_GPG_AUTOACCEPT)) -lt "$now" ]; then', f"Unexpected L32: {lines[31]}"
    patched = orig.replace("/var/run/qubes-gpg-split", run_dir)
    patched = patched.replace("/etc/qubes-rpc/qubes.WaitForSession", os.path.join(bin_dir, "wait-session"))
    patched = patched.replace("/usr/lib/qubes-gpg-split/gpg-server /usr/bin/gpg2", f"{GPG_SERVER_BIN} /usr/bin/gpg")
    svc = os.path.join(tmp, "qubes.Gpg.service")
    with open(svc, "w") as f:
        f.write(patched)
    os.chmod(svc, 0o755)
    return svc, run_dir, bin_dir, gnupg_dir, log_file

def read_events(log_file):
    if not os.path.exists(log_file):
        return []
    return [l.strip() for l in open(log_file) if l.strip()]

def main():
    with tempfile.TemporaryDirectory(prefix="harness01_") as tmp:
        svc, run_dir, bin_dir, gnupg_dir, log_file = setup_sandbox(tmp)
        base_env = os.environ.copy()
        base_env["PATH"] = f"{bin_dir}:{base_env['PATH']}"
        base_env["GNUPGHOME"] = gnupg_dir
        base_env["QREXEC_REMOTE_DOMAIN"] = "untrusted-client"
        base_env["ASAN_OPTIONS"] = "detect_leaks=0"

        print("=== PART A: Q44-G-0164-01 (Parked pre-authorized connection bypasses QUBES_GPG_AUTOACCEPT) ===")
        envA = base_env.copy()
        envA["QUBES_GPG_AUTOACCEPT"] = "2"

        p1 = subprocess.Popen(["/bin/sh", svc], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=envA)
        frames1, rc1, err1 = exchange_frames(p1, pack_command_hdr(["--list-keys"]) + pack_frame(0, b""))
        time.sleep(0.1)
        ev1 = read_events(log_file)
        z1 = sum(1 for e in ev1 if " zenity " in e)
        n1 = sum(1 for e in ev1 if " notify-send " in e)
        print(f"Req1 (legitimate): proc_rc={p1.returncode} gpg_rc={rc1} zenity_total={z1} notify_total={n1}")

        p2 = subprocess.Popen(["/bin/sh", svc], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=envA)
        time.sleep(0.3)
        ev_park = read_events(log_file)
        z_park = sum(1 for e in ev_park if " zenity " in e)
        n_park = sum(1 for e in ev_park if " notify-send " in e)
        print(f"Conn2 parked (inside 2s window): alive={p2.poll() is None} zenity_total={z_park} (delta={z_park-z1}) notify_total={n_park} (delta={n_park-n1})")

        time.sleep(3.1)
        p3 = subprocess.Popen(["/bin/sh", svc], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=envA)
        frames3, rc3, err3 = exchange_frames(p3, pack_command_hdr(["--list-keys"]) + pack_frame(0, b""))
        time.sleep(0.1)
        ev3 = read_events(log_file)
        z3 = sum(1 for e in ev3 if " zenity " in e)
        n3 = sum(1 for e in ev3 if " notify-send " in e)
        print(f"Req3 (fresh AFTER expiry): proc_rc={p3.returncode} gpg_rc={rc3} zenity_delta={z3-z_park} (CONFIRMS WINDOW EXPIRED) notify_delta={n3-n_park}")

        time.sleep(3.1)
        stat_path = os.path.join(run_dir, "stat.untrusted-client")
        age = int(time.time()) - int(os.stat(stat_path).st_mtime)
        ev_pre = read_events(log_file)
        z_pre = sum(1 for e in ev_pre if " zenity " in e)
        n_pre = sum(1 for e in ev_pre if " notify-send " in e)

        payload = pack_command_hdr(["--clearsign", "-a"]) + pack_frame(0, b"deferred secret message\n") + pack_frame(0, b"")
        frames2, rc2, err2 = exchange_frames(p2, payload)
        time.sleep(0.1)
        ev_post = read_events(log_file)
        z_post = sum(1 for e in ev_post if " zenity " in e)
        n_post = sum(1 for e in ev_post if " notify-send " in e)
        signed_txt = frames2[0].decode(errors="replace")
        has_sig = "BEGIN PGP SIGNED MESSAGE" in signed_txt and "BEGIN PGP SIGNATURE" in signed_txt
        print(f"Conn2 fired AFTER expiry (stat_age={age}s > 2s): proc_rc={p2.returncode} gpg_rc={rc2} has_pgp_sig={has_sig} zenity_delta={z_post-z_pre} notify_delta={n_post-n_pre}")
        assert has_sig and rc2 == 0 and (z_post - z_pre) == 0 and (n_post - n_pre) == 0
        print("VERDICT_0164_01: REPRODUCED")

        print("\n=== PART B: Q44-G-0164-02 (Off-by-one -lt bypasses QUBES_GPG_AUTOACCEPT=0 & backward clock step) ===")
        os.remove(stat_path)
        open(log_file, "w").close()
        envB = base_env.copy()
        envB["QUBES_GPG_AUTOACCEPT"] = "0"

        while (time.time() % 1.0) > 0.15:
            time.sleep(0.01)
        t_start = int(time.time())
        pb1 = subprocess.Popen(["/bin/sh", svc], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=envB)
        _, rcb1, _ = exchange_frames(pb1, pack_command_hdr(["--list-keys"]) + pack_frame(0, b""))
        pb2 = subprocess.Popen(["/bin/sh", svc], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=envB)
        framesb2, rcb2, _ = exchange_frames(pb2, pack_command_hdr(["--clearsign", "-a"]) + pack_frame(0, b"same-second bypass\n") + pack_frame(0, b""))
        t_end = int(time.time())
        time.sleep(0.1)
        evB = read_events(log_file)
        zB = sum(1 for e in evB if " zenity " in e)
        nB = sum(1 for e in evB if " notify-send " in e)
        has_sig_b2 = "BEGIN PGP SIGNATURE" in framesb2[0].decode(errors="replace")
        stat_mtime = int(os.stat(stat_path).st_mtime)
        print(f"QUBES_GPG_AUTOACCEPT=0 same-second test: t_start={t_start} stat_mtime={stat_mtime} t_end={t_end} req1_gpg_rc={rcb1} req2_gpg_rc={rcb2} req2_signed={has_sig_b2} total_zenity_for_2_reqs={zB} total_notify={nB}")
        assert t_start == t_end and zB == 1 and has_sig_b2 and rcb2 == 0

        future_t = int(time.time()) + 60
        os.utime(stat_path, (future_t, future_t))
        z_before_bw = sum(1 for e in read_events(log_file) if " zenity " in e)
        pb3 = subprocess.Popen(["/bin/sh", svc], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=envB)
        framesb3, rcb3, _ = exchange_frames(pb3, pack_command_hdr(["--clearsign", "-a"]) + pack_frame(0, b"clock-step bypass\n") + pack_frame(0, b""))
        time.sleep(0.1)
        z_after_bw = sum(1 for e in read_events(log_file) if " zenity " in e)
        has_sig_b3 = "BEGIN PGP SIGNATURE" in framesb3[0].decode(errors="replace")
        print(f"Backward clock step (+60s stat_mtime, AUTOACCEPT=0): req3_gpg_rc={rcb3} req3_signed={has_sig_b3} zenity_delta={z_after_bw - z_before_bw}")
        assert has_sig_b3 and rcb3 == 0 and (z_after_bw - z_before_bw) == 0
        print("VERDICT_0164_02: REPRODUCED")

if __name__ == "__main__":
    main()
