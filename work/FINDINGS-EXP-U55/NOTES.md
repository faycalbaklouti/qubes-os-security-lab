# FINDINGS-EXP-U55 lane notes (attempt 3)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-16T11:59Z

## Resume check (2026-12-16 11:47-11:52 UTC)
- Attempts 1 and 2 and the first pass of attempt 3 each made at most two read-only tool calls before the provider stopped them (Vertex 404s, gateway 502s, and "Cyber safeguards flagged this message"). Nothing was written, no VM, build, job or monitor was started, so there was nothing to stop or clean up.
- Only this session's own runner (run_lane2.sh, run_lane_rpc.py) was running for this lane; no EXP-U55 process on the lab host.
- The tracker clone was at the old BASE 2354e669; a first fast-forward stopped half-way (LFS smudge), so the clone was reset to origin/main with GIT_LFS_SKIP_SMUDGE=1. New BASE 9f3c4103a345b1e0b711872b3d3bea1721fba8b6.

## Decisions
- EXP-U55-01 (= EXP-U39-08): the tracker already has proofs/xenproject__xen__msix-desc-free-race/ (published 15 Dec 23:06 for the EXP-U39-XEN-FABLE mail-08); its earlier-runs/ are the EXP-U55-ver runs 01 and 04 (scrubbed; the crash excerpt file is byte-identical). Reused: only a new source-build-runs/ subfolder with the finder's runs was added; the existing README was not edited.
- EXP-U55-02 (= EXP-U39-09): no tracker folder existed. New proofs/xenproject__xen__msix-stale-entry-after-forced-detach/ from EXP-U55-ver's proof-for-publish (same name as the pending EXP-U39-XEN-FABLE folder, so that one must reuse this folder), plus source-build-runs/ with the finder's five-arm runs.
- Advisory 45 (5 Dec) already lists the race as source-only item 0013. A dedicated page 85 was still written, because the finding is now shown live and 45 is about another bug; 45 was not edited (follow-up for the docs lanes: link 45 row 0013 to 85).
- Advisories 85-MEDIUM and 86-LOW in folder 02 (next free numbers; 77-84 taken by the newest pages, no open lane claims 85+). Xen pages of the tracker live in 02 (37, 45, 60, 80-82); 04 is for community projects.
- Not published: the prototype patches (0001 H3-C1, 0010 C10; written in EXP-U39 by a mix of Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2, so not publishable as fix code under the Gemini rule, and Xen takes reports without patches); the assisted runs (step 2) and their assist patches; the trace run (step 1). The pages describe the fixes in words and say what was left out.
- The finder's runs are described as "Xen built from source": upstream xen-4.19.6.tar.gz plus the qubes-vmm-xen release4.3 patch series and config, Ubuntu 24.04 dom0, upstream xl toolstack, QEMU in dom0, XTF guests. The finder had called them "shipped"; the verifier's description wins.

## Scrub map (applied to the 52 copied logs, scripts and reproducers)
<lab-host> -> <lab-host>; ubuntu@ec2.internal -> <builder>; /srv/qubes-lab/runs/completion-20261212/XK-e2e/vm/ -> <lab>/vm/; /srv/qubes-lab/runs/exp-u55, /dev/shm/exp-u55, /srv/e2e, /srv/lab -> <lab>; xke2e -> lab; XK-e2e -> Lab; "EXP-U55-ver ", "EXP-U55 ", "EXP-U39-0[89] " and "(EXP-U55-ver)" removed; u55v-stale -> msix-stale; U55V_ -> MSIX_; u55v-keys -> lab-keys; u55vtab -> tab; u55v -> lab; u55-msix-race -> msix-race-xtf; u55-c10-guest -> msix-stale-xtf; U55_RACE_ -> MSIX_RACE_; U55_C10_ -> MSIX_STALE_; u55_action -> test_action; u55-guestA/B -> guestA/B; u55-sysnet/-cyc/-unassist/-race/-trace -> test-*; u55-assist- -> assist-; expu55- -> lab-; /root/u55 -> /root/work; exp-u55 -> lab; build_and_setup_aws3.sh -> build_and_setup.sh; shm_run_ -> run_; shm_vm_ctl -> vm_ctl; "U55 guest-only" -> "guest-only"; "U55 C10 probe" -> "C10 probe"; "-name qubes-lab" -> "-name lab".
Residual scan after the scrub: 0 hits for u55, exp-u, ip-172, ec2, qubes-lab, /srv/, /dev/shm, xk-e2e, aws, lanes, instance IDs. IPv4 left: 127.0.0.1 and QEMU's user-network defaults 10.0.2.2 and 10.0.2.15. MAC 52:54:00:12:34:56 is QEMU's default.

## Checks (final, after council round 3)
- style-check --kind issue on all six pages: 0 FAIL. One WARN each, S6 on the "Models used:" line (answered in SUMMARY.md).
- render_md.py --check on all six pages: 0 errors, 0 warnings. Desktop and phone screenshots (light and dark) rendered; advisory 85 looked at on desktop light and phone dark.
- Council prose rounds 1-3 (critic GPT 6.3 Astra, cut and reader): all clean, 0 blocking points. Responses in COUNCIL/FINDINGS-EXP-U55/round-N/RESPONSES.md.
- docs.patch: 58 new files, 24,137 added lines, 0 removed; sha256 ccdcec4fa94da375d3c966518aeb9dbb86983e0e710e6ba51f3252f1945ff6ff. `git apply --check` clean at BASE 9f3c4103 and at the live head f09475bf.
- No number or path collisions at f09475bf and in other lanes' pending docs.patch files.
