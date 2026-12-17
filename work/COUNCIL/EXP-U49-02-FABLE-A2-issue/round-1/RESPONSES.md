# Responses, EXP-U49-02-FABLE-A2-issue round 1

Written 2026-12-17 by anthropic/claude-opus-5-5 in lane EXP-U49-02-FABLE-A2. Critic for the cut pass and the reader test:
openai/gpt-6.3-astra, another family than the author; council.py accepts a critic only when every answering model matches
the one it asked, so GPT 6.3 Astra itself answered both calls for both files. Result: clean, 0 open reader points.

The text after this round is the cut text with the two changes marked below (one restored clause, one deleted sentence).
Round 2 runs on that exact text.

## issue-title.txt

| Point | Outcome |
|---|---|
| 0 cuts | Title unchanged. |
| Reader: conditions, boundary, impact and fix not in the title | The body answers them (Brief summary: attacker, precondition, what was shown; Expected behavior: the QSB-078 rule). A title can't carry them; no change. |

## issue-body.md, cuts

| Cut | Outcome |
|---|---|
| "The problem affects only systems where the user installed ZFS in dom0, which is opt-in." -> "This requires ZFS in dom0, which is opt-in." | Accepted. |
| "The qube may be halted. I reproduced this on Qubes OS 4.3.2 with zfs 2.4.4-1, where the dom0 user's next `qvm-ls` ran ..." -> "On Qubes OS 4.3.2 with zfs 2.4.4-1, the dom0 user's next `qvm-ls` ran ..." | Accepted in part. "The qube may be halted." stays out: "a halted qube" in the same sentence shows it. "I reproduced this on ..., where" is restored, because it states what was shown, one of the four security grounds that must open a sec item; without it style-check fails (`FAIL security-grounds: ... missing: what was shown`, checks/style-issue.txt before the fix). |
| Reboot sentence without ", and not the qube's pool" | Accepted: "only" already says it. |
| "In the tests, with the test qubes halted," -> "With the test qubes halted," | Accepted. |
| Proof sentence -> "Logs at PROOF_URL also cover zfs 2.4.5-1, qubes on a ZFS storage pool and running qubes." | Accepted. |
| Fold note -> "The script used `set -x` to prefix commands with `+` and also ran `zpool status`." | Accepted. |

## issue-body.md, reader

| Point | Outcome |
|---|---|
| Answer 6: "A shell that ran `qvm-ls` before keeps using `/usr/bin/qvm-ls`, so it needs a new one." | Deleted. It holds no required fact: step 6 still says "In a new dom0 terminal", which is what the traced run did (a fresh login shell, facts-issue.md step 6). |
| Answer 6: the Actual behavior sentence | Kept. It is what the steps show (what was shown, a security ground) and the template's Actual behavior heading needs it. |
| Answer 6: the disclosure sentence | Kept; the disclosure always stays. |
| Answer 5: which component should enforce the exclusion, and whether the user's pools stay discoverable | The PR answers both (the check sits in qubes-zfs; the user's pools on a disk, a LUKS mapping, an LV and a zvol were listed and imported). The issue stays short; the PR's `Fixes QubesOS/qubes-issues#N` line links the two on GitHub, so the issue needs no pointer and no edit after the PR is open. No change. |
| Answer 5: whether the workaround covers every storage configuration | The workaround paragraph already says that pools on zvols aren't found that way. No change. |
| Answer 5: PROOF_URL | The publisher replaces it with the proof page permalink. |
| Answer 7: no Testing and verification section | An issue uses the template's six headings; the fold carries the decisive trace and the proof page the logs. No change. |
