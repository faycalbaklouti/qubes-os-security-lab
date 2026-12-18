import collections, json, os, re, signal, sys, time, zipfile
signal.signal(signal.SIGINT, signal.SIG_DFL)
prof, work, hz, pid = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4]
browser = os.path.expanduser("~/.tb/tor-browser/Browser")

# Names of the parent process's threads in Tor Browser 16.0.4, digits removed
# (Gecko shortens long names with "~"). Other thread names become <redacted>.
THREAD_NAMES = {
    "AsyncSi~lThread", "AudioIP~allback", "AudioIP~ion RPC", "AudioIP~ver RPC", "Backgro~Pool #", "BgIOThr~Pool #",
    "Cache I/O", "CanvasRenderer", "Compositor", "Cookie", "DOM Worker", "Extensi~dler #", "firefox.real", "FSBroker",
    "gdbus", "glean.dispatche", "glean.mps", "gmain", "GMPThread", "HTML Parser", "ImageBridgeChld", "ImageIO",
    "IndexedDB IO #", "IPC I/O Parent", "IPC Launch", "IPDL Background", "JS Watchdog", "MemoryPoller",
    "Netlink Monitor", "[pango] fontcon", "Permission", "pool-", "pool-spawner", "ProcessHangMon", "QuotaManager IO",
    "RemoteLzyStream", "Renderer", "SandboxReporter", "Socket Thread", "Softwar~cThread", "sqldb:c~lite #",
    "sqldb:e~lite #", "sqldb:p~lite #", "StreamTrans #", "SwComposite", "TaskCon~ller #", "Timer", "URL Classifier",
    "Worker Launcher", "WrGlyph~terizer", "WRRende~ckend#", "WRScene~derLP#", "WRScene~ilder#", "WRWorker#",
    "WRWorkerLP#",
}


def complete_profile(path, tries=60):
    last = None
    for _ in range(tries):
        try:
            st = os.stat(path)
            now = (st.st_size, st.st_mtime_ns)
            if now[0] and now == last:
                with open(path) as f:
                    return json.load(f)
        except FileNotFoundError:
            now = None
        except ValueError:
            pass
        except OSError as e:
            sys.exit("tb-freeze-capture: cannot read %s: %s" % (path, e.strerror))
        last = now
        time.sleep(1)
    sys.exit("tb-freeze-capture: no complete profile within about %d s" % tries)


def threads(name):
    rows = {}
    with open(os.path.join(work, name)) as f:
        for line in f:
            tid, state, utime, stime = line.split()
            rows[tid] = (state, int(utime), int(stime))
    return rows


def thread_name(tid):
    try:
        with open("/proc/%s/task/%s/comm" % (pid, tid), "rb") as f:
            name = f.read().rstrip(b"\n").decode("ascii", "replace")
    except OSError:
        return "(exited)"
    return name if re.sub(r"[0-9]+", "", name) in THREAD_NAMES else "<redacted>"


def status(name):
    with open(os.path.join(work, name)) as f:
        return {k: v.strip() for k, v in (line.split(":", 1) for line in f if ":" in line)}


def change(before, after, key):
    try:
        return "%+d" % (int(after[key]) - int(before[key]))
    except (KeyError, ValueError):
        return "?"


def browser_files():
    names = set()
    for ja in ("omni.ja", "browser/omni.ja"):
        try:
            with zipfile.ZipFile(os.path.join(browser, ja)) as z:
                names.update(n.rsplit("/", 1)[-1] for n in z.namelist() if not n.endswith("/"))
        except (OSError, zipfile.BadZipFile):
            pass
    return names


before, after = status("main-before"), status("main-after")
print("main thread in the first 5 s, before the profiler: %s, then %s; %s voluntary, %s involuntary context switches" % (
    before.get("State", "?"), after.get("State", "?"),
    change(before, after, "voluntary_ctxt_switches"), change(before, after, "nonvoluntary_ctxt_switches")))
t0, t1 = threads("threads-before"), threads("threads-after")
used = []
for tid, (state, ut, st) in t1.items():
    _, ut0, st0 = t0.get(tid, ("", 0, 0))
    if ut < ut0 or st < st0:
        ut0 = st0 = 0
    used.append((ut - ut0 + st - st0, tid, state, (ut - ut0) / hz, (st - st0) / hz))
print("five busiest threads still running after those 5 s (tid, state, user s, system s, name):")
for _, tid, state, user_s, sys_s in sorted(used, reverse=True)[:5]:
    print("  %s %s %.2f %.2f %s" % (tid, state, user_s, sys_s, thread_name(tid)))

p = complete_profile(prof)
main = [t for t in p.get("threads", [])
        if t.get("name") == "GeckoMain" and t.get("processType", "default") == "default"]
if not main:
    sys.exit("tb-freeze-capture: no parent-process main thread in the profile")
