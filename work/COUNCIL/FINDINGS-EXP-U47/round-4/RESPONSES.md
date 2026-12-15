# FINDINGS-EXP-U47, round 4 responses (prose)

Revision author: anthropic/claude-opus-5-5 (ai-gateway-anthropic route), 15 Dec 2026 14:15-14:30 UTC. No Gemini model wrote any page text.

State of this round: `RESULT: incomplete`. One valid critique: openai/gpt-6.3-astra (blocks submission, 3 blocking points). ai-gateway/gemini/gemini-4-neon and ai-gateway/gemini/gemini-4-carbon both hit the 900 s critic limit after their routing lines, with no review. With round 3 (only Gemini 4 Neon valid), the last two rounds each had one valid critic from a different family. Round 5 is the arbiter round the council skill prescribes after round four; its question lists every open point and asks which side the maintainers would take.

Size against the round-4 input (`git diff --no-index --shortstat`, visible words):

| Page | Change | Words |
|---|---|---|
| audit notes | 6 insertions, 6 deletions | 2512 -> 2523 |
| IDE proof | 1 insertion, 1 deletion | 1879 -> 1898 |
| LSI proof | 3 insertions, 3 deletions | 2006 -> 2032 |
| fuzzing campaign | 3 insertions, 3 deletions | 1455 -> 1472 |

Reason for the growth: two points asked for a qualifier (the skipped disk-geometry cases, what the statistics script made) and one for a definition (PRD).

## GPT 6.3 Astra, blocking

1. "`11326c` removes all three variants" on 9.0.2. Accepted. `matrix-70runs.txt`: on 9.0.2 the eject reproducer is clean on all four builds (shipped, `+0019`, `+0019+fixes`, reverted); eject + clock and single-step fail on shipped, `+0019` and reverted, and are clean with `11326c`. The Fix state now says: "On 9.0.2, tracker patch `11326c` removes the use-after-free from the two reproducers that show it there. The eject reproducer is clean on 9.0.2 with and without it." The master and 11.1.3 sentence ("The prototype removed all three variants, and its revert brought them back") stays, because there all three reproducers fail without the fix.
2. "every case of three QEMU tests still passes". Accepted. `hd-geo-test-with-fix.txt` has the TAP plan `1..10`, 10 `ok` lines and "# QTEST_QEMU_IMG not set or qemu-img missing; skipping hd-geo/override/* tests"; the other two test logs have no skip. Now: "With the prototype fix, three QEMU tests still pass on master: the 3 cases of the LSI fuzz regression test, the 6 CD-ROM boot cases and the 10 disk geometry cases. The disk geometry test skipped its override cases, which need `qemu-img`."
3. "Every job ran its full budget", "no job reported a hang, a timeout, a sanitizer error or an out-of-memory stop", "as the script wrote them". Accepted. `harness/campaign-stats.py` prints only the two tables (one row per job and host, runs of two waves summed) and a per-host total line; "normal" means an end record and a wall time under the budget plus 300 s per wave, with no exit-status check; the "crash", "timeout" and "oom" columns count saved artifacts. The file's title, notes, `## Totals` section and last line are not script output. The campaign lead now says: "Only one fuzzing job saved crashing inputs ... No other job saved a crashing, timeout or out-of-memory input for the IDE, PCI passthrough, Xen platform or LSI SCSI devices ... In the statistics, the fuzzing time of every row reaches its budget." (Checked: every one of the 20 rows has fuzz time s at or above budget s.) The paragraph under "What ran" says the script made the two tables and their subtotals, and "Everything else in the file, including the totals and the last line, was added afterwards." The Files row says "two tables from `harness/campaign-stats.py` with text added around them". The audit page's clean sentence now reads "PCI passthrough got 10.7 job-hours of fuzzing and the Xen platform device 5.8, and no job saved a crashing, timeout or out-of-memory input for either." The copied `campaign-stats.md` stays byte for byte (round-2 answer 5, which Astra's CHOICE keeps).

## GPT 6.3 Astra, non-blocking

1. "that QEMU is the qube's own stubdomain". Accepted: "that QEMU runs in the qube's own stubdomain".
2. "Only an HVM that keeps an emulated IDE disk after boot can reach the bug". Accepted: "The bug needs an emulated IDE hard disk that is still plugged in, for example in an HVM that boots its own kernel." (the IDE proof's own wording: "only while an emulated IDE hard disk is plugged in").
3. "Since 14 December 2026 this audit sends upstream only verified security fixes". Rejected. The sentence states this audit's own rule, set by the person who runs it on 14 December 2026 and recorded in the lane brief ("Non-security submissions are stopped (user decision, 14 Dec)"). It answers the first question a QEMU or Qubes reader has about two confirmed upstream bugs: why no upstream report exists. The results table gives each finding's destination but not that reason.
4. "source review | clean" in the results row. Accepted: removed. The source-review results stay in their own section, with the patch 0005 and 0007 results above it.
5. "single-PRD" and "PRD entries" without a definition. Accepted. The audit page avoids the term: "a TRIM reproducer with one large DMA buffer", "a TRIM with one large DMA buffer", "With one DMA buffer of 16 KiB". The IDE proof defines it before its first use: "A PRD entry (physical region descriptor) names one buffer in the DMA list that the qube gives the controller."
6. "No QEMU process ran in dom0 during the check." Accepted: "The process check found no QEMU process in dom0." (`live-lab-default-hvm-boot.log` line 72: `dom0_qemu_procs=0`).
7. "a row of a job that ran in two waves adds up both runs". Accepted: "because four rows each combine the two runs of a job that ran in two waves".
8.-10. Round-3 answers and claims table hold. Agreed; kept.

CHOICE (keep the copied statistics with the correction beside the link, the eight-row claims table, both prototypes unpublished, the four pages and `bug:low`): agreed.

## Changes no point asked for

- Audit page: the new clean sentence drew a style-check S11 warning (two parentheticals in one sentence) and was recast without them.

## Checks after this revision

- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures on all four pages; the one WARN per page is S6 on the `Models used:` line.
- `render_md.py --check`: 0 errors, 0 warnings on all four pages.
- The `Models used:` lines are unchanged: round 4's only valid critic, GPT 6.3 Astra, is already named.
