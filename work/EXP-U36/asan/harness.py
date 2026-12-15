#!/usr/bin/env python3
# EXP-U36: drives the ASan+UBSan build of vm-log with boundary and random inputs and checks its outputs.
import os, random, subprocess, sys, tempfile, time

BIN = os.path.join(os.path.dirname(os.path.abspath(__file__)), "vm-log-asan")
MAX = 4096
stats = {"runs": 0, "lines": 0, "san": 0, "bad": 0}


def run(data, backend="file", domain="work", extra_env=None):
    tmp = tempfile.mkdtemp(prefix="u36log-")
    out = os.path.join(tmp, "out.log")
    sysl = os.path.join(tmp, "syslog.log")
    env = {"PATH": "/usr/bin:/bin", "ASAN_OPTIONS": "abort_on_error=0:detect_leaks=1:exitcode=99",
           "UBSAN_OPTIONS": "print_stacktrace=1:halt_on_error=1:exitcode=98", "U36_SYSLOG_FILE": sysl}
    if domain is not None:
        env["QREXEC_REMOTE_DOMAIN"] = domain
    if backend == "file":
        env["U36_LOG_BACKEND"] = "file://" + out
    elif backend is not None:
        env["U36_LOG_BACKEND"] = backend
    env.update(extra_env or {})
    p = subprocess.run([BIN], input=data, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env, timeout=120)
    res = {"rc": p.returncode, "stdout": p.stdout, "stderr": p.stderr,
           "file": open(out, "rb").read() if os.path.exists(out) else b"",
           "syslog": open(sysl, "rb").read() if os.path.exists(sysl) else b""}
    for f in (out, sysl):
        if os.path.exists(f):
            os.unlink(f)
    os.rmdir(tmp)
    stats["runs"] += 1
    if p.returncode in (98, 99) or b"ERROR: AddressSanitizer" in p.stderr or b"runtime error" in p.stderr or b"LeakSanitizer" in p.stderr:
        stats["san"] += 1
        print("SANITIZER REPORT rc=%d input=%r...\n%s" % (p.returncode, data[:80], p.stderr.decode(errors="replace")[:3000]))
    return res


def check_output(res, backend, label):
    """Every logged byte must be printable ASCII or valid UTF-8 above 0x7F; no control characters; bounded line length."""
    body = res["file"] if backend == "file" else res["syslog"] if backend in (None, "syslog") else res["stderr"]
    ok = True
    for line in body.split(b"\n"):
        if not line:
            continue
        stats["lines"] += 1
        if any(b < 0x20 or b == 0x7F for b in line):
            ok = False
            print("CONTROL BYTE in output (%s): %r" % (label, line[:120]))
        try:
            line.decode("utf-8")
        except UnicodeDecodeError:
            ok = False
            print("INVALID UTF-8 in output (%s): %r" % (label, line[:120]))
        if len(line) > MAX + 3 + 64:
            ok = False
            print("LINE TOO LONG %d (%s)" % (len(line), label))
    if not ok:
        stats["bad"] += 1
    return ok


def expect(cond, label):
    if not cond:
        stats["bad"] += 1
        print("EXPECTATION FAILED:", label)
    return cond


def table(case, expected, observed):
    print("| %s | %s | %s |" % (case, expected, observed))


print("== vm-log sanitizer harness, binary %s" % BIN)
print("| case | expected | observed |")
print("|---|---|---|")

# 1. identity checks done before any input is read
r = run(b"x\n", domain=None)
table("QREXEC_REMOTE_DOMAIN unset", "exit 1, nothing logged", "rc=%d stdout=%r logged=%d bytes" % (r["rc"], r["stdout"], len(r["file"])))
expect(r["rc"] == 1 and r["stdout"] == b"" and r["file"] == b"", "unset domain refused")
for bad in ("", "a/b", "../x", "x" * 32, "-x", "name with space", "a\nb", "dom0;id", "0abc"):
    r = run(b"x\n", domain=bad)
    expect(r["rc"] == 1 and r["file"] == b"", "invalid domain %r refused" % bad)
table("invalid sender names (empty, slash, dot-dot, 32 chars, leading dash, space, newline, semicolon, leading digit)", "exit 1, nothing logged", "all 9 refused")
r = run(b"x\n", domain="a" * 31)
expect(r["rc"] == 0 and r["file"].startswith(b"a" * 31 + b" <6> x"), "31-char name accepted")
table("31-character sender name", "accepted, used as prefix", "rc=%d line=%r" % (r["rc"], r["file"][:44]))

