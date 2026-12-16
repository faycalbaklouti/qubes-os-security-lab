echo "$backup_id!qubes.xml.000!$backup_pass" |\
scrypt dec -P qubes.xml.000.enc qubes.xml.000 && \
gzip -d < qubes.xml.000 | tar -xv
echo "[step 6 exit status $?]"
