# JQ5-B2B judgements (12 Dec)

## QubesOS/qubes-app-linux-usb-proxy#65 (edited in place)
- Live body said "Not tested live on dom0"; the bare-metal proof (3804572) supersedes it. Removed that line.
- The first lines already gave the point. Added a 3-row result table (4.3.6 / main / PR), the decisive 4 verbatim lines
  from main (detach error, rc=1, stick still in frontend) visible, and 2 folds (before, after). The 4.3.6 run is linked
  via the test record instead of a third fold (the table already shows it). Added "only main affected" and "GUI widget
  not clicked" caveats. Title [bug:mid] kept (main-only regression that breaks detach).
## QubesOS/qubes-issues#11379 (edited in place)
- Brief summary quoted the unit-test mock error ("Device sys-usb:<port> not connected to VM <front>") and claimed GUI
  detach fails (not tested). Replaced with the live error and dropped the GUI claim; "Verified with unit tests"
  replaced by a one-line bare-metal reproduction note + proof link, unit-test line kept.
## Advisory 24 -> QubesOS/qubes-core-agent-linux#714 [bug:low]
- main still 573c5c05 with `ip6 nexthdr`; no open/closed PR or issue about nexthdr/PadN; no textual overlap with our
  open #704 (different hunks) or #592.
- Maintainer view: the repo's own network/qubes-ipv6.nft and qubes-ipv4.nft already use `meta l4proto`; nft's implicit
  dependency for `tcp dport`/`icmpv6 type` in ip6 is also `meta l4proto`, so the one-line change is the general fix
  (no broader rework needed). IPv4 `ip protocol` is unaffected.
- Priority: [bug:low], not [sec:*]: opt-in IPv6, only blacklist-style rule sets, root/CAP_NET_RAW in the qube, and a
  qube that may already send TCP/other protocols out gains little. The false drop of allowed UDP-with-ext-header is a
  functional bug in the same line.
- Unit test re-run on main + this commit alone: 22/22; main firewall.py with new test: only test_003 fails (B2B's text
  showed 3 failures from the combined 2-commit tree; replaced).
- Signed commit 0392af3d (verified), branch fix/ipv6-meta-l4proto; one PR, no separate issue (ben's steer).
## qubes-issues#11352 comment (posted)
- Issue filed by emanruse; our earlier comment (10 Dec) offered two directions; no maintainer reply or rejection since.
  A short follow-up with the tested patch answers the "needs diagnosis" label without opening another PR. B2B draft
  trimmed: leads with the result, table, trade-off, #680 test overlap, patch link, offer to open a PR, 2 folds.
## Tracker
- 65862d6: advisories 24 (CAP_NET_RAW, live proof, PR #714, allow-rule false drop), 05 (live patch test, 8 vs 9
  packets explained, comment noted without a qubes-issues URL because check_index only allows our own issues), 61 row 5.
