#!/bin/bash
# Run as "user" in a terminal of the disposable whose Tor Browser is frozen:
#   bash tb-freeze-capture.sh
# Needs no root and no ptrace. Writes ~/tb-freeze-report.txt with thread states
# and the browser's main-thread stacks as library offsets (no URLs, no page
# content), ready to be symbolized with Tor Project's published debug symbols.
set -u
pid=$(pgrep -u "$(id -u)" -f 'firefox.real --allow-remote' | head -1)
[ -n "$pid" ] || { echo "no Tor Browser parent process found"; exit 1; }
out=~/tb-freeze-report.txt
dir=~/.tb/tor-browser/Browser/Downloads
{
  echo "tor-browser: $(grep -h '"version"' ~/.tb/tor-browser/Browser/tbb_version.json 2>/dev/null)"
  grep -hE '^(Version|BuildID)=' ~/.tb/tor-browser/Browser/application.ini 2>/dev/null
  echo "kernel: $(uname -r)  uptime: $(cut -d' ' -f1 /proc/uptime)s  pid: $pid"
  echo "main thread: $(grep -E '^(State|voluntary_ctxt_switches|nonvoluntary_ctxt_switches)' /proc/$pid/task/$pid/status | tr -s '\t\n' '  ')"
  echo "busiest threads (tid state utime stime name):"
  for t in /proc/$pid/task/*; do
    s=$(cat "$t/stat"); r=${s##*) }
    set -- $r
    echo "  ${t##*/} $1 ${12} ${13} $(cat "$t/comm")"
  done | sort -k3 -n -r | head -5
} > "$out"
rm -f "$dir/profile_0_$pid.json"
kill -USR1 "$pid"; sleep 10; kill -USR2 "$pid"
for i in $(seq 60); do
  [ -s "$dir/profile_0_$pid.json" ] && sleep 2 && break
  sleep 1
done
python3 - "$dir/profile_0_$pid.json" >> "$out" <<'PY'
import collections, json, re, sys
URL = re.compile(r"\b(?!(?:chrome|resource)://)[a-z][a-z0-9+.-]*://[^\s)]*|\b(?:data|blob|javascript):[^\s)]*")
p = json.load(open(sys.argv[1]))
t = next(t for t in p["threads"] if t.get("name") == "GeckoMain" and t.get("processType", "default") == "default")
smp, st, ft, strs = t["samples"], t["stackTable"], t["frameTable"], t["stringTable"]
cs, sp, sf, fl = smp["schema"]["stack"], st["schema"]["prefix"], st["schema"]["frame"], ft["schema"]["location"]
libs = [(l["start"], l["end"], l["debugName"], l.get("breakpadId", "")) for l in p["libs"]]
def where(s):
    if not s.startswith("0x"):
        s = URL.sub("<url>", s)
        return "js:" + s.split(" (")[0][:60] if " (" in s else s[:60]
    a = int(s, 16)
    for lo, hi, name, _ in libs:
        if lo <= a < hi:
            return "%s+0x%x" % (name, a - lo)
    return "?"
counts = collections.Counter(r[cs] for r in smp["data"] if r[cs] is not None)
total = sum(counts.values())
print("main-thread samples: %d" % total)
for idx, n in counts.most_common(5):
    print("stack: %d samples" % n)
    frames = []
    while idx is not None:
        row = st["data"][idx]
        frames.append(where(strs[ft["data"][row[sf]][fl]]))
        idx = row[sp]
    for f in frames[:45]:
        print("  " + f)
print("libraries:")
for lo, hi, name, bid in libs:
    if name.startswith(("libxul", "firefox", "libnspr", "libmozgtk", "libglib", "libgtk", "libgdk", "libX11", "libxcb", "libc.so")):
        print("  %s %s" % (name, bid))
PY
rm -f "$dir/profile_0_$pid.json"
echo "written: $out"
