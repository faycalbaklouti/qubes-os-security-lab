#!/bin/bash
# Functional checks of the installed qubes-core-dom0 in the R4.4 lab dom0 (as root), one directory per arm: call
# counts of one qubesd start under cProfile; qvm-ls listing; the answers of admin.vm.List, admin.vmclass.List,
# admin.deviceclass.List and admin.pool.ListDrivers; the list of Admin API methods; qubes.xml as qubesd writes it on
# stop (tags sorted, xml-canon.py); a netvm loop refused; one qube started, a command run, the qube shut down;
# tracebacks in the qubesd journal. usage: checks.sh <dir>
set -u
C=$1
D=/root/pqm
mkdir -p "$C"
START=$(date -u +%FT%TZ)
wait_qubesd() { for i in $(seq 240); do qvm-ls --raw-list > /dev/null 2>&1 && return 0; sleep 0.5; done; return 1; }
rpm -q qubes-core-dom0 > "$C/package.txt"
bash "$D/profile-qubesd.sh" check "$C" > /dev/null 2>&1
wait_qubesd
python3 "$D/count-calls.py" "$C/qubesd-check.prof" > "$C/counts.txt"
qvm-ls --raw-data --fields NAME,CLASS,LABEL,TEMPLATE,NETVM > "$C/qvm-ls.txt"
python3 - "$C" <<'PY'
import sys
import qubesadmin
app = qubesadmin.Qubes()
for method in ("admin.vm.List", "admin.vmclass.List", "admin.deviceclass.List", "admin.pool.ListDrivers"):
    with open("{}/{}.txt".format(sys.argv[1], method), "w") as f:
        f.write(app.qubesd_call("dom0", method).decode())
PY
python3 -c 'import qubes.api.admin as a; print("\n".join(sorted(a.QubesAdminAPI.list_all_methods())))' > "$C/admin-methods.txt"
systemctl stop qubesd
python3 "$D/xml-canon.py" /var/lib/qubes/qubes.xml > "$C/qubes-xml-canon.txt"
systemctl start qubesd
wait_qubesd
{ qvm-prefs sys-net netvm sys-firewall; echo "exit=$?"; qvm-prefs sys-net netvm; } > "$C/netvm-loop.txt" 2>&1
{ qvm-start e2e-p855-f1 && qvm-run -p e2e-p855-f1 'echo hello from $(hostname)' && qvm-shutdown --wait e2e-p855-f1; echo "exit=$?"; } > "$C/start-stop.txt" 2>&1
journalctl -u qubesd --since "$START" --no-pager > "$C/qubesd-journal.txt"
echo "tracebacks in the qubesd journal: $(grep -c Traceback "$C/qubesd-journal.txt")" >> "$C/start-stop.txt"
