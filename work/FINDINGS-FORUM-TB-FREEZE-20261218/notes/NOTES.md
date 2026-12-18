# FINDINGS-FORUM-TB-FREEZE-20261218 lane notes

skills loaded: qubes-description-quality clear-human-communication qubes-code-quality qubes-submission-council 2026-12-18T17:45:59Z
WORKING: FINDINGS-FORUM-TB-FREEZE-20261218 - reading sources 2026-12-18T17:45:59Z

## Work log (Claude Opus 5.5)

- Base: the clone started at d6eb3d68; moved to b5d45c95 (lab tracker HEAD, 18:10Z), which mirrors VERDICT-R2.md. The patch adds new files only.
- Proof folder: copied from the lab byte for byte (95 files, SHA-256 lists equal); check-ignore none, no LFS paths, no lab names, IPs or secrets.
- Second-machine folder: the verifier's 3 raw AMD files, e2e-tbfver-dvm -> ws-dvm and amd1bm-preload-p30-1200 -> amd-preload-p30-1200 (20 each in the JSONL), reversible, nothing else changed; README written here.
- Recount script on all JSONL records matched every number on the pages (FACTS.md).
- Code checked at tags: core-admin-client v4.3.36 L571-574 and L604-618 (same on main 5045a7b), gui-agent-linux v4.3.21 qubes-set-monitor-layout L39-41, tb-updater 48.5-1 dispvm L114-116 and fix 11f6c913 (tag 48.6-1), core-admin v4.3.53 get_feat_preload_max L607-623.
- style-check: page and second README 0 FAIL, 1 WARN each (S6 on the one-sentence disclosure). render_md --check: 0 errors, 0 warnings on both.
- Council: round 1 clean, 34 + 16 cuts answered (4 rejected for meaning, W12 fixes, 3 additions from the reader); round 2 clean, all 26 + 8 cuts rejected with reasons; shipped texts = round-2 inputs.
- An apply test in a git worktree pulled LFS objects (1.4 GB on aws2) and failed on a smudge error; stopped and removed at once, and the test was redone in a temporary index.
- delivered 2026-12-18T18:50:19Z
