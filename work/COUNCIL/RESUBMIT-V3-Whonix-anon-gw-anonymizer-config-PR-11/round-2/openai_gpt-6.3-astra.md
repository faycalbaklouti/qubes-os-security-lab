BLOCKING: none

NON-BLOCKING:
- `etc/onion-grater-merger.d/30_whonix-default.yml:15–16` | Adding the missing `apparmor-profiles` wildcard is the smallest change that lets loopback clients match while preserving the existing selectors. The diff does only that.
- `usr/lib/onion-grater:905–925` and `:838–846` | `handle()` selects the client attributes; `match_and_parse_filter()` owns matching. The YAML supplies the missing selector once. No matching logic or scheduling is duplicated.
- Existing helpers and fixtures | Searched for `apparmor-profiles`, `exe-paths`, `match_and_parse_filter`, `fixed_value_elements` and test fixtures. The current merger supplies no equivalent default. No branches, hunks or tests need removal. The repository has no tests.
- `pr-head-commit-msg.txt:1–3` | Drop the hardening claim. The wildcard broadens eligibility for loopback clients of every AppArmor profile and user. Workstation matching, command permissions and listener defaults remain unchanged. Both live loopback runs closed the connection, so successful local access remains unverified.

CHOICE: n/a

VERDICT: ship
