# Plan: body of QubesOS/qubes-issues#11401

Author: anthropic/claude-fable-5-2. Title, unchanged: "qvm-backup-restore: a crafted backup header keeps scrypt busy for hours before the passphrase is checked [bug:low]".
State: open; labels C: core, P: minor, needs diagnosis, pr submitted, affects-4.3. No comments. Our PR QubesOS/qubes-core-admin-client#545 is open and closes #11383, #11401 and #11402.

## Problem
The posted summary opens with "Split out of #11383" and code, and its Expected describes the fix. Its evidence note says there was no live restore, but the bare-metal run of the PR has one. "For hours" in the title was never measured.

## Facts and where each goes (V visible, X dropped)
- V summary: a backup file can keep a restore computing for as long as its header asks, before anything in the file has been authenticated; the user sees only "Checking backup content...". It takes someone who can write the backup file. Nothing is decrypted or restored: a denial of service only, which Qubes doesn't count as a security issue.
- V steps (2): the 207-byte forged header and the two `scrypt dec` commands of the posted body. I ran them again as written on 14 Dec (scrypt 1.3.2).
- V expected: the restore refuses such a header at once, as scrypt does by itself without `-f`.
- V actual: with `-f` still running when `timeout` stops it after 30 s (rc=124); without `-f` "Decrypting file would take too much CPU time" (rc=1).
- V cause: the restore runs `scrypt dec -f` on the header before it has authenticated anything; `-f` skips scrypt's own limits. The flag was added for #4683 (commit 89ee493), so it can't just be removed. One permalink: restore.py line 316 at the commit of v4.3.36.
- V live result: on bare-metal R4.3.2, `--verify-only` on a real backup whose header declares p=2^14 was still at "Checking backup content..." when the test stopped it after 60 s (the test record of the PR, tracker 62208869).
- V duration: no run was left to finish. With p=2^8 the first command took 12 s here, and each doubling of p doubled the time (0.75, 1.47, 2.93, 5.98, 12.01 s for p=2^4 to 2^8, scratch-11401/time-p.log). At that rate p=2^24 takes about nine days. This is an inference, marked as one; the reader can check it by changing `1 << 24` to `1 << 8` in step 1.
- V fix: QubesOS/qubes-core-admin-client#545, which also covers #11383 and #11402.
- X the probe table and the unit-test links of the posted body; the description of the fix; the log line of the bare-metal run (its last clause, "scrypt processes still running at the end: 0", reads as if scrypt never ran); `--paranoid-mode`, which the body doesn't claim.

## Options
A. Keep the standalone scrypt steps (they need no Qubes system and isolate `-f`) and give the dom0 run as one sentence with its link.
B. Make the dom0 run the steps (a real backup, the crafting script and `qvm-backup-restore --verify-only`).
C. Both as steps.

Trade-offs: B shows the real tool, but its header (p=2^14) keeps a restore busy for minutes, not hours, and the reader needs a backup and a script for a P: minor issue. C doubles the steps.

## Which one the maintainers would prefer: A
- https://github.com/QubesOS/qubes-issues/issues/11042: maintainers ask for steps they can follow one by one; ISSUES.md s.2: a command with its output is what correlates with a fix.
- SECURITY-WRITING.md s.5: "we do *not* classify mere denial-of-service (DoS) attacks as affecting the *security* of Qubes OS", so the summary says denial of service and makes no security claim.
- ben-grande, 12 Dec (AGENTS.md 7d): the PR explains, the issue points.

## Model line
Finding by unknown, verification by Claude Opus 5.5 (record) and Claude Fable 5.2 (I ran the steps again and timed scrypt), review by this council's critics, text by Claude Fable 5.2.

## Choice
A.

