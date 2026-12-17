import json
import os
import subprocess
import sys
import time

from stem import Signal
from stem.control import Controller

label, start_offset = sys.argv[1], sys.argv[2]
observe_after_jump = int(sys.argv[3]) if len(sys.argv) > 3 else 300
extra_torrc = sys.argv[4].replace("\\n", "\n") if len(sys.argv) > 4 else ""
out_dir = "/out"
log_path = f"{out_dir}/{label}.jsonl"
fake_file = "/tmp/ft"
tor_log = f"{out_dir}/{label}.tor.log"
data_dir = "/var/lib/tor-h"
faketime_lib = "/usr/lib/x86_64-linux-gnu/faketime/libfaketimeMT.so.1"

fake_env = dict(os.environ)
fake_env.update({
    "LD_PRELOAD": faketime_lib,
    "FAKETIME_TIMESTAMP_FILE": fake_file,
    "FAKETIME_CACHE_DURATION": "1",
    "DONT_FAKE_MONOTONIC": "1",
    "FAKETIME_DONT_FAKE_MONOTONIC": "1",
    "FAKETIME_FORCE_MONOTONIC_FIX": "0",
})


def record(event, **fields):
    entry = {"event": event, "real_utc": time.time(), **fields}
    with open(log_path, "a", encoding="utf-8") as handle:
        handle.write(json.dumps(entry) + "\n")
    print(json.dumps(entry), flush=True)


def faked_now():
    result = subprocess.run(["date", "-u", "+%s"], env=fake_env, capture_output=True, text=True, check=True)
    return int(result.stdout.strip())


def faked_clocks():
    probe = "import time; print(time.time(), time.monotonic())"
    result = subprocess.run(["python3", "-c", probe], env=fake_env, capture_output=True, text=True, check=True)
    fake_wall, fake_mono = (float(x) for x in result.stdout.split())
    return {"wall_offset_s": round(fake_wall - time.time(), 1), "mono_offset_s": round(fake_mono - time.monotonic(), 1)}


def state(controller):
    circuits = controller.get_circuits()
    built = [c for c in circuits if c.status == "BUILT"]
    return {
        "circuit_established": controller.get_info("status/circuit-established"),
        "dormant": controller.get_info("dormant"),
        "bootstrap": controller.get_info("status/bootstrap-phase").split("SUMMARY=")[0].strip(),
        "circuits_total": len(circuits),
        "circuits_built": len(built),
        "tor_clock_offset_s": faked_now() - int(time.time()),
    }


def poll(controller, phase, seconds, step=5):
    deadline = time.time() + seconds
    while time.time() < deadline:
        record("poll", phase=phase, **state(controller))
        time.sleep(step)


os.makedirs(out_dir, exist_ok=True)
os.makedirs(data_dir, exist_ok=True)
with open(fake_file, "w", encoding="utf-8") as handle:
    handle.write(start_offset + "\n")
with open("/tmp/torrc", "w", encoding="utf-8") as handle:
    handle.write(f"""DataDirectory {data_dir}
SocksPort 127.0.0.1:9050
ControlPort 127.0.0.1:9052
CookieAuthentication 1
DormantTimeoutEnabled 0
VirtualAddrNetworkIPv4 10.192.0.0/10
AutomapHostsOnResolve 1
ClientUseIPv6 1
ClientUseIPv4 1
Log notice file {tor_log}
{extra_torrc}
""")

record("start", label=label, start_offset=start_offset, extra_torrc=extra_torrc,
       tor_version=subprocess.run(["tor", "--version"], capture_output=True, text=True).stdout.splitlines()[0],
       hostname=os.uname().nodename,
       boot_id=open("/proc/sys/kernel/random/boot_id", encoding="utf-8").read().strip(),
       **faked_clocks())
tor = subprocess.Popen(["tor", "-f", "/tmp/torrc"], env=fake_env, stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT)

controller = None
for _ in range(120):
    try:
        controller = Controller.from_port(address="127.0.0.1", port=9052)
        controller.authenticate()
        break
    except Exception:
        time.sleep(1)
if controller is None:
    record("fatal", reason="control port unreachable")
    sys.exit(2)

controller.add_event_listener(lambda ev: record("tor_event", raw=str(ev)), "STATUS_CLIENT", "STATUS_GENERAL")

deadline = time.time() + 900
while time.time() < deadline:
    current = state(controller)
    if current["circuit_established"] == "1" and "PROGRESS=100" in current["bootstrap"]:
        record("bootstrapped", **current)
        break
    time.sleep(5)
else:
    record("fatal", reason="no bootstrap within 900s", **state(controller))
    sys.exit(3)

poll(controller, "steady_before_jump", 30)

with open(fake_file, "w", encoding="utf-8") as handle:
    handle.write("+0\n")
record("clock_step_forward", new_offset="+0", **faked_clocks())
time.sleep(2)
poll(controller, "after_jump", observe_after_jump)

controller.signal(Signal.NEWNYM)
record("sent", signal="NEWNYM")
poll(controller, "after_newnym", 60)

controller.signal(Signal.ACTIVE)
record("sent", signal="ACTIVE")
poll(controller, "after_active", 60)

curl = subprocess.run(["curl", "-sS", "--max-time", "90", "--socks5-hostname", "127.0.0.1:9050",
                       "https://check.torproject.org/api/ip"], capture_output=True, text=True)
record("socks_stream", rc=curl.returncode, stdout=curl.stdout.strip()[:200], stderr=curl.stderr.strip()[:200])
poll(controller, "after_stream", 30)

controller.close()
tor.terminate()
tor.wait(timeout=30)
with open(tor_log, encoding="utf-8", errors="replace") as handle:
    keep = [line.rstrip() for line in handle
            if any(key in line for key in ("jumped", "idle for", "Bootstrapped 100", "successfully opened", "behind", "ahead", "dormant", "active"))]
record("tor_log_excerpt", lines=keep[:40])
record("done")
