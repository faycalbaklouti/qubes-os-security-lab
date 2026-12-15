set -u
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
mkdir -p /srv/u25pool
qvm-pool add u25pool file-reflink -o dir_path=/srv/u25pool 2>&1
qvm-pool info u25pool 2>&1
qvm-create --class AppVM --template fedora-44-xfce --label red -P u25pool --prop netvm='' --prop memory=500 --prop maxmem=800 e2e-u25-p2 2>&1
qvm-volume info e2e-u25-p2:private 2>&1 | grep -E 'pool|vid|path'
qvm-start e2e-u25-p2 2>&1
