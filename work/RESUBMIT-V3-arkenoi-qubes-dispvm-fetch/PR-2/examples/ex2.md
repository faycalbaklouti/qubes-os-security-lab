Enforce .git filtering and entry limits in dom0

- Drop any path under a .git directory (case-insensitive) in dom0 unless
  --keep-git; the disposable is untrusted, so its own rm of .git is not relied on.
- --max-files now counts every entry (directories and skipped links too), so a
  stream of empty directories can no longer fill dom0's disk.
- A failed git clone now aborts the disposable script instead of shipping an
  empty or partial tree with exit 0.
- Pass --no-filter-escape-chars explicitly so qvm-run never touches the binary
  tar stream.
- Tests: planted .git/config with fsmonitor, 50 dirs over a 10-entry limit,
  and a check that no .git reaches the destination (23 cases).
