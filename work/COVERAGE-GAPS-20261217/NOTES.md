# COVERAGE-GAPS-20261217 lane notes

- skills loaded: clear-human-communication (SKILL.md read 2026-12-17 00:54 UTC), qubes-description-quality (tools/README.md for style-check, 01:00 UTC). No code, commit or public text is written in this lane, so qubes-code-quality's change rules don't apply.
- Host checks: aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; aws boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88 (rebuilt 16 Dec, up 8 h at 00:57 UTC, /dev/kvm present, no /srv/e2e scripts).
- aws3, aws4 and e2e1 did not answer ssh at 00:5x UTC (connection timed out, twice for aws3 and aws4); `ssh dom0` fails (proxy script missing since the aws rebuild).
- perf2bm (boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da) and perf3bm (boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd) answer: xen-hypervisor-4.19.6-7.fc41, KSM 0; kernels 6.18.64-1 and 6.18.66-2.
- Written at 2026-12-17 01:06 UTC.
