import json
import subprocess
import sys

CMDS = {
    "freq": [
        "python3 src/decode.py --lines $(ls logs/*-d{stock,perf,des35,stock2}-d*.meta logs/b2-dnoturbo-d*.meta | sed 's/[.]meta$//')",
        "grep -H -o 'payload_correct=[0-9]*/64 .* delta_mhz=[-0-9.]*' logs/*-f{stock,perf,des35,stock2}.rx",
        "grep -H -m2 -E 'configured limits|desired' logs/s0-duty-para-{before,performance,desired35,restored}.txt",
    ],
    "xin": [
        "python3 src/decode.py --lines $(ls logs/{s0,b1,b4,b5}-xin-*.meta | sed 's/[.]meta$//')",
        "grep -H -o 'Support for HVM VMs: .*' logs/{s0,b1,b4,b5}-xin-covert-50.meta",
        "grep -h -o 'xcr0=0x[0-9a-f]*' logs/{b1,b4}-xin-*.rx | sort | uniq -c",
    ],
    "cost": [
        "python3 src/cost_summary.py logs/{s0,b5,b1,b3}-cost-hwp{stock,perf}.overhead | grep -E '^==|yield|qrexec|qube start'",
        "grep -H -o 'Other: .*' logs/{s0,b5,b1,b3}-cost-hwpstock.meta",
        "grep -H 'SHARE' logs/{s0,b5,b1,b3}-share.share",
    ],
}

out = {}
for key, cmds in CMDS.items():
    parts = []
    for c in cmds:
        r = subprocess.run(["bash", "-c", c], cwd=sys.argv[1], capture_output=True, text=True)
        if r.returncode != 0 or r.stderr:
            raise SystemExit(f"command failed: {c}\n{r.stderr}")
        parts.append("$ " + c + "\n" + r.stdout.rstrip("\n"))
    out[key] = "\n".join(parts)
json.dump(out, open(sys.argv[2], "w"), indent=1)
for k, v in out.items():
    print(f"===== {k} ({len(v.splitlines())} lines)")
    print(v)
