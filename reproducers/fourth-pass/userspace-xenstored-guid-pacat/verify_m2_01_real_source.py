#!/usr/bin/env python3
"""Test the real qubes-guid cardinal parser before/after a one-file patch.

No privileged binary is executed. The static function is extracted verbatim
from an upstream git revision, compiled with small Xlib stubs and sanitizers,
then extracted again from the *actual patched source*. No FIX_APPLIED model is
used; if the proposed patch does not change the parser, the test fails.
"""

import argparse
import ctypes
import hashlib
import os
from pathlib import Path
import subprocess
import sys
import tempfile


FUNCTION = "static void parse_cmdline_prop(Ghandles *g) {"
NEXT_FUNCTION = "\nstatic void parse_trayicon_mode"
SOURCE_FILE = "gui-daemon/xside.c"
OLD_ALLOCATION = "value_c = malloc(nelements * 4);"
FIXED_ALLOCATION = "value_c = malloc(nelements * sizeof(*value_c));"
CASES = ("TEST_PROP=c:1", "TEST_PROP=c:1,2,3,0x10")


def run(command, *, cwd=None, env=None):
    return subprocess.run(
        command,
        cwd=cwd,
        env=env,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        check=False,
    )


def extract_parser(source):
    if source.count(FUNCTION) != 1:
        raise RuntimeError("expected exactly one upstream cardinal parser")
    start = source.index(FUNCTION)
    end = source.index(NEXT_FUNCTION, start)
    function = source[start:end].strip()
    if not function.endswith("}"):
        raise RuntimeError("incomplete parser extraction")
    return function + "\n"


def require_success(result, description):
    if result.returncode:
        raise RuntimeError(f"{description}: exit={result.returncode}\n{result.stdout}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, required=True, help="qubes-gui-daemon checkout")
    parser.add_argument("--ref", default="origin/main", help="clean upstream git revision")
    parser.add_argument("--patch", type=Path, required=True, help="proposed one-file patch")
    parser.add_argument("--scratch", type=Path, help="remote scratch parent (not local /tmp)")
    parser.add_argument("--trace-output", type=Path, help="new file for full sanitizer output")
    opts = parser.parse_args()

    if ctypes.sizeof(ctypes.c_long) != 8:
        print("M2-01 SKIP (exit 77): the pre-fix overflow requires LP64 with sizeof(long)=8")
        sys.exit(77)

    harness = Path(__file__).with_name("test_m2_01.c")
    patch = opts.patch.resolve(strict=True)
    repo = opts.repo.resolve(strict=True)
    if not harness.is_file():
        raise RuntimeError(f"missing test harness: {harness}")
    ref = run(["git", "-C", str(repo), "rev-parse", "--verify", opts.ref])
    require_success(ref, "resolve upstream revision")
    revision = ref.stdout.strip()
    original = run(["git", "-C", str(repo), "show", f"{revision}:{SOURCE_FILE}"])
    require_success(original, "load upstream source")
    if original.stdout.count(OLD_ALLOCATION) != 1:
        raise RuntimeError("the selected upstream revision does not contain the unfixed bug")

    lines = [
        "M2-01 REAL SOURCE REGRESSION (not a live root exploit or RPM rebuild)",
        f"UPSTREAM_REF={opts.ref}",
        f"UPSTREAM_SHA={revision}",
        f"SOURCE_PATH={SOURCE_FILE}",
        f"PATCH_SHA256={hashlib.sha256(patch.read_bytes()).hexdigest()}",
        f"HARNESS_SHA256={hashlib.sha256(harness.read_bytes()).hexdigest()}",
    ]
    scratch = opts.scratch.resolve(strict=True) if opts.scratch else None
    with tempfile.TemporaryDirectory(prefix="m2-01-source-", dir=scratch) as folder:
        work = Path(folder)
        upstream_copy = work / SOURCE_FILE
        upstream_copy.parent.mkdir(parents=True)
        upstream_copy.write_text(original.stdout)
        dry_run = run(["git", "apply", "--check", "--whitespace=error", str(patch)], cwd=work)
        require_success(dry_run, "apply --check on the actual upstream source")
        applied = run(["git", "apply", "--whitespace=error", str(patch)], cwd=work)
        require_success(applied, "apply proposed patch on the actual upstream source")
        patched = upstream_copy.read_text()
        if patched.count(FIXED_ALLOCATION) != 1 or OLD_ALLOCATION in patched:
            raise RuntimeError("patch did not fix the cardinal allocation in the real parser")
        (work / "parse_cmdline_prop_orig.inc").write_text(extract_parser(original.stdout))
        (work / "parse_cmdline_prop_fixed.inc").write_text(extract_parser(patched))

        for fixed in (False, True):
            stage = "POST" if fixed else "PRE"
            exe = work / f"test_m2_01_{stage.lower()}"
            command = [
                "clang", "-O1", "-g", "-Wall", "-Wextra", "-Werror",
                "-fsanitize=address,undefined", "-fno-omit-frame-pointer",
                f"-I{work}",
            ]
            if fixed:
                command.append("-DUSE_FIXED")
            command.extend([str(harness), "-o", str(exe)])
            build = run(command)
            require_success(build, f"{stage} sanitizer build")
            lines.append("$ " + " ".join(command))
            for case in CASES:
                check = run(
                    [str(exe), case],
                    env={**os.environ,
                         "ASAN_OPTIONS": "detect_leaks=1:halt_on_error=1",
                         "UBSAN_OPTIONS": "halt_on_error=0"},
                )
                lines.extend((f"$ {exe} {case}", check.stdout.rstrip(),
                              f"[{stage} exit={check.returncode}]"))
                if fixed:
                    if check.returncode or "[M2-01] PASS:" not in check.stdout or "Sanitizer" in check.stdout:
                        raise RuntimeError(f"{stage} failed for {case}:\n{check.stdout}")
                elif check.returncode == 0 or "AddressSanitizer: heap-buffer-overflow" not in check.stdout or "WRITE of size 8" not in check.stdout:
                    raise RuntimeError(f"{stage} did not reproduce heap overflow for {case}:\n{check.stdout}")
                print(f"{stage} {case} exit={check.returncode}: " +
                      ("PASS no sanitizer error" if fixed else "FAIL heap-buffer-overflow WRITE of size 8"))
    lines.append("RESULT=PASS: real upstream parser fails before; actual patched parser passes after")
    if opts.trace_output:
        with opts.trace_output.open("x") as trace:
            trace.write("\n".join(lines) + "\n")
        print(f"Full trace: {opts.trace_output}")
    print(lines[-1])


if __name__ == "__main__":
    try:
        main()
    except (OSError, RuntimeError, subprocess.SubprocessError) as exc:
        print(f"M2-01 VERIFY ERROR: {exc}", file=sys.stderr)
        sys.exit(1)
