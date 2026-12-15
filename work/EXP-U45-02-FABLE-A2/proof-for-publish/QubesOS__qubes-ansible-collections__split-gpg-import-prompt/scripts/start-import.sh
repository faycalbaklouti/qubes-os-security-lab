set -u
name=$1
script=$2
date '+%Y-%m-%d %H:%M:%S' > "/root/proof/mark-$name"
echo "vault state before the import: $(qvm-ls --raw-data --fields STATE vault-gpg)"
setsid nohup timeout 600 qvm-run -p personal "bash -l ~/proof/$script" > "/root/proof/logs/import-$name.out" 2>&1 < /dev/null &
echo "started import $name ($script) pid=$! at $(date -u +%FT%TZ)"
