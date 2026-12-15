. "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/conf.sh"
TARGET=${PFX}work
RESTORED=disp-mgmt-$TARGET
PLAIN=${PFX}personal
OTHER=${PFX}vault
STORE=${PFX}store
RTPL=${PFX}tpl-restore
RDVM=${PFX}restore-dvm
SP1=${PFX}accounting-archive-25a
SP2=${PFX}accounting-archive-25b
MARK=/tmp/root_proof
STOCK=$L/rpms/stock/qubes-mgmt-salt-admin-tools-4.2.4-1.fc41.noarch.rpm

hdr() {
  echo "# host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
}

pkgs() {
  rpm -q qubes-mgmt-salt qubes-mgmt-salt-admin-tools qubes-core-admin-client qubes-core-dom0 qubes-core-qrexec-dom0 salt
  sha256sum /usr/lib/python3*/site-packages/qubessalt/__init__.py
}

run_cmd() { echo "\$ $1"; bash -c "$1" 2>&1; echo "[exit $?]"; }

now() { date '+%Y-%m-%d %H:%M:%S'; }

qubesd_log_since() { journalctl -u qubesd --since "$1" --no-pager -o cat; }

ls_mgmt="qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-$PFX'"
policy="cat /run/qubes/policy.d/30-qubesctl-salt.policy /etc/qubes/policy.d/30-qubesctl-salt.policy"

step() {
  local name=$1; shift
  local tag=$(echo "$*" | tr ' ' '-')
  echo "$(date -u +%FT%TZ) start $name $*"
  bash $L/$name.sh "$@" > $L/logs/$name-$tag.log 2>&1 8<&- 9<&-
  echo "$(date -u +%FT%TZ) done  $name $*: $(grep -h -E 'TEST_RESULT|SCRIPT_DONE' $L/logs/$name-$tag.log | tr '\n' ' ')"
}
