import os
import socket
import sys
import time

hours = float(sys.argv[1])
ids = sys.argv[2:]
state_dir = os.environ.get("SENPI_MONITOR_STATE_DIR")
start = time.time()
if state_dir:
    path = os.path.join(state_dir, "start")
    try:
        start = float(open(path).read())
    except (OSError, ValueError):
        open(path, "w").write(str(start))
deadline = start + hours * 3600


def stat_all():
    codes = {}
    with socket.create_connection(("nntp.lore.kernel.org", 119), timeout=60) as s:
        f = s.makefile("rwb")
        f.readline()
        for mid in ids:
            f.write(f"STAT <{mid}>\r\n".encode())
            f.flush()
            codes[mid] = f.readline().decode("utf-8", "replace").split()[0]
        f.write(b"QUIT\r\n")
        f.flush()
    return codes


while time.time() < deadline:
    try:
        for mid, code in stat_all().items():
            if code == "223":
                print(f"LORE_FOUND {mid}", flush=True)
                sys.exit(0)
    except OSError as exc:
        print(f"nntp error: {exc}", file=sys.stderr, flush=True)
    time.sleep(600)
print("RETRY_DUE no held copy reached lore within the cool-down", flush=True)
