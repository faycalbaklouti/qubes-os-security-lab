# RESPONSES, round 1 (plan), RESUBMIT-V3-Whonix-whonix-firewall-2-PR-23

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra. `git diff --shortstat master`: before `1 file changed, 4 insertions(+), 1 deletion(-)`, after the same (only the comment wording changed).

## BLOCKING

1. Boot-path delay (arraybolt3, post 2 a). Accepted, measured. `enable-firewall` with no Whonix marker runs only the lockdown; five runs each in a network namespace with the real nft 1.0.9 (`arms/timing.log`):
   | tree | nothing loaded (boot) | ruleset loaded (restart) |
   |---|---|---|
   | master (nine commands) | 52-64 ms | 59-63 ms |
   | change (one transaction) | 19-30 ms | 20-33 ms |
   | change, nft refuses the transaction (fallback) | 70-79 ms | 74-86 ms |
   So the transaction makes the lockdown faster on both paths, which answers concern (a); only a refused transaction costs about 15-25 ms more than today, and then the commands run as before (concern b). The same approach stays on both paths; the numbers go into FACTS.md and the proof page. At boot the drop policies also come in one step, so there is no half-applied state either.
2. Fallback limitation visible. Accepted: FACTS.md marks as visible "If nft refuses the transaction, the commands run one by one as before, so the gap can still occur on that path."
3. Testing fold layout. Accepted: the body gets `<details><summary><strong>Testing and verification</strong></summary>` with three to five sentences, the untested scope and the proof link, followed by plain folds with the decisive lines only (before, after, regression). This also fits the lane brief (three to five sentences, decisive lines, full logs on the proof page).

## NON-BLOCKING

1. Pipeline status wording. Accepted: with `pipefail`, the fallback runs if either side fails; `echo` doesn't fail in practice. PLAN.md and FACTS.md say it that way.
2. Owner and reuse. Agreed, no change.
3. Comment explains the override. Accepted: the comment now reads "Build one nft transaction from the same commands (echo prints them), so that a ruleset which is still loaded stays in place until the drop policies replace it. If nft refuses it, run the commands one by one." (commit cf01b346, tree 1d3272632fc8c6efa5de4444a84ae520116e4954).
4. Preference evidence overstated. Accepted: the smaller-diff choice is stated as an engineering judgement (one copy of the statements, C3.7) backed by the forum posts; the modelines commit is no longer cited as preference.
5. Recorder test. Covered without a new file: the function arms use the real nft plus a stand-in that refuses `--file`; they show one transaction on success and the seven-transaction fallback after refusal, each ending in the three drop chains, with exit 1 in all arms (`arms/function-arms.log`). No test commit, because the repository's tests don't run `enable-firewall` and a recorder would assert only what it recorded (C4.5).
6. Workstation and host. Accepted in part: the live run adds a failed restart on the workstation qube with the change (one transaction, three drop chains). The host firewall (Non-Qubes, KVM/VirtualBox hosts) is not available in the lab and is stated as untested.
7. Commit layout, trailer, length remark. Accepted: one commit, no trailer; the "over this repository's usual length" remark is dropped (style-check reports p90 58, the subject has 54).
8. `[bug:low]`. Agreed: only gateway-originated traffic during a failed restart; no security claim.
9. Lead with the effect, not the call chain. Accepted for FACTS.md; the gap length goes only into the testing fold with its measurement linked.
10. Policy question (keep the old ruleset). Agreed: unchanged, the forum thread linked once.
