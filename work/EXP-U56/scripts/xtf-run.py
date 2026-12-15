#!/usr/bin/env python3
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

TOP = Path(sys.argv[1])
CATEGORIES = set(sys.argv[2].split(","))
OUT = Path(sys.argv[3])
AS_PVH = len(sys.argv) > 4 and sys.argv[4] == "pvh"
PREFIX = "e2e-exp-u56-xtf-"
RESULT_RE = re.compile(r"Test result: (\w+)")
CONSOLE_LOG = "/var/log/xen/console/guest-{}.log"


def run(cmd, timeout=30):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)


def one(cfg_path, tests_dir):
    text = cfg_path.read_text()
    orig = re.search(r'^name="([^"]+)"', text, re.M).group(1)
    name = PREFIX + orig[len("test-"):]
    text = re.sub(r'^name="[^"]+"', f'name="{name}"', text, flags=re.M)
    text = text.replace("/srv/lanes/EXP-U56/src/xtf/tests", str(tests_dir))
    if AS_PVH and re.search(r'^type="hvm"', text, re.M):
        text = re.sub(r'^type="hvm"', 'type="pvh"', text, flags=re.M)
        text = re.sub(r'^builder=.*$', '', text, flags=re.M)
        text = re.sub(r'^firmware_override=', 'kernel=', text, flags=re.M)
    tmp = OUT / "cfg" / (name + ".cfg")
    tmp.write_text(text)

    run(["xl", "destroy", name])
    log = Path(CONSOLE_LOG.format(name))
    if log.exists():
        log.unlink()
    created = run(["xl", "create", "-p", str(tmp)], timeout=60)
    if created.returncode:
        return orig, "CREATE-FAILED", created.stderr.strip()[-400:]

    console = subprocess.Popen(["xl", "console", name], stdout=subprocess.PIPE,
                               stderr=subprocess.STDOUT, text=True)
    run(["xl", "unpause", name])
    try:
        out, _ = console.communicate(timeout=90)
    except subprocess.TimeoutExpired:
        console.kill()
        out, _ = console.communicate()
        run(["xl", "destroy", name])
        return orig, "TIMEOUT", out[-400:]

    run(["xl", "destroy", name])
    m = RESULT_RE.findall(out)
    if not m and log.exists():
        out = log.read_text(errors="replace")
        m = RESULT_RE.findall(out)
    return orig, (m[-1] if m else "NO-RESULT"), out[-600:]


def main():
    tests_dir = TOP / "tests"
    (OUT / "cfg").mkdir(parents=True, exist_ok=True)
    meta = {
        "boot_id": Path("/proc/sys/kernel/random/boot_id").read_text().strip(),
        "xl_info": run(["xl", "info"]).stdout,
        "rpm": run(["rpm", "-q", "xen-hypervisor"]).stdout.strip(),
        "start": time.strftime("%FT%TZ", time.gmtime()),
        "categories": sorted(CATEGORIES),
        "hvm_tests_booted_as_pvh": AS_PVH,
    }
    results = []
    for info in sorted(tests_dir.glob("*/info.json")):
        j = json.loads(info.read_text())
        if j.get("category") not in CATEGORIES:
            continue
        for cfg in sorted(info.parent.glob("test-*.cfg")):
            orig, verdict, tail = one(cfg, tests_dir)
            results.append({"test": orig, "category": j["category"],
                            "result": verdict, "tail": tail})
            print(f"{orig:45s} {verdict}", flush=True)
    meta["end"] = time.strftime("%FT%TZ", time.gmtime())
    (OUT / "results.json").write_text(json.dumps({"meta": meta, "results": results},
                                                 indent=1))
    leftover = [l for l in run(["xl", "list"]).stdout.splitlines() if PREFIX in l]
    print("LEFTOVER_DOMAINS", len(leftover))
    print("XTF-DONE")


if __name__ == "__main__":
    main()
