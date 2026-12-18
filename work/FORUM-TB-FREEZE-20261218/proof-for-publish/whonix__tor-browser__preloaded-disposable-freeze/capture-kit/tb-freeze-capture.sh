#!/bin/bash
# Run as "user" in a terminal of the disposable whose Tor Browser is frozen:
#   bash tb-freeze-capture.sh
# It needs no root and no ptrace, and takes about 40 seconds. It watches the
# browser's threads for about 5 seconds. Then Tor Browser's built-in profiler
# records for 10 seconds. The report, ~/tb-freeze-report.txt, lists the
# versions, the main thread's state and context switches, the CPU times of the
# five busiest threads and the most common main-thread stacks. Stack frames
# keep only library offsets, the file names and positions of the browser's own
# JavaScript, and a fixed list of static Gecko labels. Thread names keep only a
# fixed list of names seen in Tor Browser 16.0.4. Everything else becomes
# <redacted>. For 20 seconds after the save request the script deletes every
# copy of the raw profile. Tor Browser can write another copy later if it
# recovers, so power the disposable off afterwards. Never share the raw profile.
set -u
out=~/tb-freeze-report.txt
dir=~/.tb/tor-browser/Browser/Downloads

fail() { echo "tb-freeze-capture: $*; no report written" >&2; exit 1; }
is_browser() {
  local s
  s=$(cat "/proc/$1/stat" 2>/dev/null) || return 1
  s=${s##*) }
  case ${s%% *} in Z | X) return 1 ;; esac
  [ "$(cat "/proc/$1/comm" 2>/dev/null)" = firefox.real ]
}
# Uptime in hundredths of a second, read in this shell: an interrupt can kill
# a subshell before the phase it reports is recorded.
now_cs() {
  local u=
  read -r u _ < /proc/uptime
  u=${u/./}
  now=$((10#${u:-0}))
}

pid=
for p in $(pgrep -u "$(id -u)" -f 'firefox.real --allow-remote'); do
  if is_browser "$p"; then pid=$p; break; fi
done
[ -n "$pid" ] || fail "no Tor Browser parent process found"
prof=$dir/profile_0_$pid.json
work=$(mktemp -d ~/.tb-freeze.XXXXXX) || fail "cannot create a temporary folder in $HOME"
phase=watch
now=0
saved_at=0
deferred=

start() { kill -USR1 "$pid" && phase=recording; }
save() {
  kill -USR2 "$pid" || return 1
  phase=saving
  now_cs
  saved_at=$now
}
# A signal that arrives while Tor Browser is being signalled waits until the
# phase is recorded, so the exit trap knows whether to stop the profiler.
critical() {
  local rc
  trap 'deferred=129' HUP
  trap 'deferred=130' INT
  trap 'deferred=143' TERM
  "$@"
  rc=$?
  trap 'exit 129' HUP
  trap 'exit 130' INT
  trap 'exit 143' TERM
  [ -z "$deferred" ] || exit "$deferred"
  return "$rc"
}
# After the save signal Tor Browser writes the profile from a background
# thread, and once more after collecting its other processes if its main
# thread still runs. So every copy that appears within 20 s is deleted.
remove_profile() {
  local rc=0
  while [ "$phase" = saving ]; do
    now_cs
    [ "$now" -lt $((saved_at + 2000)) ] || break
    rm -f -- "$prof" || rc=1
    sleep 1
  done
  [ "$phase" = saving ] && phase=removed
  rm -f -- "$prof" || rc=1
  return "$rc"
}
cleanup() {
  local rc=$?
  trap '' HUP INT TERM
  if [ "$phase" = recording ] && is_browser "$pid"; then save; fi
  if ! remove_profile || [ -e "$prof" ]; then
    echo "tb-freeze-capture: could not delete $prof; delete it before sharing anything" >&2
    [ "$rc" -ne 0 ] || rc=1
  fi
  rm -rf -- "$work"
  exit "$rc"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

threads() {
  local t s f
  for t in /proc/"$pid"/task/*; do
    s=$(cat "$t/stat" 2>/dev/null) || continue
    read -r -a f <<< "${s##*) }"
    [ "${#f[@]}" -ge 13 ] || continue
    echo "${t##*/} ${f[0]} ${f[11]} ${f[12]}" || return 1
  done
  return 0
}
main_status() {
  local s
  s=$(grep -E '^(State|voluntary_ctxt_switches|nonvoluntary_ctxt_switches):' "/proc/$pid/task/$pid/status" 2>/dev/null)
  [ -z "$s" ] || echo "$s"
}

printf '%s\n' "tor-browser: $(grep -h '"version"' ~/.tb/tor-browser/Browser/tbb_version.json 2>/dev/null)" \
  "$(grep -hE '^(Version|BuildID)=' ~/.tb/tor-browser/Browser/application.ini 2>/dev/null)" \
  "kernel: $(uname -r)  uptime: $(cut -d' ' -f1 /proc/uptime)s  pid: $pid" > "$work/report" || fail "cannot write in $work"
rm -f -- "$prof" || fail "cannot delete an old $prof"
[ ! -e "$prof" ] || fail "cannot delete an old $prof"
threads > "$work/threads-before" || fail "cannot write in $work"
main_status > "$work/main-before" || fail "cannot write in $work"
sleep 5
threads > "$work/threads-after" || fail "cannot write in $work"
main_status > "$work/main-after" || fail "cannot write in $work"
is_browser "$pid" || fail "Tor Browser ($pid) has exited"
critical start || fail "cannot signal Tor Browser ($pid)"
sleep 10
is_browser "$pid" || fail "Tor Browser ($pid) exited during the capture"
critical save || fail "cannot signal Tor Browser ($pid)"
python3 - "$prof" "$work" "$(getconf CLK_TCK)" "$pid" >> "$work/report" <<'PY' || fail "no usable profile"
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
PY
remove_profile || fail "could not delete $prof"
[ ! -e "$prof" ] || fail "could not delete $prof"
mv -fT -- "$work/report" "$out" || fail "cannot write $out"
echo "written: $out"