## Decision after round 1 (Claude Opus 5.5, 15 Dec)
Round 1: blocking (GPT 6.3 Astra 4, Gemini 4 Neon 4, Claude Opus 5.5 1). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11401/round-1/RESPONSES.md.
- Option B, in a smaller form than this plan expected: the bare-metal dom0 run of 14 Dec (restore-steps.perf2bm.log) runs `qvm-backup-restore --verify-only` on a backup of two files, so the steps need no real backup. scrypt without `-f` stays as the comparison step.
- The old steps (p=2^24) don't reproduce in a dom0: scrypt fails at once with "Cannot allocate memory" (time-p-dom0.log). The timing on the non-Qubes build host and the earlier test record are no longer cited.
- Duration: measured 21 s, 85 s and 335 s for p=2^10, 2^12 and 2^14 in dom0; the extrapolation to p=2^18 is marked as one.
- Corrections to this plan: the PR state ("not reviewed" isn't in the record); "minutes, not hours" for option B was an estimate, and the run measured 335 s.

## Decision after round 2 (Claude Opus 5.5, 15 Dec)
Round 2: blocking (GPT 6.3 Astra 4, Gemini 4 Neon 1, Gemini 4 Carbon 2). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11401/round-2/RESPONSES.md.
- B stays. No memory figure; the timing is "roughly proportional in these three runs", the estimate states its assumption.
- One permalink (line 316) with the reason for `-f` from its commit (#4683); the full-restore inference is gone, and the one limitation says what was tested.
- The excerpt under Actual shows only the two commands and their output; the fold is unchanged.
- The proof folder now holds the dom0 run that the body cites (script, raw log, README) and is linked with the token TRACKER_SHA.

## Decision after round 3 (Claude Opus 5.5, 15 Dec)
Round 3: incomplete, one valid critique (GPT 6.3 Astra 2 blocking, both on the proof folder). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11401/round-3/RESPONSES.md.
- The proof README states the one package `rpm -V` checked, and says the script is the record of what ran, not a tool to reuse.
- Body: "several minutes" in the summary; the denial-of-service sentence rests on the rejection the run shows; the run's timing is told as a run; one referent per pronoun.
- Round 4 is the last regular round.

## Decision after round 4, first attempt (Claude Opus 5.5, 15 Dec)
Round 4 was incomplete (one valid critique, GPT 6.3 Astra 2 blocking); answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11401/round-4-attempt-1/RESPONSES.md. The summary no longer claims a read order, the README describes the test file as invalid on purpose and warns before the invocation. Round 4 runs again on this text.

## Decision after round 4 (Claude Opus 5.5, 15 Dec)
Round 4: blocking (3 valid critiques; GPT 6.3 Astra 1 blocking point, on the proof README). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11401/round-4/RESPONSES.md.
- The README tells readers not to run the script, because its cleanup can delete unrelated files, and to use the issue's steps; the script and the log stay unchanged as the record.
- Body: one claim per sentence in the summary; scrypt's refusal is told without a timing the run didn't measure; the link to line 316 carries only the launcher; the 2^18 estimate says it wasn't tested.
- Four rounds are done, so round 5 is the arbiter round. Points still open from my side: "Fix:" against "Proposed fix:" (GPT) and the verification attribution (Neon).

## Decision after round 5, the arbiter round (Claude Opus 5.5, 15 Dec)
Round 5: blocking (3 valid critiques; Gemini 4 Neon and Gemini 4 Carbon 1 blocking point each, the same one). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11401/round-5/RESPONSES.md.
- The arbiters rule that maintainers would keep "Fix:" and the verification attribution; both stay.
- Their one blocking point, the README's KSM sentence that fails the style check, is fixed as they ask; the style check now runs on the README and the body before each round.
- Round 6 is a confirmation round on these three README edits and one body sentence.

## Decision after round 6, the confirmation round (Claude Opus 5.5, 15 Dec)
Round 6: clean (3 valid critiques, 0 blocking points; GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon all "ready"). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11401/round-6/RESPONSES.md; no point applied, so body.md and the proof README are the round 6 artifacts byte for byte.
- Final. The judge publishes proof-for-publish/QubesOS__qubes-issues__11401 and replaces TRACKER_SHA in body.md with that tracker commit; nothing else changes.
- The body keeps its own steps although our PR #545 is open: the PR fixes three issues (#11383, #11401, #11402), so each issue keeps the run that shows its own symptom, and the cause and fix stay in the PR.
