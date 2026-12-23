import asyncio
import json
import os
import pathlib
import shutil
import socket
import stat
import subprocess
import sys
import tempfile
import threading
import time

SPLITGPG2_TREE = "<lanes>/qubeswave/trees/r44/qubes-app-linux-split-gpg2"
PLAINTEXT = b"VAR03_SECRET_PLAINTEXT_2026\n"


def make_shim(path: pathlib.Path, body: str) -> None:
    path.write_text(body, encoding="utf-8")
    path.chmod(0o755)


def write_conf(xdg_home: pathlib.Path, gnupghome: pathlib.Path, pkdecrypt_val: str) -> None:
    conf_dir = xdg_home / "qubes-split-gpg2"
    conf_dir.mkdir(parents=True, exist_ok=True)
    (conf_dir / "qubes-split-gpg2.conf").write_text(
        "[DEFAULT]\n"
        f"gnupghome = {gnupghome}\n"
        "source_keyring_dir = no\n"
        f"pkdecrypt_autoaccept = {pkdecrypt_val}\n"
        "pksign_autoaccept = no\n",
        encoding="utf-8",
    )


def read_zenity_calls(log_path: pathlib.Path):
    if not log_path.exists():
        return []
    lines = [l for l in log_path.read_text(encoding="utf-8").splitlines() if l.strip()]
    return [json.loads(l) for l in lines]


def setup_gpg_env(base: pathlib.Path):
    gnupghome = base / "vault-gnupg"
    client_gnupghome = base / "client-gnupg"
    gnupghome.mkdir(mode=0o700)
    client_gnupghome.mkdir(mode=0o700)

    gen_batch = (
        "%echo Generating test key\n"
        "Key-Type: RSA\n"
        "Key-Length: 2048\n"
        "Subkey-Type: RSA\n"
        "Subkey-Length: 2048\n"
        "Name-Real: VAR03 Test\n"
        "Name-Email: <redacted-email>\n"
        "Expire-Date: 0\n"
        "%no-protection\n"
        "%commit\n"
    )
    subprocess.run(
        ["gpg2", "--homedir", str(gnupghome), "--batch", "--gen-key"],
        input=gen_batch.encode("utf-8"),
        check=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )

    pub = subprocess.check_output(
        ["gpg2", "--homedir", str(gnupghome), "--export", "<redacted-email>"]
    )
    subprocess.run(
        ["gpg2", "--homedir", str(client_gnupghome), "--batch", "--import"],
        input=pub,
        check=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )

    cipher_path = base / "cipher.gpg"
    subprocess.run(
        [
            "gpg2",
            "--homedir",
            str(client_gnupghome),
            "--batch",
            "--yes",
            "--trust-model",
            "always",
            "--encrypt",
            "-r",
            "<redacted-email>",
            "-o",
            str(cipher_path),
        ],
        input=PLAINTEXT,
        check=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )

    subprocess.check_call(["gpgconf", "--homedir", str(gnupghome), "--launch", "gpg-agent"])
    dirs_out = subprocess.check_output(
        ["gpgconf", "--homedir", str(gnupghome), "--list-dirs"], text=True
    )
    dirs = dict(line.split(":", 1) for line in dirs_out.splitlines() if ":" in line)
    agent_extra = dirs["agent-extra-socket"]
    agent_sock = dirs["agent-socket"]

    client_dirs_out = subprocess.check_output(
        ["gpgconf", "--homedir", str(client_gnupghome), "--list-dirs"], text=True
    )
    client_dirs = dict(line.split(":", 1) for line in client_dirs_out.splitlines() if ":" in line)
    client_agent_sock = client_dirs["agent-socket"]

    return gnupghome, client_gnupghome, cipher_path, agent_extra, agent_sock, client_agent_sock


