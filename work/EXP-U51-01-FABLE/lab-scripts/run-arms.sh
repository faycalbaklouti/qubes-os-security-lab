#!/bin/bash
# Usage: run-arms.sh RPM...   (in dom0 of a scratch system, next to gui-permissions-test.sh)
# For each package file: install it, verify it, run the whole test, keep the transcript in run-<release tag>.log.
set -u
cd "$(dirname "$0")"
for rpm in "$@"; do
  tag=$(rpm -qp --qf '%{VERSION}-%{RELEASE}' "$rpm")
  log="run-$tag.log"
  {
    printf '\n== Install the package ==\n'
    printf '$ rpm -K %s\n' "$rpm"; rpm -K "$rpm"
    printf '$ rpm -Uvh --oldpackage %s\n' "$rpm"; rpm -Uvh --oldpackage "$rpm" 2>&1; echo "exit code: $?"
    printf '$ rpm -V qubes-mgmt-salt-dom0-virtual-machines; echo "exit code: $?"\n'; rpm -V qubes-mgmt-salt-dom0-virtual-machines; echo "exit code: $?"
    printf '# the test builds share one changelog date, so their files have the same mtime, and Salt would keep rendering its cached copy of the previous build\n'
    printf '$ qubesctl saltutil.clear_cache > /dev/null; qubesctl saltutil.sync_all refresh=true > /dev/null; echo "exit code: $?"\n'
    qubesctl saltutil.clear_cache > /dev/null 2>&1; qubesctl saltutil.sync_all refresh=true > /dev/null 2>&1; echo "exit code: $?"
  } > "$log"
  bash ./gui-permissions-test.sh all >> "$log" 2>&1
  mkdir -p "files-$tag" && cp decisions-*.txt [0-9]*.log "files-$tag/"
  echo "ARM_DONE $tag: $(tail -n 1 "$log")"
done
echo ALL_ARMS_DONE
