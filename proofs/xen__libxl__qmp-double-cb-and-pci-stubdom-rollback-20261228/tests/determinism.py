#!/usr/bin/env python3
import os
import re
import shutil
import subprocess
import sys

W = "/tmp/libxl-harness"
TREES = ("staging", "qubes")
VARIANTS = ("base", "fixA", "fixB", "fixB2", "fixAB")
RUNS = 3


def normalise(text):
    text = re.sub(r"==\d+==", "==PID==", text)
    text = re.sub(r"0x[0-9a-fA-F]+", "0xADDR", text)
    text = re.sub(r"\b[0-9a-f]{12,}\b", "HASH", text)
    text = re.sub(r"BuildId: [0-9a-f]+", "BuildId: X", text)
    text = re.sub(r"\(/[^)]*h-test\+0xADDR\)", "(h-test+0xADDR)", text)
    return text


def run_variant(tree, variant, n):
    env = dict(os.environ)
    p = subprocess.run(["sh", f"{W}/tests/harness/run-tests.sh", tree, variant], capture_output=True, text=True, env=env)
    logs = f"{W}/out/{tree}-{variant}/logs"
    dst = f"{W}/out/{tree}-{variant}/logs-run{n}"
    shutil.rmtree(dst, ignore_errors=True)
    shutil.copytree(logs, dst)
    return p.returncode, p.stdout


def main():
    problems = 0
    total_runs = 0
    for tree in TREES:
        for variant in VARIANTS:
            outs = []
            for n in range(1, RUNS + 1):
                rc, table = run_variant(tree, variant, n)
                outs.append((rc, table))
                total_runs += len(os.listdir(f"{W}/out/{tree}-{variant}/logs-run{n}"))
            names = sorted(os.listdir(f"{W}/out/{tree}-{variant}/logs-run1"))
            diffs = []
            for name in names:
                texts = [normalise(open(f"{W}/out/{tree}-{variant}/logs-run{n}/{name}", errors="replace").read()) for n in range(1, RUNS + 1)]
                if len(set(texts)) != 1:
                    diffs.append(name)
            rcs = {o[0] for o in outs}
            tables = {normalise(re.sub(r"logs in .*", "", o[1])) for o in outs}
            status = "identical" if not diffs and len(rcs) == 1 and len(tables) == 1 else "DIFFERENT"
            if status != "identical":
                problems += 1
            print(f"{tree}-{variant}: {len(names)} scenarios x {RUNS} runs, exit codes {sorted(rcs)}, normalised logs {status}" + (f" ({diffs})" if diffs else ""))
    print(f"total scenario runs: {total_runs}")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
