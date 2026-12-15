# Proposed tracker corrections from lane L1b (12 Dec 2026)

1. advisories/02-outside-threat-model-worth-fixing/24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md:
   "An unprivileged process inside an IPv6-enabled qube can attach ... via setsockopt(IPV6_DSTOPTS)" is wrong:
   Linux requires CAP_NET_RAW for IPV6_DSTOPTS (an unprivileged process gets EPERM; log
   L1b kits/i-2/logs/unprivileged-setsockopt.log). Say "root in the qube (the Qubes default)". Add the live
   bare-metal proof link (proofs/QubesOS__qubes-core-agent-linux__ipv6-meta-l4proto/README.md).
2. advisories/02-.../53-HIGH-OPTIN-...md and README "PC-chain 5": host-side QubesComponent.get_version() and
   get_source_commit_hash() did not run any of core.fsmonitor, filter.<x>.clean, diff.external,
   diff.<x>.textconv with git 2.43 and 2.54; only the manual `qb package diff` command runs them. The attacker
   must control the fetch cage, which already decides the built source. Mark "not sent upstream: needs an
   already compromised fetch cage; no minimal fix" (L1b kits/i-9/VERDICT.md).
3. advisories/02-.../23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md: the body labels the MapNotify leak
   H03-03 while the lane prompts call it H03-02; make the IDs consistent. Add the live proof
   (proofs/QubesOS__qubes-gui-daemon__mapnotify-map-info/README.md): main build leaked 0xbcb79b5a, the shipped
   4.3.20 package sent 0 in 10/10 runs although its code has the same unwritten slot.
4. advisories/02-.../05-LOW-qubes-firewall-stop-and-restart-ip-leak.md: add the bare-metal proof of the fix
   (proofs/QubesOS__qubes-issues__11352/README.md); "the patch has not been installed in the live lab" is now
   outdated (the fixed firewall.py was run live; an RPM build was not).
