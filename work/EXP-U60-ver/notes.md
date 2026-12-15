# EXP-U60-ver lane notes

- Attempt-1 ran 2026-12-15 12:53Z-13:10Z on `ai-gateway/gemini/gemini-4-neon` (37 turns) and `ai-gateway/gemini/gemini-4-carbon` (9 turns), halting on 20 consecutive 502 ECONNRESET gateway errors after completing logs `01`-`11`.
- Resumed session ran 2026-12-15 13:14Z-2026-12-15T13:24:21Z on `ai-gateway/gemini/gemini-4-neon` (xhigh), verified zero stray VMs/locks across `aws`, `aws3`, `aws4`, `perf2bm`, `perf3bm`, audited all 11 logs from attempt-1, checked `numa.c` `mem_hotplug`, disassembled `mapcache_domain_init` and full `p2m_pt_set_entry` across all three shipped Xen RPMs, verified `xsa524`/`xsa525` sequential apply on `q-main`, verified live `perf3bm` installed `qubes/ext/pci.py` (`436-439`) and `xen.xml`, and ran a final 13:22 UTC upstream freshness check (`logs/12-final-freshness-and-checks.txt`).
- Host boot_ids recorded:
  - `qubes-lab-aws2` (source/RPM/disassembly host): `e8ad5338-df7d-4ce8-b79d-67546ebeb636`
  - `aws` (`<lab-host>`): `4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725`
  - `perf3bm` (bare-metal R4.3.2, `KSM=0`): `7824a2b8-eb42-41a8-83e8-a7c58072aefd`
  - `aws4-lab-dom0` (nested R4.3.2, KSM on at L0): `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`
- No VMs, throwaway qubes, dom0 swaps, GitHub posts, PRs, issues, mails, tracker edits, or Matrix posts were created.
- Cleaned up downloaded RPMs, cloned repos, and unpacked trees under `/srv/lanes/EXP-U60-ver/work/{rpms,repos,trees}` after uploading logs to `aws`.
