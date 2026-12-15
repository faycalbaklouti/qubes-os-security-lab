# D4qw-onion-grater-16-qubes-whonix: done (JQ1, 2026-12-12 ~15:05 UTC)

Edited the body of https://github.com/Whonix/onion-grater/pull/16 once (PATCH, live body checked unchanged first; no comments or reviews on the PR or on #15).

What changed against the planned addition, and why:
- Did not paste the planned paragraph + table as-is: the table repeated the existing KVM table row for row. Instead one
  paragraph under "Tested" says the same cases ran twice on Qubes-Whonix (Qubes OS 4.3.2 bare metal, whonix-gateway-18 /
  whonix-workstation-18, same files), gives the decisive counts (before: A got 39 in 40_bisq and 34 in 40_onionshare;
  after: 0, B got its own), says the other cases matched, and links the record at d6b9a46.
- "Not tested": replaced "Qubes-Whonix wasn't tested..." with the SOCKS5-over-qrexec uplink caveat (no sys-net on that host).
- Existing proof link now says "both KVM runs" so the two records aren't confused.
- One new fold with verbatim lines from run2/traces (pr16-bisq, fixed-bisq, pr16-share, fixed-share), plus a note that
  run 1 had one extra RECEIVED before the fix (another program on the gateway, most likely sdwdate), 0 after.
- Body 8153 -> 10532 chars, 4/4 details balanced, disclosure line last.
Logged with log_action.sh.
