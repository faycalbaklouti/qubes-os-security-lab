tmp=$(mktemp)
echo "[step 6 command 1 exit status $?]"
echo "$backup_id!qubes.xml.000!$backup_pass" |\
scrypt dec -P qubes.xml.000.enc "$tmp" && bzip2 -d < "$tmp" | tar -xv
echo "[step 6 exit status $?]"
rm "$tmp"
echo "[step 6 command 3 exit status $?]"
