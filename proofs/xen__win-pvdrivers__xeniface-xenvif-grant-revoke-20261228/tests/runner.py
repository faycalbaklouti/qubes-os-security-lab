#!/usr/bin/env python3
"""Build and run one harness against several git revisions of a driver.

Each case names a harness C file, the driver definitions to extract from each
revision (printed unchanged by extract.py) and the scenarios to run. For every
revision and scenario the harness binary is run under ASan/UBSan and the
outcome is classified from its exit status and sanitizer report.
"""
import json
import pathlib
import re
import subprocess
import sys

HARNESS = pathlib.Path(__file__).resolve().parent
ROOT = HARNESS.parent
CFLAGS = ["-std=gnu11", "-O1", "-g", "-fno-omit-frame-pointer",
          "-fsanitize=address,undefined", "-fno-sanitize-recover=undefined",
          "-Wall", "-Wextra", "-Werror"]
ASAN_RE = re.compile(r"ERROR: AddressSanitizer: ([\w-]+)")
UBSAN_RE = re.compile(r"runtime error: (.*)")


def classify(proc):
    text = proc.stderr
    m = ASAN_RE.search(text)
    if m:
        return "ASAN:" + m.group(1)
    m = UBSAN_RE.search(text)
    if m:
        return "UBSAN:" + m.group(1).strip()[:60]
    return "OK" if proc.returncode == 0 else "EXIT:%d" % proc.returncode


def extract(rev, spec, out):
    proc = subprocess.run(
        [sys.executable, str(HARNESS / "extract.py"), str(ROOT / rev["git"]), rev["rev"],
         spec["path"], spec["kind"], spec["name"]],
        capture_output=True, text=True)
    if proc.returncode != 0:
        if not spec.get("optional"):
            raise RuntimeError("%s: %s %s %s: %s" % (rev["label"], spec["path"], spec["kind"], spec["name"], proc.stderr.strip()))
        out.write_text("/* %s does not exist in %s */\n" % (spec["name"], rev["rev"]))
        return
    out.write_text(proc.stdout)


def run_case(case, only=None):
    results = {}
    log_dir = HARNESS / "logs" / case["name"]
    log_dir.mkdir(parents=True, exist_ok=True)
    for rev in case["revs"]:
        if only and rev["label"] not in only:
            continue
        bdir = HARNESS / "build" / case["name"] / rev["label"]
        bdir.mkdir(parents=True, exist_ok=True)
        for spec in case["extract"]:
            path = spec["path_by_label"].get(rev["label"], spec["path"]) if "path_by_label" in spec else spec["path"]
            extract(rev, dict(spec, path=path), bdir / spec["inc"])
        binary = bdir / "harness"
        cc = case.get("cc", "gcc")
        flags = CFLAGS + rev.get("cflags", []) + case.get("cflags", [])
        cmd = [cc] + flags + ["-I", str(HARNESS / "shim"), "-I", str(HARNESS / "build" / "xenhdr"),
                              "-I", str(bdir), str(HARNESS / case["source"]), "-o", str(binary)]
        build = subprocess.run(cmd, capture_output=True, text=True)
        (log_dir / ("%s.build.log" % rev["label"])).write_text(
            "$ " + " ".join(cmd) + "\n" + build.stdout + build.stderr)
        if build.returncode != 0:
            results[rev["label"]] = {"build": "FAILED", "scenarios": {}}
            continue
        warnings = build.stderr.count("warning:")
        entry = {"build": "OK", "warnings": warnings, "scenarios": {}}
        for scenario in case["scenarios"]:
            proc = subprocess.run([str(binary), scenario], capture_output=True, text=True,
                                  env={"ASAN_OPTIONS": "detect_leaks=0:abort_on_error=0",
                                       "UBSAN_OPTIONS": "print_stacktrace=0"})
            (log_dir / ("%s-%s.log" % (rev["label"], scenario))).write_text(
                "$ %s %s\nexit=%d\n--- stdout ---\n%s--- stderr ---\n%s" %
                (binary.name, scenario, proc.returncode, proc.stdout, proc.stderr))
            entry["scenarios"][scenario] = {"outcome": classify(proc),
                                            "stdout": proc.stdout.strip().splitlines()}
        results[rev["label"]] = entry
    return results


def cell(text, width=29):
    return text if len(text) < width else text[:width - 2] + ".."


def table(case, results):
    labels = [r["label"] for r in case["revs"] if r["label"] in results]
    width = max(len(s) for s in case["scenarios"]) + 2
    lines = ["%-*s" % (width, "scenario") + "".join("%-30s" % l for l in labels)]
    for sc in case["scenarios"]:
        row = "%-*s" % (width, sc)
        for l in labels:
            res = results[l]
            row += "%-30s" % cell(res["scenarios"][sc]["outcome"] if res["build"] == "OK" else "BUILD-FAILED")
        lines.append(row)
    return "\n".join(lines)


def main():
    spec_path = pathlib.Path(sys.argv[1])
    only = sys.argv[2].split(",") if len(sys.argv) > 2 else None
    ns = {}
    exec(spec_path.read_text(), ns)
    case = ns["CASE"]
    results = run_case(case, only)
    print("== %s ==" % case["name"])
    print(table(case, results))
    mismatches = []
    for label, expected in case.get("expected", {}).items():
        if label not in results or results[label]["build"] != "OK":
            mismatches.append("%s: build failed" % label)
            continue
        for sc, want in expected.items():
            got = results[label]["scenarios"][sc]["outcome"]
            if not got.startswith(want):
                mismatches.append("%s/%s: expected %s, got %s" % (label, sc, want, got))
    (HARNESS / "logs" / case["name"] / "summary.json").write_text(json.dumps(results, indent=1))
    (HARNESS / "logs" / case["name"] / "summary.txt").write_text(table(case, results) + "\n")
    if mismatches:
        print("UNEXPECTED:\n  " + "\n  ".join(mismatches))
        sys.exit(1)
    print("all outcomes as expected")


if __name__ == "__main__":
    main()
