# sourced helper for sec-track-b-9963 (v2 run)
W=/root/e2e/sec-track-b-9963
L=$W/logs-v2
mkdir -p $L
run() {
  echo "### $(date -u +%FT%TZ) \$ $*"
  "$@" 2>&1
  local rc=$?
  echo "### exit=$rc"
  echo
  return 0
}
jsince() {
  echo "### \$ journalctl -u qubesd --since '$1' --no-pager -o short-iso | grep -v pam_unix"
  journalctl -u qubesd --since "$1" --no-pager -o short-iso 2>&1 | grep -v pam_unix
  echo "### KeyError count: $(journalctl -u qubesd --since "$1" --no-pager | grep -c KeyError)"
  echo
}
ids() {
  echo "### identity $(date -u +%FT%TZ)"
  run hostname
  run cat /proc/sys/kernel/random/boot_id
  run rpm -q qubes-core-dom0 qubes-core-admin-client xen
  run cat /sys/kernel/mm/ksm/run
}
# admin.vm.CreateDisposable called directly (what qvm-run --dispvm uses
# before starting the disposable); prints the new disposable's tags, then
# removes it
create_disposable_tags() {
  echo "### $(date -u +%FT%TZ) \$ python3: app.qubesd_call('$1', 'admin.vm.CreateDisposable')"
  python3 - "$1" <<'PY2' 2>&1
import sys
import qubesadmin
app = qubesadmin.Qubes()
try:
    name = app.qubesd_call(sys.argv[1], "admin.vm.CreateDisposable")
except Exception as e:  # show what the caller gets
    print("CreateDisposable failed: %s: %s" % (type(e).__name__, e))
    sys.exit(1)
name = name.decode()
print("created", name)
print("tags:", " ".join(sorted(app.domains[name].tags)))
del app.domains[name]
print("removed", name)
PY2
  echo "### exit=$?"
  echo
}
