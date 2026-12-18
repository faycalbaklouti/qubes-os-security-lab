#!/usr/bin/python3
"""Offline checks of capture-kit/tb-freeze-capture.sh against a stand-in browser.

The stand-in is a small program named firefox.real that reacts to SIGUSR1 and
SIGUSR2 the way Tor Browser's profiler does: after SIGUSR2 it writes a Gecko
profile to ~/.tb/tor-browser/Browser/Downloads/profile_0_<pid>.json (once,
twice, slowly, with a pause, partly, late or never). Each case runs the real
kit with a fresh HOME, which also holds small omni.ja archives standing in for
the browser's own files, and checks its exit code, its messages, the report,
the exact signals and writes the stand-in saw, and what is left in Downloads.
The fixture includes the private strings of the review cases, libraries from
unexpected folders, and threads with private, multi-line and invalid UTF-8
names. Three cases stop the kit exactly while it signals the browser or reads
the clock, through kill and read functions given to bash with BASH_ENV. A last
case runs tbf_symbolize.py on valid, malformed and path-like names, against a
real debug file and a broken one.

The stand-in and the kit run under an unused user ID with a clean environment,
so the kit's pgrep can't see any other browser on the machine; that needs root.

usage: kit_test.py [KIT]   (default: ../capture-kit/tb-freeze-capture.sh)
"""
import contextlib
import io
import json
import os
import shutil
import signal
import subprocess
import sys
import tempfile
import time
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
KIT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "capture-kit", "tb-freeze-capture.sh"))
UID = int(os.environ.get("KIT_TEST_UID", "61234"))

STANDIN = r'''#!/usr/bin/python3
import os, signal, sys, threading, time
mode = sys.argv[sys.argv.index("--mode") + 1]
home = os.environ["HOME"]
downloads = os.path.join(home, ".tb/tor-browser/Browser/Downloads")
out = os.path.join(downloads, "profile_0_%d.json" % os.getpid())
data = open(os.path.join(home, "profile.json")).read()
log = open(os.environ["STANDIN_LOG"], "a", buffering=1)
saved = threading.Event()


def write(text, chunks=1, pause=0.0, stop_after=None):
    with open(out, "w") as f:
        step = -(-len(text) // chunks)
        for n, i in enumerate(range(0, len(text), step)):
            if n == stop_after:
                return
            f.write(text[i:i + step])
            f.flush()
            time.sleep(pause)
    log.write("written %.1f\n" % time.time())


def usr1(*_):
    log.write("usr1 %.1f\n" % time.time())
    if mode == "exits":
        threading.Timer(2, os._exit, (0,)).start()


def usr2(*_):
    log.write("usr2 %.1f\n" % time.time())
    saved.set()


def churn():
    while True:
        threading.Thread(target=time.sleep, args=(0.001,)).start()
        time.sleep(0.0005)


def syscalls():
    while True:
        os.stat("/")


def named(name):
    with open("/proc/self/task/%d/comm" % threading.get_native_id(), "wb") as f:
        f.write(name)
    while True:
        end = time.time() + 0.05
        while time.time() < end:
            pass
        time.sleep(0.05)


signal.signal(signal.SIGUSR1, usr1)
signal.signal(signal.SIGUSR2, usr2)
if mode == "churn":
    threading.Thread(target=churn, daemon=True).start()
if mode == "systime":
    threading.Thread(target=syscalls, daemon=True).start()
if mode == "names":
    for n in (b"PrivateClinic", b"Private\nClinic", b"Clinic\xc3", b"FSBroker1234"):
        threading.Thread(target=named, args=(n,), daemon=True).start()
log.write("ready %.1f\n" % time.time())
while not saved.is_set():
    if mode != "spin":
        time.sleep(0.05)
if mode == "twice":
    write(data)
    time.sleep(12)
    write(data)
elif mode == "twice-late":
    write(data)
    time.sleep(19.5)
    write(data)
elif mode == "slow":
    write(data, chunks=6, pause=0.7)
elif mode == "paused":
    write(data, chunks=2, pause=2.5)
elif mode == "partial":
    write(data, chunks=2, stop_after=1)
elif mode == "late":
    time.sleep(4)
    write(data)
elif mode == "lock":
    write(data)
    os.chmod(downloads, 0o555)
elif mode != "none":
    write(data)
time.sleep(3600)
'''