t = main[0]
smp, st, ft, strs = t["samples"], t["stackTable"], t["frameTable"], t["stringTable"]
cs, sp, sf, fl = smp["schema"]["stack"], st["schema"]["prefix"], st["schema"]["frame"], ft["schema"]["location"]

# Frame names that may stay in a public report. Native addresses become
# library offsets, for libraries loaded from the system's library folders or
# the browser's own folder. JavaScript keeps only the file name and position,
# and only when the file name is one of the files in the browser's omni.ja
# archives, or for the engine's self-hosted or [System Principal] code; a "?"
# or "#" anywhere in the frame name drops the position. Gecko writes
# JavaScript frames as "name (file:line:column)[source]",
# "file:line:column[source]" or "file[source]". Labels must be on this list
# of static Gecko labels seen in Tor Browser 16.0.4. Every other frame name
# becomes <redacted>.
LABELS = {
    "(root)", "XREMain::XRE_main", "PollWrapper", "js::RunScript", "XPCWrappedJS method call",
    "XPConnect sandbox evaluation", "JSActor receive message", "JSActor message handler",
    "ModuleLoaderBase::EvaluateModule", "nsTimerImpl::Fire", "ChromeUtils::IdleDispatch handler",
    "Minor GC", "profiler_add_marker", "AddMarkerToBuffer", "PSessionStore::Msg_SessionStoreUpdate",
    "PBackground::Msg_GetSessionStorageManagerData", "PProfiler::Msg_Start",
    "PProfiler::Msg_AwaitNextChunkManagerUpdate", "PContent::Msg_FlushFOGData", "PRDD::Msg_FlushFOGData",
    "PSocketProcess::Msg_FlushFOGData", "PUtilityProcess::Msg_FlushFOGData",
}
FILES = browser_files()
ENGINE = ("self-hosted", "[System Principal]")
SYSTEM = ("/lib/", "/lib64/", "/usr/lib/", "/usr/lib64/", browser + "/")
NATIVE = re.compile(r"0x[0-9a-fA-F]+")
LIB_NAME = re.compile(r"[A-Za-z0-9][A-Za-z0-9._+-]*")
JS_NAMED = re.compile(r".* \((.+?):([0-9]+)(?::([0-9]+))?\)(?:\[[0-9]+\])?", re.S)
JS_ANON = re.compile(r"(.+?):([0-9]+)(?::([0-9]+))?(?:\[[0-9]+\])?", re.S)
JS_FILE = re.compile(r"(.*?)(?:\[[0-9]+\])?", re.S)
OWN = re.compile(r"(?:chrome|resource)://[A-Za-z0-9._~/+-]+")


def lib_name(lib):
    path, name = lib.get("path", ""), lib.get("debugName", "")
    known = path.startswith(SYSTEM) or path == name == "linux-vdso.so.1"
    return name if known and LIB_NAME.fullmatch(name) else "<redacted>"


libs = [(l["start"], l["end"], l.get("offset", 0), lib_name(l), l.get("breakpadId", "")) for l in p["libs"]]


def js(s):
    m = JS_NAMED.fullmatch(s) or JS_ANON.fullmatch(s)
    path, line, col = m.groups() if m else (JS_FILE.fullmatch(s).group(1), None, None)
    path = re.split(r"[?#]", path, maxsplit=1)[0]
    name = path if path in ENGINE else path.rsplit("/", 1)[-1]
    if path not in ENGINE and not (OWN.fullmatch(path) and name in FILES):
        return None
    if "?" in s or "#" in s or not line:
        return "js:" + name
    return "js:%s:%s" % (name, line) + (":" + col if col else "")


def frame(s):
    if NATIVE.fullmatch(s):
        a = int(s, 16)
        for lo, hi, off, name, _ in libs:
            if lo <= a < hi:
                return name if name == "<redacted>" else "%s+0x%x" % (name, a - lo + off)
        return "?"
    if s in LABELS:
        return s
    return js(s) or "<redacted>"


counts = collections.Counter(r[cs] for r in smp["data"] if r[cs] is not None)
total = sum(counts.values())
if total:
    print("main-thread samples: %d" % total)
else:
    print("main-thread samples: 0 (no main-thread stacks were recorded)")
    print("tb-freeze-capture: the profile has no main-thread stacks; the report has thread states and CPU times only",
          file=sys.stderr)
for idx, n in counts.most_common(5):
    print("stack: %d samples" % n)
    frames = []
    while idx is not None:
        row = st["data"][idx]
        frames.append(frame(strs[ft["data"][row[sf]][fl]]))
        idx = row[sp]
    for f in frames[:45]:
        print("  " + f)
print("libraries:")
for lo, hi, off, name, bid in libs:
    if name.startswith(("libxul", "firefox", "libnspr", "libmozgtk", "libglib", "libgtk", "libgdk", "libX11", "libxcb", "libc.so")):
        print("  %s %s" % (name, bid if re.fullmatch(r"[0-9A-Fa-f]+", bid) else "?"))
