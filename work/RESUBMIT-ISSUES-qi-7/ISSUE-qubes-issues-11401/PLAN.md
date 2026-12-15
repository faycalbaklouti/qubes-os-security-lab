# Plan: body of QubesOS/qubes-issues#11401

Author: anthropic/claude-fable-5-2. Title, unchanged: "qvm-backup-restore: a crafted backup header keeps scrypt busy for hours before the passphrase is checked [bug:low]".
State: open; labels C: core, P: minor, needs diagnosis, pr submitted, affects-4.3. No comments. Our PR QubesOS/qubes-core-admin-client#545 is open, not reviewed, and closes #11383, #11401 and #11402.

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
