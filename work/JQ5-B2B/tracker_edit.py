#!/usr/bin/env python3
import sys

D = "/srv/qubes-lab/tracker/advisories/02-outside-threat-model-worth-fixing/"
GH = "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/"
P24 = GH + "eca0ef865f8d8390b21a586117e534e39307b408/proofs/QubesOS__qubes-core-agent-linux__ipv6-nexthdr-padn/README.md"
P05 = GH + "b9d14f2fe64898bf1a9b111bdbe41c1c6d9f6d58/proofs/QubesOS__qubes-issues__11352/README.md"
P65 = GH + "380457208fb02256dd8d89a4223831e7483ef0f9/proofs/QubesOS__qubes-app-linux-usb-proxy__65/README.md"
PR714 = "https://github.com/QubesOS/qubes-core-agent-linux/pull/714"
C11352 = sys.argv[1]


def edit(path, pairs):
    t = open(path, encoding="utf-8").read()
    for old, new in pairs:
        if t.count(old) != 1:
            sys.exit(f"{path}: expected 1 match for {old[:60]!r}, got {t.count(old)}")
        t = t.replace(old, new)
    open(path, "w", encoding="utf-8").write(t)
    print("edited", path)


f24 = D + "24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md"
title24 = "# Opt-in IPv6 firewall rules using `ip6 nexthdr` can be bypassed with an IPv6 `PadN` extension header\n"
edit(f24, [
    (title24, title24 + "\n"
     "> **Corrected 12 Dec 2026:** sending these packets needs root (`CAP_NET_RAW`) inside the qube, not an unprivileged process: "
     "as a normal user `setsockopt(IPV6_DSTOPTS)` fails with `EPERM`. A default AppVM gives root through passwordless sudo. "
     f"The bypass is now shown end to end on bare-metal Qubes OS 4.3.2 ([proof]({P24})): with the released `qubes-core-agent-4.3.48`, "
     "4 PadN packets passed `drop proto=udp` / `drop proto=tcp dstports=80`; with the fix, 0. The same mismatch makes "
     "`accept proto=udp dstports=N` rules drop PadN UDP packets (also shown live). Upstream PR: "
     f"[`QubesOS/qubes-core-agent-linux#714`]({PR714}), rated `[bug:low]` (opt-in IPv6, blacklist-style rules, root in the qube).\n"),
    ("not executed on an IPv6-enabled live `sys-firewall` VM.",
     f"**Corrected 12 Dec 2026:** now also executed live on bare-metal Qubes OS 4.3.2 with an IPv6-enabled firewall qube ([proof]({P24}))."),
    ("An unprivileged process inside an IPv6-enabled qube can attach",
     "Root inside an IPv6-enabled qube (`CAP_NET_RAW`; passwordless sudo in a default AppVM) can attach"),
    ("- **Trigger payload (unprivileged socket inside an IPv6 AppVM):**",
     "- **Trigger payload (socket opened as root inside an IPv6 AppVM; needs `CAP_NET_RAW`, corrected 12 Dec 2026):**"),
])

f05 = D + "05-LOW-qubes-firewall-stop-and-restart-ip-leak.md"
edit(f05, [
    ("(open, filed by emanruse, same symptom; our patch has not been offered there).",
     f"(open, filed by emanruse, same symptom). **Corrected 12 Dec 2026:** the live-tested stop/start patch was offered there in a comment on 12 December (`issuecomment-{C11352}`)."),
    ("- The patch has not been installed in the live lab. The live capture above demonstrates the workaround, not the patch.",
     "- **Corrected 12 Dec 2026:** the stop/start commit alone (`firewall.py` + `test_firewall.py`; the separate "
     "`test_firewall_leaks.py` was left out, so no spec change is needed) was built as an RPM and tested live on bare-metal "
     f"Qubes OS 4.3.2 ([proof]({P05})). With the released 4.3.48, 6 of 6 packets passed after `systemctl stop` and 8 during "
     "5 restarts (packets every 20 ms; the 9 packets in the table above come from the first-pass nested-lab run). With the "
     "commit: 0 and 0, and `accept`/`drop` changes still apply while the service runs. Side finding, no security impact: on "
     "the released package a crash followed by `Restart=on-failure` duplicates the base forward rules; the commit's atomic "
     "`init()` avoids this. (Earlier text said the patch had not been installed in the live lab.)"),
])

f61 = D + "61-MEDIUM-core-qubes-getdate-gntalloc-backup-usb-proxy-qvc-and-aem.md"
edit(f61, [
    ("| Functional regression, low security impact | 16 of 16 `TC_30_USBProxy_core3` tests |",
     "| Functional regression, low security impact | 16 of 16 `TC_30_USBProxy_core3` tests; "
     f"**corrected 12 Dec 2026:** also shown live on bare-metal Qubes OS 4.3.2 ([proof]({P65})) |"),
])