KILL_STUB = r'''kill() {
  builtin kill "$@"
  local rc=$?
  case " $* " in
    *" -$KIT_TEST_TERM_ON "*)
      if [ "${KIT_TEST_AT:-}" = clock ]; then KIT_TEST_ARMED=1; else builtin kill -TERM $$; fi ;;
  esac
  return $rc
}
read() {
  if [ -n "${KIT_TEST_ARMED:-}" ] && [ "$*" = "-r u _" ]; then
    KIT_TEST_ARMED=
    builtin kill -INT -- -$$
  fi
  builtin read "$@"
}
'''

OMNI = {"omni.ja": ["modules/", "modules/sessionstore/SessionHistory.sys.mjs", "modules/a.js", "modules/Foo.sys.mjs"],
        "browser/omni.ja": ["chrome/browser/content/", "modules/sessionstore/SessionStore.sys.mjs",
                            "modules/sessionstore/SessionSaver.sys.mjs", "chrome/browser/content/browser/browser.js",
                            "chrome/browser/content/browser/a.js", "chrome/browser/content/browser/b.js"]}
IP = ".".join(str(n) for n in (192, 168, 1, 42))
KEPT = [
    ("0x7f0000001234", "libxul.so+0x1234"),
    ("0x7F1000000ABC", "libc.so.6+0xabc"),
    ("0x7f2000000010", "libnonzero.so+0x1010"),
    ("0x5555deadbeef", "?"),
    ("js::RunScript", "js::RunScript"),
    ("PollWrapper", "PollWrapper"),
    ("XPCWrappedJS method call", "XPCWrappedJS method call"),
    ("PContent::Msg_FlushFOGData", "PContent::Msg_FlushFOGData"),
    ("collectCommon (resource://gre/modules/sessionstore/SessionHistory.sys.mjs:72:16)[19]",
     "js:SessionHistory.sys.mjs:72:16"),
    ("updateSessionStoreFromTablistener (resource:///modules/sessionstore/SessionStore.sys.mjs:1896:36)[16]",
     "js:SessionStore.sys.mjs:1896:36"),
    ("resource:///modules/sessionstore/SessionSaver.sys.mjs[3]", "js:SessionSaver.sys.mjs"),
    ("[System Principal]:1:10[19]", "js:[System Principal]:1:10"),
    ("ArrayForEach (self-hosted:123:4)[2]", "js:self-hosted:123:4"),
    ("get foo (chrome://browser/content/browser.js?query=hidden#frag:12:5)[7]", "js:browser.js"),
    ("chrome://browser/content/a.js?port=example:4567", "js:a.js"),
    ("chrome://browser/content/b.js#hiddenfrag:12:3[4]", "js:b.js"),
    ("chrome://browser/content/b.js?x= (resource://gre/a.js:4567)", "js:a.js"),
    ("chrome://browser/content/a.js?x= (resource://gre/PrivateClinic/browser.js:4567)", "js:browser.js"),
    ("resource://gre/PrivateClinic/modules/Foo.sys.mjs:12:3", "js:Foo.sys.mjs:12:3"),
    ("secret.onion (self-hosted:1:2)", "js:self-hosted:1:2"),
    ("/home/alice (resource://gre/a.js:1:2)", "js:a.js:1:2"),
]
REDACT = [
    "HTTPS://UPPERCASE.ONION/secret-path",
    "HTTP://UPPERCASE.EXAMPLE.COM/secret",
    "FILE:///home/alice/secret-docs/plan.html",
    "DATA:text/plain,UPPERCASE_SECRET",
    "file:///home/alice/My Secret Folder/tax-2026.pdf",
    "data:text/html,<h1>Secret Token XYZ</h1>",
    "https://en.wikipedia.org/wiki/Secret_(disambiguation)/leaked_tail",
    "file:/home/alice/single-slash-secret.html",
    "about:reader?url=https%3A%2F%2Fsecret.onion%2Fprivate-article",
    "about:neterror?e=dnsNotFound&u=https%3A//secret.onion/foo",
    "foo_https://secret.onion/underscored",
    "/home/alice/private-repo/script.js:99:1",
    "DocumentLoad - My Private Medical Records - Secret Clinic",
    "connect_to my-laptop-hostname.local " + IP,
    "secretFunctionName (https://secret.onion/app.js:1:2)[5]",
    "handler (moz-extension://0d1e2f-uuid/background.js:3:4)[6]",
    "https://secret.onion/inline.js:7:8[9]",
    "nsDocShell::LoadURI https://secret.onion/page",
    "PresShell::Paint secretword",
    "0xZZsecret",
    "javascript:alert('secret')",
    "blob:https://secret.onion/1234-uuid",
    "chrome://browser/content/a secret.js:1:2",
    "moz-src:///browser/secretmodule/Module.sys.mjs:1:2",
    "resource://gre/modules/a.js line 5 > eval:1:2",
    "Caf\u00e9 secret",
    "na\u00efve::secret",
    "PrivateClinic",
    "GetServiceByContractID @mozilla.org/secret-service;1",
    "nsIPrivateService.secretMethod",
    "nsThread::~nsThread",
    "",
    "Secret Title (chrome://fake.js:1:2)",
    "chrome://browser/content/a.js?x= (resource://gre/PrivateClinic:4567)",
    "secret\nword",
    "resource:///modules/",
    "0x7f3000000010",
]
TOKENS = ["secret", "alice", "onion", "hostname", "medical", "clinic", "tax-2026", "wikipedia",
          "disambiguation", "leaked", "uppercase", "token", "xyz", "private", "underscored",
          "moz-extension", "moz-src", "uuid", "example", "neterror", "reader", "query", "hidden",
          "frag", "port=", "4567", IP, "my-laptop", "/home", "file:", "http", "data:", "about:",
          "javascript", "blob:", "caf", "eval", "contentprocess", "nsthread", "title", "fake", "word"]


