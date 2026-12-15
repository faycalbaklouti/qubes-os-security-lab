#!/bin/sh
arm=$1
me=$(qubesdb-read /name)
printf 'U37V-LOG-%s from %s\n' "$arm" "$me" | timeout 300 qrexec-client-vm sd-log securedrop.Log
echo "caller=$me arm=$arm sd_log_rc=$?"