def capture_real_pkdecrypt_frames(
    client_gnupghome: pathlib.Path,
    client_agent_sock: str,
    vault_agent_extra: str,
    cipher_path: pathlib.Path,
):
    captured = {"setkey": None, "ciphertext_d": None, "decrypted_d": None}
    sock_path = pathlib.Path(client_agent_sock)
    sock_path.parent.mkdir(parents=True, exist_ok=True)
    if sock_path.exists():
        sock_path.unlink()

    srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    srv.bind(str(sock_path))
    srv.listen(4)
    stop_ev = threading.Event()

    def relay(c_sock: socket.socket):
        a_sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        a_sock.connect(vault_agent_extra)
        in_pkdecrypt = False

        def c_to_a():
            nonlocal in_pkdecrypt
            buf = b""
            while True:
                chunk = c_sock.recv(4096)
                if not chunk:
                    break
                buf += chunk
                while b"\n" in buf:
                    line, buf = buf.split(b"\n", 1)
                    if line.startswith(b"SETKEY "):
                        captured["setkey"] = line
                    elif line == b"PKDECRYPT":
                        in_pkdecrypt = True
                    elif in_pkdecrypt and line.startswith(b"D "):
                        captured["ciphertext_d"] = line
                    a_sock.sendall(line + b"\n")
            try:
                a_sock.shutdown(socket.SHUT_WR)
            except OSError:
                pass

        def a_to_c():
            buf = b""
            while True:
                chunk = a_sock.recv(4096)
                if not chunk:
                    break
                buf += chunk
                while b"\n" in buf:
                    line, buf = buf.split(b"\n", 1)
                    if in_pkdecrypt and line.startswith(b"D "):
                        captured["decrypted_d"] = line
                    c_sock.sendall(line + b"\n")
            try:
                c_sock.shutdown(socket.SHUT_WR)
            except OSError:
                pass

        t1 = threading.Thread(target=c_to_a)
        t2 = threading.Thread(target=a_to_c)
        t1.start()
        t2.start()
        t1.join()
        t2.join()
        c_sock.close()
        a_sock.close()

    def accept_loop():
        srv.settimeout(0.1)
        while not stop_ev.is_set():
            try:
                c_sock, _ = srv.accept()
            except socket.timeout:
                continue
            threading.Thread(target=relay, args=(c_sock,), daemon=True).start()

    acc = threading.Thread(target=accept_loop, daemon=True)
    acc.start()
    try:
        dec = subprocess.check_output(
            [
                "gpg2",
                "--homedir",
                str(client_gnupghome),
                "--no-autostart",
                "--batch",
                "--decrypt",
                str(cipher_path),
            ],
            stderr=subprocess.PIPE,
        )
        assert dec == PLAINTEXT, f"baseline decrypt mismatch: {dec!r}"
    finally:
        stop_ev.set()
        acc.join(timeout=2)
        srv.close()
        if sock_path.exists():
            sock_path.unlink()

    return captured