def profile(home, samples=True):
    strings = []
    frames, stacks = [], []

    def stack(chain):
        prefix = None
        for s in chain:
            if s not in strings:
                strings.append(s)
            frames.append([strings.index(s)])
            stacks.append([prefix, len(frames) - 1])
            prefix = len(stacks) - 1
        return prefix

    kept = stack(["(root)"] + [f for f, _ in KEPT])
    redact = stack(["(root)"] + REDACT)
    idle = stack(["(root)", "XREMain::XRE_main", "PollWrapper", "0x7f1000000abc"])
    data = [[kept, i] for i in range(400)] + [[redact, i] for i in range(300)] + [[idle, i] for i in range(100)]
    main = {"name": "GeckoMain", "processType": "default",
            "samples": {"schema": {"stack": 0, "time": 1}, "data": data if samples else []},
            "stackTable": {"schema": {"prefix": 0, "frame": 1}, "data": stacks},
            "frameTable": {"schema": {"location": 0}, "data": frames},
            "stringTable": strings}
    content = {"name": "GeckoMain", "processType": "tab",
               "samples": {"schema": {"stack": 0, "time": 1}, "data": [[0, 0]]},
               "stackTable": {"schema": {"prefix": 0, "frame": 1}, "data": [[None, 0]]},
               "frameTable": {"schema": {"location": 0}, "data": [[0]]},
               "stringTable": ["contentprocess-secret"]}
    browser = os.path.join(home, ".tb", "tor-browser", "Browser")
    lib = lambda lo, name, path, bid, off=0: {"start": lo, "end": lo + 0x1000000, "offset": off, "debugName": name,
                                              "path": path, "breakpadId": bid}
    libs = [lib(0x7f0000000000, "libxul.so", browser + "/libxul.so", "AAAA0"),
            lib(0x7f1000000000, "libc.so.6", "/lib/x86_64-linux-gnu/libc.so.6", "BBBB0"),
            lib(0x7f2000000000, "libnonzero.so", browser + "/libnonzero.so", "CCCC0", 0x1000),
            lib(0x7f3000000000, "libprivateclinic.so", "/home/alice/lib/libprivateclinic.so", "DDDD0"),
            lib(0x7f4000000000, "libxul-PrivateClinic.so", "/tmp/libxul-PrivateClinic.so", "EEEE0"),
            lib(0x7f5000000000, "libgtk-3.so.0", "/usr/lib/x86_64-linux-gnu/libgtk-3.so.0", "Secret-Id")]
    return json.dumps({"meta": {"version": 31}, "libs": libs, "threads": [content, main]})


