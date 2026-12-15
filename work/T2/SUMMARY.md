# Lane T2: tracker corrections from qusal#148 review and lane M end-to-end runs (12 Dec)

Tracker commit c42ade673350ac81ca7d271de234a3f5948c91fb (pushed via gate_push.py under the tracker lock).

- Advisory 62: qusal WireGuard row now "LOW, hardening; no security impact demonstrated", moved from row 4 to row 12; SshAgent row (now 6) marked as left for an upstream filter, linking the #148 reply; Alpine rows renumbered (old 7 -> 17, 18 stays): git-remote-qubes (1) and builder (2) live-confirmed, qubes-vm-core (17) functional with patch 39 withdrawn, input proxy (18) BusyBox sed claim refuted; patch-problems table notes 53 v2 `:` and 39/40; "How proven" and "not tested" marked "Corrected 12 Dec".
- README.md row for advisory 62 updated.
- docs/community-devuan-template-audit.md: fail-open numbers, /home flags, deb.devuan.org mirror, patch table, tested table all corrected visibly.
- Patches: baremetal 05 and 07 replaced by v2 (same names; the mailed main-branch link to 07 now serves the working script); ecosystem 40 now carries the corrected commit message (same code); SHA256SUMS and READMEs updated.
- qusal#147 item 4: already `_` with a note since 08:24 (ACTIONS.md line 25). Not edited again. Patch 53 v3 in the tracker is identical to the #148 head 5d329b7.
- Independent check: abuild verify of 39 v3 (= kit 2/4) on qports main: FAILED on alpine:3.25, OK on alpine:3.21 (abuild-verify-39v3.txt, tree in abuild-verify/).