def spawn_splitgpg2(env):
    return subprocess.Popen(
        [sys.executable, "-m", "splitgpg2"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        env=env,
    )


def readline_timeout(stream, timeout: float = 5.0) -> bytes:
    res = []

    def reader():
        res.append(stream.readline())

    t = threading.Thread(target=reader, daemon=True)
    t.start()
    t.join(timeout)
    if t.is_alive():
        raise TimeoutError("timed out reading line from splitgpg2")
    return res[0]


def read_until_inquire(stream, timeout: float = 5.0):
    lines = []
    while True:
        line = readline_timeout(stream, timeout).strip()
        lines.append(line)
        if line.startswith(b"INQUIRE ") or line.startswith(b"OK") or line.startswith(b"ERR"):
            return lines


def read_until_done(stream, timeout: float = 5.0):
    lines = []
    while True:
        line = readline_timeout(stream, timeout).strip()
        lines.append(line)
        if line == b"OK" or line.startswith(b"OK ") or line.startswith(b"ERR"):
            return lines


def run_gpg2_via_splitgpg2_socket(
    client_gnupghome: pathlib.Path,
    client_agent_sock: str,
    cipher_path: pathlib.Path,
    split_env,
):
    sock_path = pathlib.Path(client_agent_sock)
    sock_path.parent.mkdir(parents=True, exist_ok=True)
    if sock_path.exists():
        sock_path.unlink()

    srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    srv.bind(str(sock_path))
    srv.listen(4)
    stop_ev = threading.Event()
    procs = []

    def handle_conn(c_sock: socket.socket):
        p = spawn_splitgpg2(split_env)
        procs.append(p)

        def s2p():
            try:
                while True:
                    d = c_sock.recv(4096)
                    if not d:
                        break
                    p.stdin.write(d)
                    p.stdin.flush()
            except OSError:
                pass
            finally:
                try:
                    p.stdin.close()
                except OSError:
                    pass

        def p2s():
            try:
                while True:
                    d = p.stdout.read1(4096)
                    if not d:
                        break
                    c_sock.sendall(d)
            except OSError:
                pass
            finally:
                try:
                    c_sock.shutdown(socket.SHUT_WR)
                except OSError:
                    pass

        t1 = threading.Thread(target=s2p)
        t2 = threading.Thread(target=p2s)
        t1.start()
        t2.start()
        t1.join()
        t2.join()
        c_sock.close()
        p.wait(timeout=5)

    def accept_loop():
        srv.settimeout(0.1)
        while not stop_ev.is_set():
            try:
                c_sock, _ = srv.accept()
            except socket.timeout:
                continue
            threading.Thread(target=handle_conn, args=(c_sock,), daemon=True).start()

    acc = threading.Thread(target=accept_loop, daemon=True)
    acc.start()
    try:
        r = subprocess.run(
            [
                "gpg2",
                "--homedir",
                str(client_gnupghome),
                "--no-autostart",
                "--batch",
                "--decrypt",
                str(cipher_path),
            ],
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            timeout=15,
        )
        return r.returncode, r.stdout, r.stderr
    finally:
        stop_ev.set()
        acc.join(timeout=2)
        srv.close()
        if sock_path.exists():
            sock_path.unlink()
        for p in procs:
            if p.poll() is None:
                p.terminate()
                p.wait(timeout=3)


def main():
    sha = subprocess.check_output(
        ["git", "-C", SPLITGPG2_TREE, "rev-parse", "--short", "HEAD"], text=True
    ).strip()
    gpg_ver = subprocess.check_output(["gpg2", "--version"], text=True).splitlines()[0]
    print(f"================ VAR-03 (r44 split-gpg2 git {sha}, {gpg_ver}) ================")
    print("LABELED BOUNDARIES:")
    print("  1. Test GPG keypair generated with %no-protection (headless test; pinentry passphrase dialog not invoked).")
    print("  2. zenity and notify-send are PATH-prepended non-interactive logging shims (recording exact argv + returning configured 0/1).")
    print("  3. Test (a1) uses real time.time() and real filesystem st_mtime = now + 3600 (simulating a 1h backward wall-clock jump; NO mocked time.time()).")
    print("  4. Test (b1) uses real pkdecrypt_autoaccept = 2 and real wall-clock sleep(3.2) (NO mocked clock).")
    print("  5. Test (b2) uses real pkdecrypt_autoaccept = 300 and backdates timestamp st_mtime by -305s via os.utime (labeled clock-advance stand-in so the 300s test runs deterministically without a 5-minute sleep).")

    base = pathlib.Path(tempfile.mkdtemp(prefix="var03-"))
    try:
        gnupghome, client_gnupghome, cipher_path, agent_extra, agent_sock, client_agent_sock = setup_gpg_env(base)
        captured = capture_real_pkdecrypt_frames(
            client_gnupghome, client_agent_sock, agent_extra, cipher_path
        )
        print(f"\n[Setup] real gpg-agent extra socket: {agent_extra}")
        print(f"[Setup] captured real SETKEY: {captured['setkey'].decode()}")
        print(f"[Setup] captured real CIPHERTEXT D-frame len={len(captured['ciphertext_d'])} prefix={captured['ciphertext_d'][:40]!r}")
        print(f"[Setup] baseline real gpg-agent decrypted D-frame len={len(captured['decrypted_d'])}")

        shim_dir = base / "shim-bin"
        shim_dir.mkdir()
        zenity_log = base / "zenity.log"
        zenity_rc_file = base / "zenity.rc"
        notify_log = base / "notify.log"

        make_shim(
            shim_dir / "zenity",
            "\n".join([
                "#!/usr/bin/env python3",
                "import json, pathlib, sys, time",
                f"rc = int(pathlib.Path({str(zenity_rc_file)!r}).read_text().strip())",
                f"with open({str(zenity_log)!r}, 'a', encoding='utf-8') as f:",
                "    f.write(json.dumps({'ts': time.time(), 'argv': sys.argv, 'rc': rc}) + '\\n')",
                "sys.exit(rc)",
                "",
            ]),
        )
        make_shim(
            shim_dir / "notify-send",
            "\n".join([
                "#!/usr/bin/env python3",
                "import json, sys, time",
                f"with open({str(notify_log)!r}, 'a', encoding='utf-8') as f:",
                "    f.write(json.dumps({'ts': time.time(), 'argv': sys.argv}) + '\\n')",
                "sys.exit(0)",
                "",
            ]),
        )

        xdg_home = base / "xdg"
        ts_path = pathlib.Path(f"{agent_extra}_split-gpg2-timestamp_PKDECRYPT_work")

        split_env = os.environ.copy()
        split_env["PYTHONPATH"] = SPLITGPG2_TREE
        split_env["QREXEC_REMOTE_DOMAIN"] = "work"
        split_env["XDG_CONFIG_HOME"] = str(xdg_home)
        split_env["PATH"] = f"{shim_dir}:{split_env['PATH']}"

        print("\n=== TEST (a0) CONTROL: expired st_mtime (now - 301), pkdecrypt_autoaccept=300, zenity=DENY ===")
        write_conf(xdg_home, gnupghome, "300")
        zenity_log.write_text("", encoding="utf-8")
        zenity_rc_file.write_text("1", encoding="utf-8")
        ts_path.touch()
        now = time.time()
        os.utime(ts_path, (now - 301, now - 301))
        p = spawn_splitgpg2(split_env)
        hello = readline_timeout(p.stdout)
        p.stdin.write(captured["setkey"] + b"\n")
        p.stdin.flush()
        r_setkey = readline_timeout(p.stdout)
        p.stdin.write(b"PKDECRYPT\n")
        p.stdin.flush()
        r_pk = readline_timeout(p.stdout)
        p.stdin.close()
        p.wait(timeout=5)
        z_calls = read_zenity_calls(zenity_log)
        print(f"  now={now:.2f}, st_mtime={ts_path.stat().st_mtime:.2f}, delta(now-mtime)={now - ts_path.stat().st_mtime:+.2f}s")
        print(f"  hello={hello.strip()!r} setkey={r_setkey.strip()!r} pkdecrypt={r_pk.strip()!r}")
        print(f"  zenity_calls={len(z_calls)} (expected 1, rc=1 -> Filtered)")

        print("\n=== TEST (a1) BACKWARD CLOCK STEP: time.time() < st_mtime (st_mtime = now + 3600), pkdecrypt_autoaccept=300, zenity=DENY ===")
        zenity_log.write_text("", encoding="utf-8")
        zenity_rc_file.write_text("1", encoding="utf-8")
        now = time.time()
        os.utime(ts_path, (now + 3600, now + 3600))
        rc_gpg, out_gpg, err_gpg = run_gpg2_via_splitgpg2_socket(
            client_gnupghome, client_agent_sock, cipher_path, split_env
        )
        z_calls_a1 = read_zenity_calls(zenity_log)
        print(f"  now={now:.2f}, st_mtime={ts_path.stat().st_mtime:.2f}, delta(now-mtime)={now - ts_path.stat().st_mtime:+.2f}s")
        print(f"  real gpg2 --decrypt rc={rc_gpg}, plaintext_match={out_gpg == PLAINTEXT}, plaintext={out_gpg!r}")
        print(f"  zenity_calls={len(z_calls_a1)} (0 = accepted without prompting despite time.time() < st_mtime!)")

        print("\n=== TEST (b1) PAUSED BEFORE INQUIRE CIPHERTEXT (REAL WALL CLOCK: pkdecrypt_autoaccept=2, real sleep=3.2s, ZERO mocked clock) ===")
        write_conf(xdg_home, gnupghome, "2")
        if ts_path.exists():
            ts_path.unlink()
        zenity_log.write_text("", encoding="utf-8")
        zenity_rc_file.write_text("0", encoding="utf-8")

        p1 = spawn_splitgpg2(split_env)
        h1 = readline_timeout(p1.stdout)
        p1.stdin.write(captured["setkey"] + b"\n")
        p1.stdin.flush()
        sk1 = readline_timeout(p1.stdout)
        t_req1 = time.time()
        p1.stdin.write(b"PKDECRYPT\n")
        p1.stdin.flush()
        inq_lines1 = read_until_inquire(p1.stdout)
        z_after_req1 = len(read_zenity_calls(zenity_log))
        print(f"  [Conn 1 @ t=0.0s] setkey={sk1.strip()!r}, after PKDECRYPT -> {inq_lines1!r}, zenity_calls={z_after_req1}")

        zenity_rc_file.write_text("1", encoding="utf-8")
        time.sleep(3.2)
        elapsed_b1 = time.time() - t_req1
        print(f"  [Wait] slept real wall-clock {elapsed_b1:.2f}s (> 2.0s configured pkdecrypt_autoaccept)")

        p2 = spawn_splitgpg2(split_env)
        _ = readline_timeout(p2.stdout)
        p2.stdin.write(captured["setkey"] + b"\n")
        p2.stdin.flush()
        _ = readline_timeout(p2.stdout)
        p2.stdin.write(b"PKDECRYPT\n")
        p2.stdin.flush()
        r2 = readline_timeout(p2.stdout)
        p2.stdin.close()
        p2.wait(timeout=5)
        z_after_conn2 = len(read_zenity_calls(zenity_log))
        print(f"  [Conn 2 fresh @ t={elapsed_b1:.2f}s] PKDECRYPT -> {r2.strip()!r}, zenity_calls={z_after_conn2} (proves 2s timer expired)")

        p1.stdin.write(captured["ciphertext_d"] + b"\nEND\n")
        p1.stdin.flush()
        done_lines1 = read_until_done(p1.stdout)
        p1.stdin.write(b"BYE\n")
        p1.stdin.flush()
        p1.stdin.close()
        p1.wait(timeout=5)
        z_after_resume1 = len(read_zenity_calls(zenity_log))
        d_lines1 = [l for l in done_lines1 if l.startswith(b"D ")]
        print(f"  [Conn 1 resumed @ t={time.time()-t_req1:.2f}s] D_len={len(d_lines1[0]) if d_lines1 else 0}, D_matches_baseline={bool(d_lines1) and d_lines1[0] == captured['decrypted_d']}, final={done_lines1[-1]!r}")
        print(f"  [Conn 1 resumed] zenity_calls before={z_after_conn2}, after={z_after_resume1} (delta=0 -> decrypted after real expiry without re-prompt!)")

        print("\n=== TEST (b2) PAUSED BEFORE INQUIRE CIPHERTEXT (EXACT pkdecrypt_autoaccept=300, LABELED st_mtime backdate -305s) ===")
        write_conf(xdg_home, gnupghome, "300")
        if ts_path.exists():
            ts_path.unlink()
        zenity_log.write_text("", encoding="utf-8")
        zenity_rc_file.write_text("0", encoding="utf-8")

        p3 = spawn_splitgpg2(split_env)
        _ = readline_timeout(p3.stdout)
        p3.stdin.write(captured["setkey"] + b"\n")
        p3.stdin.flush()
        sk3 = readline_timeout(p3.stdout)
        p3.stdin.write(b"PKDECRYPT\n")
        p3.stdin.flush()
        inq_lines3 = read_until_inquire(p3.stdout)
        t0 = ts_path.stat().st_mtime
        z_b2_1 = len(read_zenity_calls(zenity_log))
        print(f"  [Conn 1 @ t0] setkey={sk3.strip()!r}, after PKDECRYPT -> {inq_lines3!r}, zenity_calls={z_b2_1}")

        zenity_rc_file.write_text("1", encoding="utf-8")
        os.utime(ts_path, (t0 - 305, t0 - 305))
        print(f"  [LABELED clock boundary] backdated timestamp st_mtime by -305s (simulating 305s > 300s elapsed)")

        p4 = spawn_splitgpg2(split_env)
        _ = readline_timeout(p4.stdout)
        p4.stdin.write(captured["setkey"] + b"\n")
        p4.stdin.flush()
        _ = readline_timeout(p4.stdout)
        p4.stdin.write(b"PKDECRYPT\n")
        p4.stdin.flush()
        r4 = readline_timeout(p4.stdout)
        p4.stdin.close()
        p4.wait(timeout=5)
        z_b2_2 = len(read_zenity_calls(zenity_log))
        print(f"  [Conn 2 fresh after +305s] PKDECRYPT -> {r4.strip()!r}, zenity_calls={z_b2_2} (proves 300s window expired)")

        p3.stdin.write(captured["ciphertext_d"] + b"\nEND\n")
        p3.stdin.flush()
        done_lines3 = read_until_done(p3.stdout)
        p3.stdin.write(b"BYE\n")
        p3.stdin.flush()
        p3.stdin.close()
        p3.wait(timeout=5)
        z_b2_3 = len(read_zenity_calls(zenity_log))
        d_lines3 = [l for l in done_lines3 if l.startswith(b"D ")]
        print(f"  [Conn 1 resumed after +305s] D_len={len(d_lines3[0]) if d_lines3 else 0}, D_matches_baseline={bool(d_lines3) and d_lines3[0] == captured['decrypted_d']}, final={done_lines3[-1]!r}")
        print(f"  [Conn 1 resumed after +305s] zenity_calls before={z_b2_2}, after={z_b2_3} (delta=0 -> decrypted after 300s window without re-prompt!)")

        subprocess.run(
            ["gpgconf", "--homedir", str(gnupghome), "--kill", "gpg-agent"],
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        )
    finally:
        shutil.rmtree(base, ignore_errors=True)


if __name__ == "__main__":
    main()