def busiest_lines(report):
    return report.split("still running after those 5 s")[1].splitlines()[1:6]


def check_report(report):
    problems = []
    low = report.lower()
    for token in TOKENS:
        if token.lower() in low:
            problems.append("leaked %r" % token)
    lines = [line.strip() for line in report.splitlines()]
    for raw, want in KEPT:
        if want not in lines:
            problems.append("missing %r (from %r)" % (want, raw))
    if lines.count("<redacted>") != len(REDACT):
        problems.append("%d <redacted> lines, expected %d" % (lines.count("<redacted>"), len(REDACT)))
    if "main-thread samples: 800" not in lines:
        problems.append("sample count missing")
    for want in ("libxul.so AAAA0", "libc.so.6 BBBB0", "libgtk-3.so.0 ?"):
        if want not in lines:
            problems.append("library line %r missing" % want)
    return problems


def wait_for(path, word, count=1, timeout=120):
    end = time.time() + timeout
    while time.time() < end:
        if os.path.exists(path) and open(path).read().split().count(word) >= count:
            return True
        time.sleep(0.1)
    return False


def run(name, mode, events, interrupt=None, term_on=None, at=None, decoy=False, expect_rc=0, expect_err=None,
        setup=None, samples=True):
    root = tempfile.mkdtemp(prefix="kit-%s-" % name, dir="/tmp")
    os.chmod(root, 0o755)
    home, tmp = os.path.join(root, "home"), os.path.join(root, "tmp")
    tb = os.path.join(home, ".tb", "tor-browser", "Browser")
    downloads = os.path.join(tb, "Downloads")
    os.makedirs(downloads)
    os.makedirs(os.path.join(tb, "browser"))
    os.makedirs(tmp)
    for ja, entries in OMNI.items():
        with zipfile.ZipFile(os.path.join(tb, ja), "w") as z:
            for e in entries:
                z.writestr(e, "" if e.endswith("/") else "// stand-in\n")
    with open(os.path.join(tb, "tbb_version.json"), "w") as f:
        f.write('{"version":"16.0.4","architecture":"linux-x86_64","channel":"release"}\n')
    with open(os.path.join(tb, "application.ini"), "w") as f:
        f.write("[App]\nVersion=153.9.0\nBuildID=20261207140000\n")
    with open(os.path.join(home, "profile.json"), "w") as f:
        f.write(profile(home, samples))
    report_path = os.path.join(home, "tb-freeze-report.txt")
    earlier = "earlier report\n"
    if expect_rc and setup != "report-is-directory":
        with open(report_path, "w") as f:
            f.write(earlier)
    standin = os.path.join(root, "bin", "firefox.real")
    os.makedirs(os.path.dirname(standin))
    with open(standin, "w") as f:
        f.write(STANDIN)
    os.chmod(standin, 0o755)
    if setup == "report-is-directory":
        os.makedirs(os.path.join(report_path, "kept"))
    stub = os.path.join(root, "kill-stub.sh")
    with open(stub, "w") as f:
        f.write(KILL_STUB)
    for d, dirs, files in os.walk(root):
        for n in [d] + [os.path.join(d, x) for x in dirs + files]:
            os.chown(n, UID, UID)
    if setup == "home-not-writable":
        os.chmod(home, 0o555)
    if setup == "downloads-not-accessible":
        os.chmod(downloads, 0o000)
    log_path = os.path.join(root, "standin.log")
    env = {"PATH": "/usr/local/bin:/usr/bin:/bin", "LANG": "C.UTF-8", "HOME": home, "TMPDIR": tmp,
           "STANDIN_LOG": log_path}
    kit_env = dict(env, BASH_ENV=stub, KIT_TEST_TERM_ON=term_on, KIT_TEST_AT=at or "") if term_on else env
    procs = []
    problems = []
    out = err = ""
    rc, took, seen, shown = None, 0.0, [], ""
    try:
        if decoy:
            procs.append(subprocess.Popen(["bash", "-c", 'exec -a "decoy firefox.real --allow-remote" sleep 600'],
                                          user=UID, group=UID, extra_groups=[], env=env))
        browser = subprocess.Popen([standin, "--allow-remote", "--mode", mode], user=UID, group=UID, extra_groups=[], env=env)
        procs.append(browser)
        if not wait_for(log_path, "ready", timeout=30):
            problems.append("stand-in did not start")
        start = time.time()
        kit = subprocess.Popen(["bash", KIT], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
                               start_new_session=True, user=UID, group=UID, extra_groups=[], env=kit_env)
        procs.append(kit)
        if interrupt:
            if wait_for(log_path, "usr1" if interrupt == "capture" else "usr2", timeout=60):
                os.killpg(kit.pid, signal.SIGINT)
            else:
                problems.append("signal to interrupt after never came")
        out, err = kit.communicate(timeout=300)
        rc = kit.returncode
        took = time.time() - start
        left_at_exit = sorted(os.listdir(downloads))
        if not wait_for(log_path, "written", events.count("written"), timeout=30):
            problems.append("expected %d writes" % events.count("written"))
        left_later = sorted(os.listdir(downloads))
        seen = [e for e in open(log_path).read().split() if not e[0].isdigit() and e != "ready"]
        if seen != events:
            problems.append("signals and writes %s, expected %s" % (seen, events))
        if rc != expect_rc:
            problems.append("exit %d, expected %d" % (rc, expect_rc))
        if ("written:" in out) != (expect_rc == 0):
            problems.append("'written:' %s" % ("missing" if expect_rc == 0 else "printed"))
        if expect_err and expect_err not in err:
            problems.append("stderr lacks %r" % expect_err)
        if "unbound variable" in err or "Traceback" in err:
            problems.append("stderr: %r" % err[-300:])
        if setup == "profile-undeletable":
            if not left_later:
                problems.append("stand-in profile missing, the case did not run")
        elif left_at_exit or left_later:
            problems.append("left in Downloads: %s / %s" % (left_at_exit, left_later))
        leftovers = [n for n in os.listdir(home) if n.startswith(".tb-freeze.")] + os.listdir(tmp)
        if leftovers:
            problems.append("left in HOME or TMPDIR: %s" % leftovers)
        if setup == "report-is-directory":
            if not os.path.isdir(os.path.join(report_path, "kept")):
                problems.append("report directory changed")
        elif expect_rc:
            if not os.path.exists(report_path) or open(report_path).read() != earlier:
                problems.append("earlier report not kept byte for byte")
        else:
            report = open(report_path).read() if os.path.exists(report_path) else ""
            if not samples:
                if "main-thread samples: 0 (no main-thread stacks were recorded)" not in report:
                    problems.append("missing the no-stacks line")
            else:
                problems += check_report(report)
            busiest = busiest_lines(report)[0].split()
            if mode == "spin" and (busiest[0] != str(browser.pid) or float(busiest[2]) < 4):
                problems.append("spinning main thread not first: %s" % busiest)
            if mode == "systime" and (busiest[0] == str(browser.pid) or float(busiest[3]) <= float(busiest[2])):
                problems.append("system-call thread not first by user+system time: %s" % busiest)
            if mode == "names":
                names = [l.split(None, 4)[-1] for l in busiest_lines(report)]
                if names.count("<redacted>") != 3 or "FSBroker1234" not in names:
                    problems.append("thread names %s, expected 3 <redacted> and FSBroker1234" % names)
            if decoy and procs[0].poll() is not None:
                problems.append("decoy was signalled (exit %s)" % procs[0].returncode)
            if name == "frozen-once":
                shown = report
    except Exception as e:
        problems.append("harness error: %r" % e)
    finally:
        for p in procs:
            if p.poll() is None:
                p.kill()
            p.wait()
        for d in (home, downloads):
            if os.path.exists(d):
                os.chmod(d, 0o755)
        shutil.rmtree(root)
    print("%-6s %-28s exit=%-4s %5.1fs  %s" % ("PASS" if not problems else "FAIL", name, rc, took, " ".join(seen)))
    for p in problems:
        print("       " + p)
    if err.strip():
        print("       stderr: " + " | ".join(err.strip().splitlines()))
    if shown:
        print("       report of this case:")
        for line in shown.splitlines():
            print("         " + line)
    return not problems


