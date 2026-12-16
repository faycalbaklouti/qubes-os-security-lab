#!/bin/bash
# Pack campaign logs, corpora, coverage reports and tables on build-host-1 for the lane dir (stdout = tar.gz).
set -eu
S=/tmp/u21-assemble
rm -rf "$S"; mkdir -p "$S/campaigns/logs" "$S/campaigns/corpora" "$S/coverage"
cp /srv/audit/qrexec-fuzz/work/camp/logs/*.log "$S/campaigns/logs/"
for d in /srv/audit/qrexec-fuzz/work/camp/corpus/*; do
  tar -C "$(dirname "$d")" -czf "$S/campaigns/corpora/$(basename "$d").tar.gz" "$(basename "$d")"
done
for d in /srv/audit/qrexec-fuzz/work/camp/crashes/*; do ls "$d"; done > "$S/campaigns/crash-artifacts.txt"
tar -C /srv/audit/qrexec-fuzz/work -czf "$S/campaigns/seeds.tar.gz" seeds-clean
cp /srv/audit/qrexec-fuzz/work/tables/campaign-table.md /srv/audit/qrexec-fuzz/work/tables/coverage-table.md "$S/campaigns/"
cp /srv/audit/qrexec-fuzz/work/h/finish.log /srv/audit/qrexec-fuzz/work/h/core12_followup.log "$S/campaigns/"
cp /srv/audit/qrexec-fuzz/work/smoke/h3-smoke.log "$S/campaigns/" 2>/dev/null || true
for d in /srv/audit/qrexec-fuzz/work/cov/*/; do
  n=$(basename "$d"); mkdir -p "$S/coverage/$n"
  cp "$d"/report-files.txt "$d"/report-functions.txt "$d"/summary.json "$d"/run.log "$S/coverage/$n/" 2>/dev/null || true
done
cp /srv/audit/qrexec-fuzz/work/cov/coverage-run.log "$S/coverage/" 2>/dev/null || true
tar -C "$S" -czf - .
rm -rf "$S"
