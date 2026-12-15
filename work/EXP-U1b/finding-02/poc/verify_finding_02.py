#!/usr/bin/env python3
"""
Defensive regression check for EXP-U1b-02 (qubes-core-dom0-linux 4.3.26 vmupdate):
Verifies:
  1) transfer_agent() cleans up its temporary archive directory in /tmp
  2) read_logs() bounds the guest log read command and sanitize_output() caps oversized buffers
  3) _collect_stdout() bounds line length and total forwarded stream bytes
  4) guest init_logs(qname=None) sets mode 0600 instead of group-writable 0664
"""
import glob
import io
import os
import queue
import stat
import sys
import tempfile
from unittest import mock

from vmupdate.agent.source.common.process_result import ProcessResult
from vmupdate.agent.source.log_config import init_logs
from vmupdate.qube_connection import QubeConnection


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "check"
    print(f"=== EXP-U1b-02 defensive regression check ({mode}) ===")

    with tempfile.TemporaryDirectory() as tmp:
        # 1. Check temp archive cleanup in transfer_agent()
        src_agent = os.path.join(tmp, "agent")
        os.makedirs(src_agent)
        with open(os.path.join(src_agent, "entrypoint.py"), "w", encoding="utf-8") as fp:
            fp.write("print('ok')\n")

        created_mkdtemp = []
        orig_mkdtemp = tempfile.mkdtemp
        orig_tmpdir = tempfile.TemporaryDirectory

        def tracked_mkdtemp(*a, **kw):
            d = orig_mkdtemp(*a, **kw)
            created_mkdtemp.append(d)
            return d

        vm = mock.MagicMock()
        vm.name = "test-appvm"
        vm.is_running.return_value = True
        vm.run_with_args.return_value = (b"", b"")
        vm.run.return_value = (b"", b"")

        q = queue.Queue()
        logger = mock.MagicMock()
        with mock.patch("tempfile.mkdtemp", side_effect=tracked_mkdtemp):
            with QubeConnection(
                vm, "/run/qubes-update", cleanup=False, logger=logger, show_progress=False, status_notifier=q
            ) as conn:
                conn.transfer_agent(src_agent)
                conn.read_logs()

        leaked_dirs = [d for d in created_mkdtemp if os.path.exists(d)]
        for d in leaked_dirs:
            # Clean up after test measurement
            for root, dirs, files in os.walk(d, topdown=False):
                for f in files:
                    os.unlink(os.path.join(root, f))
                for dr in dirs:
                    os.rmdir(os.path.join(root, dr))
            os.rmdir(d)
        print(f"[check 1] transfer_agent() leaked temp dirs={len(leaked_dirs)}")

        # 2. Check read_logs() command & sanitize_output() cap on 4 MiB buffer
        last_cmd = vm.run_with_args.call_args[0]
        bounded_read_cmd = last_cmd[0] == "head" and "-c" in last_cmd
        print(f"[check 2] read_logs() command={last_cmd}, bounded_cmd={bounded_read_cmd}")

        big_buf = b"X" * (4 * 1024 * 1024)
        sanitized = ProcessResult.sanitize_output(big_buf)
        sanitized_bounded = len(sanitized) <= 1024 * 1024
        print(f"[check 3] sanitize_output(4 MiB) output_len={len(sanitized)}, bounded={sanitized_bounded}")

        # 3. Check _collect_stdout() cap on 3 MiB stream
        q2 = queue.Queue()
        conn2 = QubeConnection(
            vm, "/run/qubes-update", cleanup=False, logger=logger, show_progress=True, status_notifier=q2
        )
        fake_proc = mock.MagicMock()
        fake_proc.stdout = io.BytesIO((b"A" * 4096 + b"\n") * 768)  # ~3 MiB
        conn2._collect_stdout(fake_proc)
        queued_bytes = 0
        while not q2.empty():
            queued_bytes += len(str(q2.get()))
        stdout_bounded = queued_bytes <= 1200 * 1024
        print(f"[check 4] _collect_stdout(3 MiB) queued_bytes={queued_bytes}, bounded={stdout_bounded}")

        # 4. Check guest init_logs(qname=None) permissions
        guest_log_dir = os.path.join(tmp, "guest-log")
        log, handler, _, log_path, _ = init_logs(
            directory=guest_log_dir, file="update-agent.log", truncate_file=True, qname=None
        )
        log.removeHandler(handler)
        handler.close()
        mode_bits = stat.S_IMODE(os.stat(log_path).st_mode)
        guest_log_private = (mode_bits & 0o077) == 0
        print(f"[check 5] guest update-agent.log mode={oct(mode_bits)}, private={guest_log_private}")

        all_defended = (
            len(leaked_dirs) == 0
            and bounded_read_cmd
            and sanitized_bounded
            and stdout_bounded
            and guest_log_private
        )
        print(f"DEFENSIVE_INVARIANT_HELD={all_defended}")
        return 0 if all_defended else 2


if __name__ == "__main__":
    sys.exit(main())
