# Responses, round 1 (plan), hold fix 1 for QubesOS/qubes-issues#11413

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra.

## BLOCKING

1. Retag `[sec:low]` as `[bug:low]` because only denial of service was shown. **Rejected for this hold fix, and flagged for the orchestrator.** The kind isn't part of the hold. The pre-judge that held the item (03:01Z, Claude Opus 5.5) checked the tag again and agreed with `sec:low`: dom0's LVM reading metadata a qube wrote is the qube-to-dom0 boundary that QSB-078 setup (a) covers, and the R4.3 devices file (#9421) is meant to close it. The workspace rule says kind follows the four grounds under the project's threat model, and rarity or a limited effect only lowers the priority. The body already says plainly that only denial of service on the added pool was shown. Changing the kind would also change the title and the template. Under the brief, the priority judges decide that, not a writer lane. The item's notes now record this critique for the orchestrator, because the pre-judge itself noted that no model family other than Claude has confirmed the tag.

## NON-BLOCKING

2. "safe because nobody has commented". **Accepted.** At 03:1xZ I checked again: the snapshot of 02:43:28Z still shows body sha256 `bf5b635c...`, 0 comments and no change since 14 Dec. `old_body_sha256` in the item makes the executor refuse the edit if the live body changed.
3. Keep actions separate from observations in steps 5 to 7. **Accepted.** Step 5 renames the volume group. Step 6 is one start and shutdown, with its observed result. Step 7 starts again, then creates or resizes. Actual now says the failures begin at step 7 and names only what was logged: start, extend (resize) and create return 1.
4. "until the compromised qube stops" overstates the recovery. **Accepted.** Only start recovery was logged (`ARM1 recovery start rc=0`). The summary now says qubes in the pool "start again after it stops", and Actual says the operations fail "while the other qube runs".
5. Lead with the symptom instead of the grounds. **Rejected.** The standing agreement (14 Dec) and the user's rule require a security item to state its grounds in its first lines. The grounds already end with the visible failure.
6. Distinguish #31 from the upgrade work. **No change.** The body links only #31, as the proposed and untested install-time fix. It doesn't mention the upgrade PR.
7. Keep one evidence fold. **Agreed, no change.**
8. The final links must point at the revision with the model list. **Accepted, done in the pipeline.** models_step.py writes the section, repoints both links and updates body_sha256 (a mechanical link fill a judge checks by hash). The item's notes ask for that run.

Choice: plan option B for the hold fix.
