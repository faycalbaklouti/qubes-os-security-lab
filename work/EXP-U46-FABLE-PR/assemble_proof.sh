#!/bin/bash
# assemble_proof.sh RUN_OUT_DIR: build the publishable proof folder from the
# lab-host run output, the function-level check, the public evidence and the
# patch. Only comment lines of two evidence logs are edited (file names).
set -e
cd "$(dirname "$0")"
RUN=$1
P=proof-for-publish/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks
rm -rf proof-for-publish
mkdir -p $P/function-check $P/openqa-stack/scripts
cp patch/0001-*.patch $P/
cp README.proof.md $P/README.md

cp harness/unpack_check.py harness/table.py $P/function-check/
cp harness/final-run.jsonl $P/function-check/result.jsonl
{
    echo "Function-level check: $(cat harness/final-run.err)"
    echo
    python3 harness/table.py harness/final-run.jsonl
} > $P/function-check/result.md
cp harness/check_after_unzip.py $P/function-check/check-after-unzip.py
cp harness/check-after-unzip.log $P/function-check/check-after-unzip.log

for f in environment.log before-main.log after-fix.log reverted.log checks.log \
        setup.log server-logs-tail.log image.txt; do
    cp $RUN/$f $P/openqa-stack/$f
done
for f in install.sh setup.sh start-api.sh run-cases.sh run-all.sh host-run.sh \
        fake_forge.py mkzip.py; do
    cp e2e/$f $P/openqa-stack/scripts/$f
done

cp plan-evidence/archive_origin.py $P/who-controls-the-archive.py
cp plan-evidence/archive-origin.log $P/who-controls-the-archive.log
cp plan-evidence/openqarun_count.py $P/openqarun-count.py
cp plan-evidence/openqarun-count.log $P/openqarun-count.log
cp plan-evidence/list_links.py $P/real-archives.py
sed '1s|python3 exp/list_links.py artifacts/\*.zip|python3 real-archives.py archives/*.zip|' \
    plan-evidence/real-archives-links.log > $P/real-archives.log
sed -e 's|(real-archives-links.log)|(real-archives.log)|' \
    -e 's|^# Full response headers of the link and of its target, .*|# Full response headers of the link and of its target:|' \
    plan-evidence/production-public-head.log > $P/openqa.qubes-os.org-public-head.log

find $P -type f | sort
echo "--- files changed against their source (comment lines only)"
diff plan-evidence/real-archives-links.log $P/real-archives.log || true
diff plan-evidence/production-public-head.log $P/openqa.qubes-os.org-public-head.log || true
echo "--- scan for internal names"
grep -r -n -I -i -E 'aws[0-9]?\b|e2e[0-9]|perf[0-9]bm|EXP-U|u46|fable-pr|/srv/|lanes|qubes-lab|ip-172|172\.31\.|completion-2026|disp[0-9]{4}|boot_id|/root/|/home/|ubuntu@|hetzner|opencode|\bomo\b' $P || echo "none found"
echo "--- model names outside the Models line"
grep -r -n -I -i -E 'claude|gemini|gpt|opus|fable' $P | grep -v 'Models used:' || echo "none found"
