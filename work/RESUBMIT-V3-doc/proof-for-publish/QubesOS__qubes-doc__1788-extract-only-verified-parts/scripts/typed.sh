backup_pass=$(cat /pass)
backup_id=$(sed -n 's/^backup-id=//p' backup-header)
. "$1"
echo "files left in /tmp: $(ls -A /tmp | wc -l)"
