# JQ-ADV20-REMOTEVM: judge for ADV20-REMOTEVM-10914-pr

14 December 2026. Status: done. One item judged and posted.

| Item | Decision | Result |
|---|---|---|
| ADV20-REMOTEVM-10914-pr | posted | https://github.com/QubesOS/qubes-core-qrexec/pull/263, `policy: pass the resolved target to the RemoteVM transport [sec:mid]`, signed commit b545286fe3f64a9dad974052978e140a6c5be442 |

All four gates passed. The priority call changed from the proposed `[sec:low]` to `[sec:mid]` to match marmarek's `P: default` on QubesOS/qubes-issues#10914. I reproduced the claim myself before posting: unit tests in three arms, and a live three-arm rerun of the lane's kit on a different nested 4.3.2 lab (official FAIL, fix PASS, restored FAIL). The Matrix inbox had no message from an invisiblethingslab.com account after 2026-12-13 00:25 UTC. Details, evidence and body changes: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/done/ADV20-REMOTEVM-10914-pr.md`.

## Files

| Path | Content |
|---|---|
| `STATUS`, `SUMMARY.md` | this report |
| `posted/pr-title.txt`, `posted/pr-body.md` | the posted title and body |
| `logs/judge-check.txt`, `logs/judge-check2.txt` | upstream clone, bundle import, code context, merge-tree against open PRs, release4.3 cherry-pick check |
| `logs/judge-unit.txt` | unit tests, three arms |
| `logs/lab2-three-arm-rerun.txt` | live rerun in lab2's dom0 (e2e1), with SWAP.log and cleanup checks |
| `scripts/` | the scripts used (judge-check*.sh, judge-unit.sh, jq20-run.sh, apply_fix.py) |

Cleanup: the lab2 test qubes (`e2e-jq20-*`) and policy file were removed by the kit, and `/root/jq20` in lab2's dom0 was deleted. The local scratch clone is deleted. The aws work clone and venv were removed after the run.
