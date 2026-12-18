#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
qvm-run -q -a --service --dispvm=e2e-tbf-dvm -- qubes.StartApp+janondisttorbrowser &
H=$!
for i in $(seq 90); do D=$(qvm-ls --raw-data --fields name,class,state,template | awk -F'|' '$2=="DispVM" && $3=="Running" && $4=="e2e-tbf-dvm" {print $1; exit}'); [ -n "$D" ] && qvm-run -q -u user --pass-io --no-gui --no-autostart $D 'pgrep -f "firefox.real --allow-remote"' >/dev/null 2>&1 && break; sleep 1; done
echo "disp=$D"; sleep 15
qvm-run -u user -p --no-gui --no-autostart $D 'bash -s' <<'EOF'
P=$(pgrep -f 'firefox.real --allow-remote' | head -1); echo "pid=$P"
kill -USR1 $P; sleep 6; kill -USR2 $P; sleep 6
F=$(find /home/user -name 'profile_*_'$P'.json' 2>/dev/null | head -1); echo "file=$F"; ls -la "$F" 2>&1
python3 - "$F" <<'PY'
import json, sys
p = json.load(open(sys.argv[1]))
threads = p.get("threads", [])
print("threads:", len(threads), "libs:", len(p.get("libs", [])))
for t in threads:
    if t.get("name") in ("GeckoMain",) or t.get("isMainThread"):
        s = t.get("samples", {})
        n = s.get("length") if isinstance(s, dict) else None
        print("main thread:", t.get("name"), "pid", t.get("pid"), "tid", t.get("tid"), "samples", n)
        break
print([l.get("name") for l in p.get("libs", [])][:8])
PY

EOF
qvm-kill $D; kill $H 2>/dev/null; wait
