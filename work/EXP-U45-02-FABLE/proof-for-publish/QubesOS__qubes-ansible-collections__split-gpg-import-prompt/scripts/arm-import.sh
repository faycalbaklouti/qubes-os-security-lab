set -u
. /root/proof/scripts/lib.sh
arm=$1
mark=$(date '+%Y-%m-%d %H:%M:%S')
echo "=== ARM $arm import $(ts)"
echo "== personal: the documented import command in a login shell"
start=$(date +%s)
timeout 300 qvm-run -p personal 'bash -l ~/proof/import.sh' < /dev/null
echo "qvm-run rc=$? after $(( $(date +%s) - start )) s"
bash /root/proof/scripts/arm-check.sh "$arm" "$mark"
