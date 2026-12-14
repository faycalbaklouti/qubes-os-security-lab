#!/bin/sh
# The changed step 8 verification command alone, run by whichever shell runs this file (bash or dash).
# usage: <shell> verify-cmd.sh DIR   (in a directory holding backup-header; passphrase in /pass)
backup_pass=$(cat /pass)
backup_id=$(sed -n 's/^backup-id=//p' backup-header)
(find $1 -name 'private.img.*.enc' | sort -V | { n=0; while read f_enc; do \
    f_dec=${f_enc%.enc}; \
    echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc > /dev/null || exit 1; \
    n=$((n+1)); \
    done; [ "$n" -gt 0 ]; }) && echo "All parts verified"
echo "[exit status $?]"
