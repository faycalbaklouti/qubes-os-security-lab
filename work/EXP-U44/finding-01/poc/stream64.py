#!/usr/bin/python3
import subprocess
import sys
import time

mb = int(sys.argv[1]) if len(sys.argv) > 1 else 64
p = subprocess.Popen(
    ["/usr/bin/qrexec-client-vm", "e2e-exp-u44-usb", "ctap.GetInfo"],
    stdin=subprocess.PIPE,
    stdout=subprocess.PIPE,
    stderr=subprocess.PIPE,
)
chunk = b"\x41" * (1024 * 1024)
t0 = time.monotonic()
sent_mb = 0
early_pipe = False
try:
    p.stdin.write(b"\x04" + chunk[1:])
    sent_mb += 1
    for _ in range(mb - 1):
        p.stdin.write(chunk)
        p.stdin.flush()
        sent_mb += 1
        time.sleep(0.03)
    p.stdin.close()
except BrokenPipeError:
    early_pipe = True
out, err = p.communicate(timeout=30)
dt = time.monotonic() - t0
print(f"STREAM_MiB={mb} sent_mb={sent_mb} early_pipe={early_pipe} rc={p.returncode} stdout={out.hex()} dt={dt:.2f}s")
