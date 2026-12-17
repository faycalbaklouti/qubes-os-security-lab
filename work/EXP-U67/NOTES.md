# EXP-U67 Lane Notes

- Lane start: 2026-12-17T01:55Z on `aws2` (`qubes-lab-aws2`).
- skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-17T01:58Z
- guide read: qubes-vmm-xen, xen 2026-12-17T01:59Z (read-only audit; zero edits in audited upstream repositories)
- skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-17T03:09Z (reloaded after context compaction)
- guide read: qubes-vmm-xen 2026-12-17T03:09Z (reloaded after context compaction)

## Host Inventory & Capacity
- `aws` (`boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, 32 vCPU, `/dev/kvm`, `ksm=0`): used for Xen source worktrees, release/debug builds, XTF builds, and benign nested-KVM Xen runs (2 vCPUs, 1536 MiB RAM per boot).
- `perf2bm` (`boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da`, `ksm=0`): read-only check showed `xen-hypervisor-4.19.6-7.fc41.x86_64` (`LAB-HOST-UPDATE-20261217` waiting for quiet window due to `EXP-U73` and `SG-S16`). Zero locks taken, zero state modified.
- `perf3bm` (`boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `ksm=0`): read-only check showed `xen-hypervisor-4.19.6-7.fc41.x86_64`. Zero locks taken, zero state modified.
- `aws3`, `aws4`, `e2e1`: unreachable per Round-5 orchestrator notes; not used.

## Built Hypervisor SHA-256 & Build IDs (`aws:/srv/qubes-lab/runs/completion-20261212/EXP-U67/builds/`)
- `xen-4.19.6-9-release/xen.gz`: sha256 `1505a8936a19e52ddfddb5f9ce13a06b407e9974eb7dc0b9084a55097ae16808`, build-id `975d0bc1a5cf6fcf154a5e4967a019885444b1f6`
- `xen-4.19.6-9-debug/xen.gz`: sha256 `5cafd8e04a9dab6e11fbe17f8b2e90cac817e7789c93af8c42d2a0e4623f4a5d`, build-id `0170220af689a388f8f5a3fc6ccf0414268597dd`
- `xen-stable-4.22-release/xen.gz`: sha256 `771e79706a07038a7241839e2e94c9ffd99b1e1da7af08ab559eada364611b1e`, build-id `890ef68729800276824aa0cb203a67a0c35b1cdd`
- `xen-stable-4.22-debug/xen.gz`: sha256 `a7a8592db74f48d016396a9f1b06cb00f0dbd1baf675d39539afc8d3540bba68`
- `xen-staging-release/xen.gz`: sha256 `32b076afe8153f3217b1f55f5c5dd1573116fb7fc3513bc6cf31d3eee61b28d5`, build-id `19242c398c6482f316e147334e8ea3f01ee7ff01`
- `xen-staging-debug/xen.gz`: sha256 `257c2a538e581e4ab38de729b4d57980f2c66a7bdd7d7beb39f61d3f40fdc103`

## Session Transcript Model Measurement (audited 2026-12-17T03:21:15Z)
- Primary session transcript `/root/.omo/agent/sessions/--srv-lanes-EXP-U67--/2026-12-17T01-55-40-462Z_01a281b6-572e-7b0b-a545-22deb3115e39.jsonl`:
  - `ai-gateway/gemini/gemini-4-neon`: 55+ completed assistant turns (primary finder/auditor)
  - `ai-gateway/gemini/gemini-4-carbon`: 19 completed assistant turns (transient retry fallback during `gemini-4-neon` hiccup)
  - `ai-gateway-anthropic/claude-opus-5-5`: 1 attempted retry entry at line 256 that failed immediately with HTTP 404 (`NOT_FOUND`, empty content, 0 tokens generated)
- Result: 100% of completed analysis, test harness authoring, and internal documentation was performed strictly by Gemini models (`gemini-4-neon` + `gemini-4-carbon`). Claude Opus 5.5 (`EXP-U67-ver`) is 100% independent.
- Per Gemini standing rules (14 & 16 Dec), zero submitted patches, zero user-facing proof READMEs (`proof-for-publish/`), zero upstream mails, and zero `JUDGE-QUEUE` items were created in this lane.

## Style-Check Results (internal lane reports; public text awaits Claude writer)

- `SUMMARY.md` (`--kind issue`, rc=1): 77 FAIL lines, 51 WARN lines (internal lane report carrying required `EXP-RULES.md` provenance fields: lane IDs, hostnames, KSM state, model disclosure, structured headers; public text will be authored by a Claude writer lane and style-checked clean).
- `finding-01/report.md` (`--kind issue`, rc=1): 23 FAIL lines, 66 WARN lines (internal lane report carrying required `EXP-RULES.md` provenance fields: lane IDs, hostnames, KSM state, model disclosure, structured headers; public text will be authored by a Claude writer lane and style-checked clean).
- `finding-02/report.md` (`--kind issue`, rc=1): 20 FAIL lines, 66 WARN lines (internal lane report carrying required `EXP-RULES.md` provenance fields: lane IDs, hostnames, KSM state, model disclosure, structured headers; public text will be authored by a Claude writer lane and style-checked clean).

## Final Session Transcript Counts
- Completed assistant turns: `{'ai-gateway/gemini/gemini-4-neon': 60, 'ai-gateway/gemini/gemini-4-carbon': 18}`
- Errored/empty retry entries: `{'ai-gateway/gemini/gemini-4-neon': 1, 'ai-gateway/gemini/gemini-4-carbon': 1, 'ai-gateway-anthropic/claude-opus-5-5': 1}`
