#!/bin/bash
set -eu

WORK="<lanes>/QUBES-HARNESS-BATCH7/work"
TMPDIR="$(mktemp -d "$WORK/h12b_tmp_XXXXXX")"
trap 'rm -rf "$TMPDIR"' EXIT

mkdir -p "$TMPDIR/fakebin"
cat > "$TMPDIR/fakebin/modprobe" <<'EOF'
#!/bin/sh
exit 0
EOF
chmod +x "$TMPDIR/fakebin/modprobe"

python3 -u - "$TMPDIR" <<'PY'
import fcntl, os, select, subprocess, sys, time

tmpdir = sys.argv[1]
fakebin = os.path.join(tmpdir, "fakebin")

def get_rss_kb(pid):
    try:
        with open(f"/proc/{pid}/status") as f:
            for line in f:
                if line.startswith("VmRSS:"):
                    return int(line.split()[1])
    except FileNotFoundError:
        return 0
    return 0

def shell_cmd(label, script, statefile):
    if label == "dash":
        return ["/bin/dash", script, statefile]
    if label == "bash":
        return ["/bin/bash", script, statefile]
    return ["/bin/busybox", "sh", "-c", 'modprobe() { return 0; }; . "$1"', "_", script, statefile]

for rel in ["r44", "r43"]:
    script = f"<lanes>/qubeswave/trees/{rel}/qubes-app-linux-usb-proxy/src/usb-import"
    print(f"================ [h12b_usb_import_handshake] TREE={rel} ================")
    print(f"Target script: {script}")
    with open(script) as f:
        for i, line in enumerate(f, 1):
            if "read untrusted_devid" in line:
                print(f"  L{i}: {line.rstrip()}")

    env = os.environ.copy()
    env["PATH"] = fakebin + ":" + env.get("PATH", "")
    env["SERVICE_ATTACH_PID"] = ""

    for label in ["dash", "bash", "busybox_sh"]:
        sf = os.path.join(tmpdir, f"st_hang_{rel}_{label}.txt")
        p = subprocess.Popen(shell_cmd(label, script, sf), stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env)
        t0 = time.monotonic()
        try:
            p.wait(timeout=0.5)
            raise AssertionError(f"Expected hang for {label}, exited {p.returncode}: {p.stderr.read()}")
        except subprocess.TimeoutExpired:
            dt_ms = int((time.monotonic() - t0) * 1000)
            still = (p.poll() is None)
            p.kill()
            p.wait()
            print(f"  [Hang] shell={label:10s} blocked_in_read={still} elapsed_ms={dt_ms} (no timeout on line 120)")

    for label in ["dash", "bash", "busybox_sh"]:
        sf = os.path.join(tmpdir, f"st_mem_{rel}_{label}.txt")
        p = subprocess.Popen(shell_cmd(label, script, sf), stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env)
        time.sleep(0.05)
        base_rss = get_rss_kb(p.pid)
        fl = fcntl.fcntl(p.stdin.fileno(), fcntl.F_GETFL)
        fcntl.fcntl(p.stdin.fileno(), fcntl.F_SETFL, fl | os.O_NONBLOCK)
        sent = 0
        chunk = b"A" * 65536
        deadline = time.monotonic() + 1.5
        while time.monotonic() < deadline and p.poll() is None:
            _, w, _ = select.select([], [p.stdin], [], 0.1)
            if w:
                try:
                    sent += os.write(p.stdin.fileno(), chunk)
                except BlockingIOError:
                    pass
        final_rss = get_rss_kb(p.pid)
        still = (p.poll() is None)
        p.kill()
        p.wait()
        delta = final_rss - base_rss
        print(f"  [Mem 1.5s stream] shell={label:10s} sent={sent}B base_VmRSS_kB={base_rss} final_VmRSS_kB={final_rss} delta_kB={delta} still_blocked={still}")
        assert sent >= 512 * 1024 and delta >= 500 and still

    print(f"PASS [{rel}]: Q44-G-0078-01 REPRODUCED")
PY
