# NOTES: ENTRY-ADMINAPI-20261217-ver

- Model: `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning), 100% of turns, 0 refusals/fallbacks.
- Lane host: `qubes-lab-aws2`
- Lab host (repos/artifacts): `aws` (`boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88`)
- Bare-metal verification host: `perf3bm` (`boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd`, Qubes OS 4.3.2, Xen 4.19.6, KSM off).
- `aws3`, `aws4`, `e2e1` unreachable (SSH timeout); `perf3bm` selected with `/root/e2e/LOCK` free (distinct bare-metal host from finder's `perf2bm`).
- 20:14-20:24 UTC: Read `ENTRY-ADMINAPI-20261217` (`SUMMARY.md`, `FINDINGS.md`, `INVENTORY.md`, `NOTES.md`, `logs/l1-perf2bm/*`, `logs/analysis/*`, `logs/raw/*`), `#11323`, `RETRACTED-19`, `#11414`, `#1033`, `#11416`, `PR #102`, `EXP-U51*`, `qubes-doc/user/advanced-topics/gui-domain.rst`, official Qubes GUI-domain and Admin API blog posts, `qubes-mgmt-salt-dom0-virtual-machines` git history, `qubes-core-admin` main/release4.3 sources, and `qubes-app-linux-usb-proxy` sources.
- 20:25 UTC: Upstream `git ls-remote` freshness check (`logs/upstream-freshness.log`) and O2 unit check (`logs/o2-unit-check.log`).
- 20:26:59-20:27:22 UTC: Live L1 verification on `perf3bm` under `/root/e2e/LOCK` (`logs/l1-perf3bm.log`), O3 in-memory unit test on shipped `qubes.devices` + `qubesusbproxy.core3ext` (`logs/o3-unit-check.log`), and independent post-cleanup check (`logs/perf3bm-post-cleanup.log`).
- 20:28 UTC: Full duplicate check (`logs/duplicate-check.log`) across `submissions.md`, `JUDGE-QUEUE/{items,claimed,done,held}`, `tracker/{advisories,proofs}`, and live GitHub open PRs on `qubes-mgmt-salt-dom0-virtual-machines` + live comments on `#11416`/`PR #102`/`#11414`/`#1033`.
- No subagents started, no GitHub posts, no mail, no Matrix posts, no tracker commits/pushes, no Gemini-authored public prose or user-facing proof README.
