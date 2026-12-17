#!/bin/bash
# Assemble the publish-ready proof folder: copy logs, scripts and patches, mapping lab names to role names.
set -euo pipefail
L=/srv/lanes/SG-EXP-U48-01/lane
W=/srv/lanes/SG-EXP-U48-01/work
P=$L/proof-for-publish/fwupd__fwupd__qubes-metadata-pkcs7
rm -rf "$P"
mkdir -p "$P/logs" "$P/scripts" "$P/patches"
scrub() {
  sed -e 's#/root/e2e/u48f#/root/scratch#g' \
      -e 's#/root/e2e/#/root/#g' \
      -e 's#e2e-u48f-upd#test-updatevm#g' \
      -e 's#e2e-u48f-tls-ca#test-tls-ca#g' \
      -e 's#e2e-u48f-#test-#g' \
      -e 's#EXP-U48-01-FABLE#metadata-signature-test#g' \
      -e 's#/srv/lanes/SG-EXP-U48-01/work/fwupd#$FWUPD#g' \
      -e 's#/srv/lanes/SG-EXP-U48-01/work#$WORK#g' \
      -e 's#/srv/lanes/SG-EXP-U48-01/lane#$PROOF#g' \
      -e 's#perf3bm#dom0-host#g' \
      -e 's#aws2 side#build host side#g' \
      -e 's#aws2 host#build host#g' \
      "$1" > "$2"
}
scrub "$L/raw/e2e/00-environment.txt" "$P/logs/00-environment.txt"
scrub "$L/raw/e2e/01-build.txt" "$P/logs/01-stand-in-cases.txt"
scrub "$L/raw/e2e/02-updatevm.txt" "$P/logs/02-updatevm.txt"
scrub "$L/raw/e2e/04-installed.txt" "$P/logs/03-installed-files-runs.txt"
scrub "$L/raw/e2e/05-harness.txt" "$P/logs/04-harness.txt"
scrub "$L/raw/e2e/03-harness.txt" "$P/logs/05-harness-without-download-flag.txt"
scrub "$L/raw/e2e/06-exported-p7b.txt" "$P/logs/06-exported-p7b.txt"
scrub "$L/raw/02-unit-tests-three-arms.txt" "$P/logs/07-unit-tests-three-arms.txt"
scrub "$L/raw/00-design-check-jcat-item-id.txt" "$P/logs/08-jcat-tool-item-id-check.txt"
scrub "$L/raw/01-affected-releases.txt" "$P/logs/09-affected-releases.txt"
scrub "$L/raw/04-2_1_X-cherry-pick.txt" "$P/logs/10-2_1_X-cherry-pick.txt"
cp "$W/e2e/check-updatevm-wait.diff" "$P/logs/main-check-updatevm-wait.diff"
sed -i -e 's#/srv/lanes/SG-EXP-U48-01/work/e2e/arms#arms#' "$P/logs/main-check-updatevm-wait.diff"
{ cat "$W/e2e/lvfs/fetched.at"; grep -v fetched.at "$W/e2e/lvfs/SHA256SUMS"; } > "$P/logs/lvfs-genuine-files.sha256"
for f in serve.py vm-case.sh dom0-build.sh harness.py installed.sh run-all.sh run-2.sh; do
  scrub "$L/scripts/e2e/$f" "$P/scripts/$f"
done
for f in prep-arms.sh unit-arms.sh dcheck.sh check-2_1_X.sh; do
  scrub "$L/scripts/$f" "$P/scripts/$f"
done
cp "$L"/patches/*.patch "$P/patches/"
if grep -rn -E 'perf[0-9]bm|e2e-u48f|SG-EXP|EXP-U48|/srv/lanes|/srv/qubes-lab|aws[0-9]' "$P"; then
  echo "LEFTOVER lab identifiers above"
  exit 1
fi
find "$P" -type f | sort