def symbolizer():
    sys.path.insert(0, os.path.join(HERE, "..", "capture-kit"))
    import tbf_symbolize
    problems = []
    root = tempfile.mkdtemp(prefix="kit-symbolizer-", dir="/tmp")
    debug = os.path.join(root, "debug")
    os.makedirs(os.path.join(debug, "libdir.so"))
    with open(os.path.join(debug, "libbroken.so"), "w") as f:
        f.write("not an ELF file\n")
    with open(os.path.join(root, "demo.c"), "w") as f:
        f.write("int tbf_demo_function(int x) { return x * 3 + 1; }\n")
    lib = os.path.join(debug, "libdemo++.so.1")
    gcc = shutil.which("gcc")
    real = bool(gcc) and subprocess.run([gcc, "-g", "-O0", "-shared", "-fPIC", "-o", lib,
                                         os.path.join(root, "demo.c")]).returncode == 0
    if gcc and not real:
        problems.append("gcc could not build the debug library")
    off = 0x1001
    if real:
        nm = subprocess.run(["nm", lib], capture_output=True, text=True).stdout
        off = int(next(l.split()[0] for l in nm.splitlines() if l.endswith(" tbf_demo_function")), 16) + 1
    lines = ["stack: 9 samples", "  libdemo++.so.1+0x%x" % off, "  libbroken.so+0x10", "  libdir.so+0x10",
             "  .+0xabc", "  ..+0xabc", "  folder/libdemo++.so.1+0x%x" % off, "  libdemo++.so.1+0xZZ", "  <redacted>"]
    report = os.path.join(root, "report.txt")
    with open(report, "w") as f:
        f.write("\n".join(lines) + "\n")
    raw = os.path.join(root, "profile.json")
    names = ["libdemo++.so.1", "..", "libbroken.so", "/etc/passwd"]
    libs = [{"start": 0x10000 * (i + 1), "end": 0x10000 * (i + 2), "debugName": n} for i, n in enumerate(names)]
    addrs = ["0x%x" % (0x10000 + off)] + ["0x%x" % (0x10000 * (i + 1) + 0x10) for i in range(1, len(names))]
    strings = addrs + ["(root)"]
    frames = [[i] for i in range(len(strings))]
    stack_rows, prefix = [], None
    for i in reversed(range(len(strings))):
        stack_rows.append([prefix, i])
        prefix = len(stack_rows) - 1
    with open(raw, "w") as f:
        json.dump({"libs": libs, "threads": [{"name": "GeckoMain", "processType": "default",
                   "samples": {"schema": {"stack": 0}, "data": [[prefix]]},
                   "stackTable": {"schema": {"prefix": 0, "frame": 1}, "data": stack_rows},
                   "frameTable": {"schema": {"location": 0}, "data": frames}, "stringTable": strings}]}, f)
    try:
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf):
            tbf_symbolize.symbolize_report(report, debug)
        got = buf.getvalue().splitlines()
        if got[2:] != lines[2:]:
            problems.append("report mode changed lines it can't resolve: %s" % got[2:])
        if real and not got[1].startswith("  tbf_demo_function ("):
            problems.append("report mode didn't resolve the real debug file: %r" % got[1])
        buf = io.StringIO()
        sys.argv[1:] = [raw, debug]
        with contextlib.redirect_stdout(buf):
            tbf_symbolize.main()
        text = buf.getvalue()
        for want in ["..+0x10", "libbroken.so+0x10", "/etc/passwd+0x10"]:
            if want not in text:
                problems.append("raw mode lacks %r" % want)
        if real and "tbf_demo_function (" not in text:
            problems.append("raw mode didn't resolve the real debug file")
    except Exception as e:
        problems.append("symbolizer error: %r" % e)
    finally:
        shutil.rmtree(root)
    print("%-6s %-28s %s" % ("PASS" if not problems else "FAIL", "symbolizer-names-and-output",
                             "real debug file checked" if real else
                             "gcc failed" if gcc else "gcc missing: real resolution not checked"))
    for p in problems:
        print("       " + p)
    return not problems


