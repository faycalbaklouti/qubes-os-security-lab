#!/bin/bash
# Usage: publish-copy.sh RAW_FILE OUT_FILE
# Copies a raw lab log for publication: neutral qube and path names, and no lines about other lanes' qubes.
set -u
in=${1:?raw file}; out=${2:?output file}
grep -v -E '(e2e-u(3|4|5)[0-35-9]|e2e_du(3|4|5)[0-35-9]|remote-u[0-9]+|u38v|u52|l1b-|qrx-|j2-pdf|qdb-test|e2e-k1b|RemoteVM|remove_from_disk|api/admin\.py|^Traceback|^\s+\^+$|^\s+await self\.dest)' "$in" |
grep -v -E '^/etc/lvm/(archive|backup)/' |
sed -E \
	-e 's#/root/completion-20261212/EXP-U54-BSD-GUESTS#/root/audit#g' \
	-e 's#/srv/lanes/EXP-U54-BSD-GUESTS/tmp/tmp\.[A-Za-z0-9]+#/tmp/verify#g' \
	-e 's#/srv/lanes/EXP-U54-BSD-GUESTS/work#/work#g' \
	-e 's#e2e-u54-obsd#obsd-test#g' -e 's#e2e-u54-lin#linux-test#g' -e 's#e2e-u54-fw#test-net#g' \
	-e 's#e2e-u54-dl#disp-download#g' -e 's#e2e-u54-upd#test-update#g' -e 's#e2e-u54-onet#obsd-net#g' \
	-e 's#e2e-u54#test#g' \
	-e 's#e2e_du54_ddl#disp_ddownload#g' \
	-e 's#20-e2e-u54\.policy#20-audit-test.policy#g' \
	-e 's#u54-thirdparty#test-thirdparty#g' -e 's#RPM-GPG-KEY-u54-demo#RPM-GPG-KEY-test-demo#g' \
	-e 's#EXP-U54-BSD-GUESTS#audit#g' -e 's#EXP-U54 ##g' -e "s#the lane's test#the audit's tests#g" \
	-e 's#u54t#tree1#g' -e 's#u54n#tree2#g' -e 's#u54-#t-#g' \
	-e 's#ip u54#ip audit#g' -e 's#u54#audit#g' > "$out"
if grep -n -i -E 'u54|EXP-U|/srv/lanes|completion-2026|ip-172-|aws[0-9]|e2e1|e2e-' "$out"; then echo "LEFTOVER in $out" >&2; exit 1; fi
