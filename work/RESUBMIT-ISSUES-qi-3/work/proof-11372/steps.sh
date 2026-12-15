set -u
SERVER=http://10.0.2.2:18372
r() { printf '$ %s\n' "$1"; eval "$1" < /dev/null; rc=$?; [ $rc -eq 0 ] || printf '[rc=%d]\n' $rc; }
request() { r "qvm-run --dispvm=fw-dvm -p 'qubesdb-read /name; curl -s -m 10 -o /dev/null -w \"HTTP=%{http_code}\\n\" $SERVER/$1'"; }
preloaded() { qvm-features fw-dvm preload-dispvm 2>/dev/null; }
wait_for_preloads() {
  start=$SECONDS
  for i in $(seq 1 120); do
    done_count=0
    for d in $(preloaded); do [ "$(qvm-features "$d" preload-dispvm-completed 2>/dev/null)" = 1 ] && done_count=$((done_count + 1)); done
    if [ "$1" = 0 ]; then [ -z "$(preloaded)" ] && break; else [ "$done_count" -ge "$1" ] && break; fi
    sleep 5
  done
  echo "# waited $((SECONDS - start)) s; preloaded disposables of fw-dvm now: [$(preloaded)]"
}
show_preloaded() {
  for d in $(preloaded); do
    r "qvm-firewall $d list"
    r "qvm-tags $d list"
  done
}
cleanup() {
  qvm-features fw-dvm preload-dispvm-max 0 2>/dev/null
  sleep 5
  for d in $(qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE 2>/dev/null | awk -F'|' '$2 == "DispVM" && $3 == "fw-dvm" {print $1}'); do
    qvm-kill "$d" 2>/dev/null
    qvm-remove -q -f "$d" 2>/dev/null
  done
  qvm-check -q fw-dvm 2>/dev/null && qvm-remove -q -f fw-dvm
}
trap cleanup EXIT
if qvm-check -q fw-dvm 2>/dev/null; then echo "NAME IN USE: fw-dvm"; trap - EXIT; exit 9; fi

echo "# $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
r 'cat /etc/qubes-release'
r 'rpm -q qubes-core-dom0 qubes-core-admin-client'
echo
echo "# A disposable template with the default firewall rule. The five settings are what this virtual test machine needs to start qubes."
r 'qvm-create --class AppVM --template fedora-44-xfce --label red --property template_for_dispvms=True fw-dvm'
r "qvm-prefs fw-dvm guivm ''"
r 'qvm-prefs fw-dvm memory 600'
r 'qvm-prefs fw-dvm maxmem 1000'
r 'qvm-prefs fw-dvm qrexec_timeout 1200'
r "qvm-prefs fw-dvm kernelopts 'swiotlb=2048 xen_scrub_pages=0'"
r 'qvm-prefs fw-dvm netvm'
r 'qvm-firewall fw-dvm list'
echo
echo "# Control: a disposable of fw-dvm reaches the web server while the template allows everything"
request control
echo
echo "# Step 1: keep two preloaded disposables of fw-dvm"
r 'qvm-features fw-dvm preload-dispvm-max 2'
wait_for_preloads 2
r 'qvm-features fw-dvm preload-dispvm'
echo
echo "# Step 2: replace the rules of the template with a single drop rule, and add a tag"
r 'qvm-firewall fw-dvm add drop'
r 'qvm-firewall fw-dvm del --rule-no 0'
r 'qvm-firewall fw-dvm list'
r 'qvm-tags fw-dvm add added-later'
r 'qvm-tags fw-dvm list'
echo
echo "# Step 3: rules and tags of the two preloaded disposables after the change"
r 'qvm-features fw-dvm preload-dispvm'
show_preloaded
echo
echo "# Step 4: three requests, each from a new disposable of fw-dvm"
request req1
request req2
request req3
echo
echo "# Workaround: drop the preloaded disposables and let qubesd make new ones"
r 'qvm-features fw-dvm preload-dispvm-max 0'
wait_for_preloads 0
r 'qvm-features fw-dvm preload-dispvm-max 2'
wait_for_preloads 2
show_preloaded
request after-workaround
echo
echo "# Clean-up"
r 'qvm-features fw-dvm preload-dispvm-max 0'
wait_for_preloads 0
trap - EXIT
cleanup
r "qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE | grep -c 'fw-dvm'"
echo "# $(date -u +%FT%TZ) end"
