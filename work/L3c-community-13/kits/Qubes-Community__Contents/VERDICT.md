# Qubes-Community/Contents: VERDICT

Recommendation: DO_NOT_SEND (reason: archived/unmaintained in practice). `[low priority]`: n/a.

- Upstream https://github.com/Qubes-Community/Contents `master` HEAD `bb88fb95974e177e12396c8cfe6e70d3ee20d6ad`
  (2023-11-19), unchanged since the audit. Not formally archived, but the README says since August 2023
  "the content here is now in a (soft) read-only state" and asks for contributions on the Qubes forum;
  PR #267 (2023-10-30) replaced the contents with forum redirects. No commits for three years.
- The tracker patch (`c1-top-community/Qubes-Community__Contents.patch`, 7 files) is still applicable:
  the old ExpressVPN ProxyVM `iptables` snippet fails open for IPv4 only when the `iptables` binary is
  absent and for IPv6 only when IPv6 is enabled on the ProxyVM (not default), and several frozen dom0
  helper scripts have functional bugs (e.g. `qvm-copy-to-vm2.sh` redirection). The bugs are still present
  at HEAD (same SHA as the audit base).
- A PR here would reach no maintainer and change no user's setup (users are directed to the forum).
  If anything, the ExpressVPN leak belongs to the forum guide copy, which is the job of the
  `03-community-vpn-guides-leaks` track, not this lane.
- Tracker note: "Not sent upstream: repository is read-only since Aug 2023 (README), content moved to the
  Qubes forum."
