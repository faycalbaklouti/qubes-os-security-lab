import os, struct, subprocess, tempfile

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

def run_gpg_server(gnupg_dir, args, stdin_data=b""):
    env = os.environ.copy()
    env["GNUPGHOME"] = gnupg_dir
    env["ASAN_OPTIONS"] = "detect_leaks=0"
    proc = subprocess.Popen(
        [GPG_SERVER_BIN, "/usr/bin/gpg", "untrusted-client"],
        stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env
    )
    payload = pack_command_hdr(args)
    if stdin_data:
        payload += pack_frame(0, stdin_data)
    payload += pack_frame(0, b"")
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
    return proc.returncode, exit_code, out, err

def main():
    with tempfile.TemporaryDirectory(prefix="harness02_") as tmp:
        gnupg_dir = os.path.join(tmp, "gnupg")
        os.makedirs(gnupg_dir, mode=0o700)
        env = os.environ.copy()
        env["GNUPGHOME"] = gnupg_dir
        key_batch = "\n".join([
            "%no-protection",
            "Key-Type: eddsa",
            "Key-Curve: ed25519",
            "Name-Real: Vault Key",
            "Name-Email: vault@example.invalid",
            "%commit",
            ""
        ])
        subprocess.run(["gpg", "--batch", "--gen-key"], input=key_batch.encode(), env=env, check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        subprocess.run(["gpg", "--batch", "--check-trustdb"], env=env, check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)

        trustdb_path = os.path.join(gnupg_dir, "trustdb.gpg")
        tofu_path = os.path.join(gnupg_dir, "tofu.db")
        b8_initial = open(trustdb_path, "rb").read()[8]
        tofu_before = os.path.exists(tofu_path)
        print(f"Initial state: trustdb.gpg[8]={b8_initial} (1=pgp, 0=classic) tofu.db_exists={tofu_before}")

        prc1, grc1, _, err1 = run_gpg_server(gnupg_dir, ["--trust-model", "classic", "-k"])
        b8_after_classic = open(trustdb_path, "rb").read()[8]
        print(f"After gpg-server --trust-model classic -k: proc_rc={prc1} gpg_rc={grc1} trustdb.gpg[8]={b8_after_classic}")

        prc2, grc2, _, err2 = run_gpg_server(gnupg_dir, ["--trust-model", "pgp", "-k"])
        b8_after_pgp = open(trustdb_path, "rb").read()[8]
        print(f"After gpg-server --trust-model pgp -k: proc_rc={prc2} gpg_rc={grc2} trustdb.gpg[8]={b8_after_pgp}")

        sig_out = subprocess.check_output(["gpg", "--batch", "--clearsign", "-a"], input=b"test msg\n", env=env)
        prc3, grc3, out3, err3 = run_gpg_server(gnupg_dir, ["--trust-model", "tofu", "--verify"], stdin_data=sig_out)
        tofu_after = os.path.exists(tofu_path)
        tofu_size = os.path.getsize(tofu_path) if tofu_after else 0
        print(f"After gpg-server --trust-model tofu --verify: proc_rc={prc3} gpg_rc={grc3} tofu.db_exists={tofu_after} tofu.db_size={tofu_size}")

        assert b8_initial == 1 and b8_after_classic == 0 and b8_after_pgp == 1
        assert (not tofu_before) and tofu_after and tofu_size > 0
        print("VERDICT_0165_02: REPRODUCED (trustdb.gpg[8] persistently flipped 1->0->1 and tofu.db created on disk via unfiltered --trust-model)")

if __name__ == "__main__":
    main()
