import os
import pty
import select
import subprocess
import tempfile
import pathlib
import time

SCRIPTS = {
    "r44": "<lanes>/qubeswave/trees/r44/qubes-core-admin/qubes-rpc/admin.vm.Console",
    "r43": "<lanes>/qubeswave/trees/r43/qubes-core-admin/qubes-rpc/admin.vm.Console",
}

def run_test(tag, script_path):
    print(f"================ TREE: {tag} ({script_path}) ================")
    with tempfile.TemporaryDirectory(prefix=f"h09_{tag}_") as td:
        tdp = pathlib.Path(td)
        bin_dir = tdp / "bin"
        lock_dir = tdp / "locks"
        bin_dir.mkdir()
        lock_dir.mkdir()

        m1, s1 = pty.openpty()
        pty1_path = os.ttyname(s1)
        gate_ready = tdp / "qubesd_returned"
        gate_proceed = tdp / "pty_reused"

        qd = bin_dir / "qubesd-query"
        qd.write_text(
            "#!/usr/bin/env python3\n"
            "import sys, time, pathlib\n"
            f"sys.stdout.buffer.write(b'0\\x00{pty1_path}')\n"
            "sys.stdout.buffer.flush()\n"
            f"pathlib.Path({str(gate_ready)!r}).write_text('1')\n"
            f"while not pathlib.Path({str(gate_proceed)!r}).exists():\n"
            "    time.sleep(0.005)\n"
        )
        qd.chmod(0o755)

        sudo_shim = bin_dir / "sudo"
        sudo_shim.write_text("#!/bin/sh\nexec \"$@\"\n")
        sudo_shim.chmod(0o755)

        flock_shim = bin_dir / "flock"
        flock_shim.write_text(
            "#!/bin/sh\n"
            "orig_lock=\"$5\"\n"
            f"new_lock=\"{lock_dir}/$(basename \"$orig_lock\")\"\n"
            "shift 5\n"
            "exec /usr/bin/flock -n -E 200 -x \"$new_lock\" \"$@\"\n"
        )
        flock_shim.chmod(0o755)

        env = os.environ.copy()
        env["PATH"] = f"{bin_dir}:/usr/bin:/bin"
        env["QREXEC_REMOTE_DOMAIN"] = "sys-gui-limited"
        env["QREXEC_REQUESTED_TARGET"] = "untrusted"

        proc = subprocess.Popen(
            ["/bin/bash", script_path],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            env=env,
            start_new_session=True,
        )

        deadline = time.monotonic() + 3.0
        while not gate_ready.exists() and time.monotonic() < deadline:
            time.sleep(0.005)

        os.close(s1)
        os.close(m1)

        m2, s2 = pty.openpty()
        pty2_path = os.ttyname(s2)
        same_path = (pty1_path == pty2_path)
        print(f"PTY_ALLOC untrusted={pty1_path!r} -> closed -> vault={pty2_path!r} | reused_same_path={same_path}")

        gate_proceed.write_text("1")

        os.write(m2, b"VAULT_ROOT_CONSOLE_BANNER\n")
        proc.stdin.write(b"WHOAMI_FROM_ATTACKER\n")
        proc.stdin.flush()

        got_from_vault = b""
        got_at_vault = b""
        t_end = time.monotonic() + 2.0
        while time.monotonic() < t_end and (b"VAULT_ROOT_CONSOLE_BANNER" not in got_from_vault or b"WHOAMI_FROM_ATTACKER" not in got_at_vault):
            rlist, _, _ = select.select([proc.stdout.fileno(), m2], [], [], 0.1)
            if proc.stdout.fileno() in rlist:
                chunk = os.read(proc.stdout.fileno(), 4096)
                if chunk:
                    got_from_vault += chunk
            if m2 in rlist:
                chunk = os.read(m2, 4096)
                if chunk:
                    got_at_vault += chunk

        lock_files = sorted(p.name for p in lock_dir.iterdir())
        import signal
        os.killpg(proc.pid, signal.SIGKILL)
        proc.wait()
        os.close(s2)
        os.close(m2)
        time.sleep(0.05)

        print(f"LOCK_FILES_HELD={lock_files}")
        print(f"ATTACKER_READ_FROM_VAULT_PTY={got_from_vault!r}")
        print(f"VAULT_PTY_RECEIVED_FROM_ATTACKER={got_at_vault!r}")

if __name__ == "__main__":
    for tag, sp in SCRIPTS.items():
        run_test(tag, sp)
