import json, subprocess, sys
CMDS = {
    "freq": [
        "python3 src/decode.py --lines $(ls logs/*-d{stock,perf,des35,stock2}-d*.meta | sed 's/[.]meta$//') | cut -d' ' -f2,4",
        "grep -H -o 'payload_correct=[0-9]*/64' logs/*-f{stock,perf,des35,stock2}.rx",
    ],
    "xin": [
        "python3 src/decode.py --lines $(ls logs/{b1,b4}-xin-passive-*.meta | sed 's/[.]meta$//') | cut -d' ' -f2,4-",
        "python3 src/decode.py --lines $(ls logs/{b1,b4}-xin-covert-*.meta | sed 's/[.]meta$//') | cut -d' ' -f2,4",
        "python3 src/decode.py --lines $(ls logs/{s0,b5}-xin-*.meta | sed 's/[.]meta$//') | grep -o 'avx_reads=[0-9]*/[0-9]*' | awk -F'[=/]' '{n++; a+=$2; t+=$3} END {print n, \"runs:\", a, \"of\", t, \"reads with AVX state in use\"}'",
        "grep -H -o 'Support for HVM VMs: .*' logs/{s0,b1,b4,b5}-xin-covert-50.meta",
        "grep -h -o 'xcr0=0x[0-9a-f]*' logs/{b1,b4}-xin-*.rx | sort | uniq -c",
    ],
    "cost": [
        "python3 src/cost_summary.py logs/{s0,b5,b3,b1}-cost-hwp{stock,perf}.overhead | grep -E \"^==|yield|qrexec 'true'|qube start\"",
        "grep -H -o -E 'Other: .*|dom0_uptime=[0-9.]*' logs/{s0,b5,b3,b1}-cost-hwpstock.meta",
        "grep -H 'SHARE' logs/{s0,b5,b1}-share.share",
    ],
}
out = {}
for key, cmds in CMDS.items():
    parts = []
    for c in cmds:
        r = subprocess.run(["bash", "-c", c], cwd=sys.argv[1], capture_output=True, text=True, env={"LC_ALL": "C", "PATH": "/usr/bin:/bin"})
        if r.returncode != 0 or r.stderr:
            raise SystemExit(f"command failed: {c}\n{r.stderr}")
        parts.append("$ " + c + "\n" + r.stdout.rstrip("\n"))
    out[key] = "\n".join(parts)
json.dump(out, open(sys.argv[2], "w"), indent=1)
for k, v in out.items():
    print(f"{k}: {len(v.splitlines())} lines, {len(v)} chars")
