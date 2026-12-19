# qubes-issues#11401: backup verification spends minutes on a crafted scrypt header

Issue: https://github.com/QubesOS/qubes-issues/issues/11401. The fix was part of https://github.com/QubesOS/qubes-core-admin-client/pull/545 until 16 December, when that pull request was narrowed to the fix for qubes-issues#11402. No pull request fixes this issue now.

`qvm-backup-restore --verify-only` checks the backup header with `scrypt dec -f`. The scrypt header of `backup-header.hmac` can ask for a large cost, and the verification then keeps a dom0 core busy until scrypt finishes. Only then does the tool reject the backup.

## What was run

Don't run this script. Its cleanup can delete unrelated files. Use the steps in the issue instead. The script `restore-steps.sh` is kept as the record of what ran, and it was started as `restore-steps.sh 14 10 12`. Its output is `restore-steps.raw.log`, unedited. The last line of that log, `script rc=0`, was added by the command that started the script.

The script works in a scratch directory. For each value of `p` it builds a backup that holds only a plain header and a deliberately invalid HMAC file, `backup-header.hmac`. The scrypt header of that file asks for `logN=14 r=8` and the given `p`. Then the script times `qvm-backup-restore --verify-only` on that backup. After the first value it also runs scrypt without `-f` on `backup-header.hmac`.

## Result

| `p` | Time of `qvm-backup-restore --verify-only` | Result |
|---|---|---|
| 2^10 | 21.4 s | "Corrupted backup header (hmac verification failed)", exit 1 |
| 2^12 | 1 min 24.9 s | the same |
| 2^14 | 5 min 34.6 s | the same |

Each time is wall-clock time, and 97 to 99 % of it was user CPU time. Without `-f`, scrypt refused the 2^14 `backup-header.hmac` with "Decrypting file would take too much CPU time" (rc=1).

## Environment

The machine ran Qubes OS 4.3.2 on bare metal with an Intel Xeon E-2386G, and dom0 had 3875 MiB of RAM with KSM off. The admin client was at 4.3.36 (`qubes-core-admin-client` and its Python library). `rpm -V python3-qubesadmin` reported no changes before or after the run. scrypt was at 1.3.3. The run was on 14 Dec 2026. The script removed its scratch directory at the end.

The run doesn't cover a full restore or a backup read from a qube.

Models used: verification by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.

<!-- models: QubesOS/qubes-issues#11401 -->
## Models used for each step of QubesOS/qubes-issues#11401

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5 (scrypt probe, 12 Dec); the 14 Dec bare-metal run of these exact steps by Claude Opus 5.5 with a script by Claude Fable 5.2 (proof README) |
| review | earlier pre-posting review unknown (RESUBMIT-ATTRIB); this lane's council: round 1 plan critique by GPT 6.3 Astra, round 2 cut-only edits and reader by GPT 6.3 Astra |
| text | Claude Fable 5.1 (clean-context writer, prose_writer.py), cut-only edits by GPT 6.3 Astra (council); fact sheet, plan, small author fixes and restorations by Claude Opus 5.5 (this lane) |
| kind judgement | Claude Opus 5.5 and GPT 6.3 Astra (SEC-KIND-SWEEP-20261214, as that lane is configured; kept bug:low) |
<!-- /models: QubesOS/qubes-issues#11401 -->
