I reduced this PR to the #238 fix. `specialtarget=dns` is now checked once and ANDed with `proto=`/`dstports=`, so `matches_proto` loses two match arms instead of gaining two. The change for unresolved `dsthost=` drop rules is out. It changes behaviour for NXDOMAIN too, so I asked in #239 which behaviour you want before sending anything for it.

Retested on bare-metal Qubes 4.3.2: with `accept proto=udp specialtarget=dns`, `drop`, `main` forwards UDP to 198.51.100.7:9999, 198.51.100.7:53 and 10.139.1.1:9999, and this branch drops all three. DNS, HTTP, UDP echo and live `qvm-firewall` changes work the same on both. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1c0ed8da6d579199d05ac99f1469cf76bd08cf8a/proofs/mirage__qubes-mirage-firewall__242-mv2/README.md

Written with AI assistance.
