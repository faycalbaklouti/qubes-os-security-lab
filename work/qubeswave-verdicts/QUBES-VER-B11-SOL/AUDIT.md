# Batch 11 functional review

Two source defects were confirmed in the pinned `r44` and `r43` trees. A third harness shows an environment mismatch, but not what a user sees in a shipped app. Five items were not assessed. No harness was rerun and no live Qubes test was performed.

## Q44-G-0148-01: DNF protocol-filter crash

`confirmed-source`, `[bug:low]`. `package-managers/dnf-plugin-downloadurl.py:75–79` declares `--urlprotocols`, and `DownloadCommand.run` uses `urllib.parse` in the all-mirrors branch at line 146. The module never imports `urllib`. Both pinned copies are byte-identical. The batch log records the resulting `NameError`. The harness calls the actual `run` method but replaces DNF and the package query, so it verifies the branch, not the installed DNF command. This verdict covers only the option crash.

## Q44-G-0160-01: XDG launch environment

`needs-live-verification`, `[bug:low]`. `qubes.StartApp` changes the launcher's XDG environment before calling `qubesagent/xdg.py:83–145`. Both files are byte-identical in the two trees. The harness calls the real `launch` function with real Gio and a private D-Bus session. Its test service sees the session's XDG values in both activation paths, while the direct-exec control sees the launcher's values. It forces the fallback by blocking the Python D-Bus import. It does not call `qubes.StartApp` or exercise a shipped app. The environment mismatch is supported; the user-visible effect is unverified.

## Q44-G-0152-02: Temporary state left after restore errors

`confirmed-source`, `[bug:low]`. Both pinned copies of `qubes-rpc/qubes.RestoreById` are byte-identical. The command-backed branch creates temporary state at lines 54–55 and removes it only at lines 73–74. With `set -e`, a failing command before those lines can skip cleanup. The namespace harness runs the actual `r44` shell script and observes leftover temporary state, but substitutes `tar2qfile`. It supports the shell cleanup finding, not an end-to-end restore result. This verdict covers only cleanup.

## Tracker overlap and unassessed items

The local `docs/submissions.md` search found no matching entry for the three functional findings. The restore entries about reporting extraction errors do not describe the skipped cleanup.

For `Q44-G-0146-03`, the tracker lists `QubesOS/qubes-core-agent-linux#710` and `QubesOS/qubes-issues#11375` for IPv6 off. This is a tracker overlap only; upstream merge status could not be independently verified. No verdict was assigned for IPv6 on or the `r43` backport.

`Q44-G-0101-06`, `Q44-G-0146-03`, `Q44-G-0163-04`, `Q44-G-0164-03`, and `Q44-G-0105-03 + Q44-G-0111-02` have no verdict. Validation of the security-sensitive claims was outside this functional review. Empty verdict fields mean unassessed, not refuted.
