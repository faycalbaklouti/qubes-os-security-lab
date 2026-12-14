tmp=$(mktemp)
echo "[step 8 command 1 exit status $?]"
find vm20/ -name 'private.img.*.enc' | sort -V | while read f_enc; do \
f_dec=${f_enc%.enc}; \
echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc "$tmp" && cat "$tmp" || break; \
done | bzip2 -d | tar -xv
echo "[step 8 exit status $?]"
rm "$tmp"
echo "[step 8 command 3 exit status $?]"