def main():
    if os.geteuid() != 0:
        sys.exit("run as root: the kit runs under the unused user ID %d so that pgrep sees only the stand-in" % UID)
    busy = subprocess.run(["pgrep", "-u", str(UID)], capture_output=True)
    if busy.returncode != 1:
        sys.exit("user ID %d has processes or pgrep failed (exit %d); set KIT_TEST_UID to an unused one"
                 % (UID, busy.returncode))
    print("kit: %s" % os.path.relpath(KIT, HERE))
    saved, twice, none = ["usr1", "usr2", "written"], ["usr1", "usr2", "written", "written"], ["usr1", "usr2"]
    cases = [
        ("frozen-once", "once", saved, {}),
        ("responsive-writes-twice", "twice", twice, {}),
        ("second-write-near-deadline", "twice-late", twice, {}),
        ("slow-write", "slow", saved, {}),
        ("write-paused-2.5s", "paused", saved, {}),
        ("spinning-main-thread", "spin", saved, {}),
        ("system-call-thread", "systime", saved, {}),
        ("threads-come-and-go", "churn", saved, {}),
        ("decoy-process-first", "once", saved, {"decoy": True}),
        ("odd-thread-names", "names", saved, {}),
        ("no-main-thread-samples", "once", saved, {"samples": False, "expect_err": "no main-thread stacks"}),
        ("profile-never-complete", "partial", none, {"expect_rc": 1, "expect_err": "no complete profile"}),
        ("no-profile-written", "none", none, {"expect_rc": 1, "expect_err": "no complete profile"}),
        ("browser-exits", "exits", ["usr1"], {"expect_rc": 1, "expect_err": "exited during the capture"}),
        ("report-path-is-a-directory", "once", saved, {"setup": "report-is-directory", "expect_rc": 1,
                                                        "expect_err": "cannot write"}),
        ("home-not-writable", "once", [], {"setup": "home-not-writable", "expect_rc": 1,
                                           "expect_err": "cannot create a temporary folder"}),
        ("downloads-not-accessible", "once", [], {"setup": "downloads-not-accessible", "expect_rc": 1,
                                                  "expect_err": "cannot delete an old"}),
        ("profile-undeletable", "lock", saved, {"setup": "profile-undeletable", "expect_rc": 1,
                                                "expect_err": "could not delete"}),
        ("ctrl-c-during-capture", "once", saved, {"interrupt": "capture", "expect_rc": 130}),
        ("ctrl-c-before-late-write", "late", saved, {"interrupt": "save", "expect_rc": 130}),
        ("term-while-starting", "once", saved, {"term_on": "USR1", "expect_rc": 143}),
        ("term-while-saving", "once", saved, {"term_on": "USR2", "expect_rc": 143}),
        ("int-to-group-at-clock-read", "once", saved, {"term_on": "USR2", "at": "clock", "expect_rc": 130}),
    ]
    ok = [run(name, mode, events, **kw) for name, mode, events, kw in cases] + [symbolizer()]
    print("%d of %d cases passed" % (sum(ok), len(ok)))
    sys.exit(0 if all(ok) else 1)


if __name__ == "__main__":
    main()