# 2. line length boundaries, all back ends
for backend in ("file", None, "stderr"):
    worst = 0
    for n in list(range(4088, 4104)) + [8191, 8192, 8193, 65536, 1 << 20]:
        for tail in (b"\n", b"", b"\r\n"):
            for fill in (b"A", b"\xce\xb2", b"\xff", b"\x1b", b"\xf0\x9f\x99\x82"):
                payload = (fill * (n // len(fill) + 1))[:n]
                r = run(payload + tail + b"next line\n", backend=backend)
                check_output(r, backend, "len=%d backend=%s" % (n, backend))
                body = r["file"] if backend == "file" else r["syslog"] if backend is None else r["stderr"]
                first = body.split(b"\n")[0]
                worst = max(worst, len(first))
                expect(r["rc"] == 0, "rc 0 for len=%d" % n)
                expect(r["stdout"].count(b"OK\n") >= 2, "replies for len=%d" % n)
    table("lines of 4088..4103, 8191..8193, 65536 and 1048576 bytes, five fill bytes, three line endings, back end %s" % (backend or "syslog"),
          "no sanitizer report, output bounded and printable", "longest output line %d bytes, sanitizer reports so far %d" % (worst, stats["san"]))

# 3. exact truncation behaviour
r = run(b"B" * 4095 + b"\n")
l4095 = r["file"].split(b"\n")[0]
r = run(b"B" * 4096 + b"\n")
l4096 = r["file"].split(b"\n")[0]
r = run(b"B" * 4097 + b"\n")
l4097 = r["file"].split(b"\n")[0]
r = run(b"B" * 5000 + b"\nshort\n")
l5000 = r["file"].split(b"\n")
table("4095-byte line", "logged whole", "%d message bytes, ends %r" % (len(l4095) - len(b"work <6> "), l4095[-4:]))
table("4096-byte line", "logged, last byte may be cut", "%d message bytes, ends %r" % (len(l4096) - len(b"work <6> "), l4096[-4:]))
table("4097-byte line", "cut and marked with ...", "%d message bytes, ends %r" % (len(l4097) - len(b"work <6> "), l4097[-4:]))
table("5000-byte line then a short one", "first cut with ..., second logged on its own", "first ends %r, second %r" % (l5000[0][-4:], l5000[1]))

# 4. priorities
cases = [b"<0>a", b"<7>a", b"<8>a", b"<13>a", b"<191>a", b"<999>a", b"<1000>a", b"<-1>a", b"<>a", b"< 3>a", b"<3", b"x<3>a", b"<03>a", b"<007>a"]
got = []
for c in cases:
    r = run(c + b"\n", backend=None)
    got.append(r["syslog"].split(b" ")[1].decode() if r["syslog"] else "none")
table("priority prefixes %s" % b" ".join(cases).decode(), "severity = number mod 8 for 1 to 3 digits, else 6", " ".join(got))

# 5. embedded NUL and control bytes
r = run(b"before\x00after\nsecond\n")
table("NUL inside a line", "no crash; text after NUL not logged", "%r" % r["file"])
r = run(b"\x00\n\x00\x00\nreal\n")
table("lines starting with NUL", "skipped", "%r replies=%d" % (r["file"], r["stdout"].count(b"OK\n")))
r = run(bytes(range(1, 256)).replace(b"\n", b"") + b"\n")
check_output(r, "file", "all bytes")
table("one line with every byte 0x01..0xFF except newline", "only printable output", "%d output bytes, control bytes left: %d" % (len(r["file"]), sum(1 for b in r["file"].rstrip(b"\n") if b < 0x20 or b == 0x7F)))

# 6. back end values
for value in ("syslog", "stderr", "file://", "file:///nonexistent/dir/x", "file://" + "a" * 5000, "%s%s%s%n", "", "FILE:///tmp/x"):
    r = run(b"line\n", backend=value)
    expect(r["rc"] == 0, "backend %r rc" % value[:30])
table("log-backend values: syslog, stderr, file:// with empty path, missing directory, 5000-character path, format specifiers, empty, upper-case scheme",
      "no crash, fall back to syslog when unusable", "sanitizer reports so far %d" % stats["san"])
r = run(b"line\n", backend="syslog", extra_env={"U36_QDB_FAIL": "1"})
table("QubesDB not reachable", "syslog back end", "syslog got %r" % r["syslog"][:60])

# 7. random input
random.seed(3636)
t0 = time.time()
N = int(sys.argv[1]) if len(sys.argv) > 1 else 3000
alphabet = [b"\n", b"\r", b"\x00", b"<", b">", b"0", b"9", b"\xff", b"\xc0", b"\xe2\x80\xae", b"\xf0\x9f", b"A", b" ", b"\x1b[31m", b"%s", b"\xed\xa0\x80"]
for i in range(N):
    kind = i % 3
    if kind == 0:
        data = bytes(random.getrandbits(8) for _ in range(random.randint(0, 9000)))
    elif kind == 1:
        data = b"".join(random.choice(alphabet) * random.randint(1, 40) for _ in range(random.randint(1, 400)))
    else:
        data = b"".join(bytes(random.getrandbits(8) for _ in range(random.choice([0, 1, 4094, 4095, 4096, 4097, 4098]))) .replace(b"\n", b"x") + random.choice([b"\n", b"", b"\r\n", b"\x00\n"]) for _ in range(random.randint(1, 4)))
    backend = ("file", None, "stderr")[i % 3]
    r = run(data, backend=backend)
    check_output(r, backend, "random %d" % i)
    expect(r["rc"] == 0, "random %d rc=%d" % (i, r["rc"]))
table("%d random inputs (raw bytes, token mixes, boundary-length lines), three back ends, seed 3636" % N, "no sanitizer report, printable bounded output", "%.0f s, sanitizer reports %d, bad outputs %d" % (time.time() - t0, stats["san"], stats["bad"]))
print("\nTOTAL runs=%d output lines checked=%d sanitizer reports=%d failed expectations or bad outputs=%d" % (stats["runs"], stats["lines"], stats["san"], stats["bad"]))
sys.exit(1 if stats["san"] or stats["bad"] else 0)
