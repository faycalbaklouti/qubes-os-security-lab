echo "$backup_id!qubes.xml.000!$backup_pass" |\
scrypt dec -P qubes.xml.000.enc | bzip2 -d | tar -xv
echo "[step 6 exit status $?]"
