set -e
cd /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/proof-for-publish/QubesOS__qubes-core-admin__netvm-change-tests
n=$(find . -type f | wc -l)
echo "files: $n"
cd /srv/qubes-lab/tracker
find /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/proof-for-publish/QubesOS__qubes-core-admin__netvm-change-tests -type f | sed "s|^/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/proof-for-publish/QubesOS__qubes-core-admin__netvm-change-tests/||" | while read -r f; do
  git check-ignore -v "proofs/QubesOS__qubes-core-admin__netvm-change-tests/$f" || true
done
echo CHECK-IGNORE-DONE
echo "host names: $(grep -r -l -E 'perf3bm|perf2bm' /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/proof-for-publish/QubesOS__qubes-core-admin__netvm-change-tests | wc -l)"
