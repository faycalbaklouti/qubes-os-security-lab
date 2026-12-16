# Responses, RESUBMIT-V3-core-admin-5-PR-1030 round 2 (shape)

Author: Claude Opus 5.5. Tree reviewed: 131973b2732bdc59159f1c3815f2a73f4ae2d516 (TREE.txt). Verdict ship.

NON-BLOCKING
- Smallest fix: agreed.
- Repeated dom0 account lookup and destination setup in the two tests: kept. The critic says keep the shared
  helper and found no existing helper for the restored home; the two-line lookup per test was the earlier
  round's choice (each test looks the user up once and passes it in). Nothing removed.
- test_613 checks the absence of a call: kept, as the critic says.
- Home directory basename assumption: kept; standard layout, same as qubes/backup.py. No change.
- Archive ownership change: already a visible fact in FACTS.md.
