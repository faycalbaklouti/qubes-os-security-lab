BLOCKING: none

NON-BLOCKING:
- The smallest fix is to refuse desktop entries before invoking the desktop opener. The diff does only that. | Keep the single hunk at `qubes-rpc/qubes-open:8-15`.
- The script owns the decision to open a file. Line 11 performs the only MIME lookup and comparison. Lines 12-13 report the refusal and exit. | Keep the check here, where `vm-file-editor.c:203` and `qubes.OpenURL:9` converge.
- I searched the repository for `xdg-mime`, `application/x-desktop`, MIME lookup helpers and opener tests. `misc/set-default-text-editor:3` already uses `xdg-mime`. `qubesagent/test_xdg.py` tests desktop entry parsing, not opening files. | Reuse the installed utility. No existing helper or fixture duplicates this check.
- No hunk, branch or test warrants deletion. The patch adds no tests and changes no existing tests. | No guard-only tests to remove.
- The MIME query also runs for URLs and on desktops other than Xfce. Only an exact `application/x-desktop` result triggers refusal. An empty result still reaches `xdg-open`. | Keep the existing opener, wait logic and exit-status handling. Limit the verification claim to the tested Xfce configurations.

CHOICE: n/a
VERDICT: ship
