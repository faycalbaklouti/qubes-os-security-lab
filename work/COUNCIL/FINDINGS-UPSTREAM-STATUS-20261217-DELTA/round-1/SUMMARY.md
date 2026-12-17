# Council FINDINGS-UPSTREAM-STATUS-20261217-DELTA, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut delta.patch: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 40 s |
| reader delta.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## delta.patch

Cut text: `/srv/lanes/council/FINDINGS-UPSTREAM-STATUS-20261217-DELTA/round-1/cut-delta.patch` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The xenbits.xen.org web pages showed a bot check, so the Windows PV driver repositories were read over git." WITH "A bot check on the xenbits.xen.org web pages prompted a check of the Windows PV driver repositories over git."
- REPLACE "The [14 December snapshot](github-issues-2026-12-14.json) lists the issues the index linked that day and their states." WITH "The [14 December snapshot](github-issues-2026-12-14.json) lists the index's linked issues and their states."
- REPLACE "The check takes the issues the audit opened from the generated [submissions page](../../docs/submissions.md) and keeps a short list of `QubesOS/qubes-issues` issues opened by other people. A link to any other issue there fails it." WITH "For `QubesOS/qubes-issues`, the check reads the audit's issues from the generated [submissions page](../../docs/submissions.md) and keeps a short list of issues others opened. It rejects links to any other issue there."
- REPLACE "Proofs, audit notes and advisories may cite related upstream issues, and the mirrored `ops/`, `skills/` and `work/` trees aren't scanned." WITH "Proofs, audit notes and advisories may cite related upstream issues. The check skips the mirrored `ops/`, `skills/` and `work/` trees."

### Reader

1. This updates how the audit documents upstream status checks and issue link validation. It also separates the 14 December snapshot from the current instructions for maintaining the tracker.

2. Readers are told the Windows PV driver status relies on the mailing list alone. Tracker maintainers have to look in a dated status note for the current link rules, and that note omits the directories the check skips.

3. It records that the Windows PV driver repositories were checked over Git, moves the link rules next to the check instructions and names the three excluded directories. No executable code changes.

4. The bot check explains why Git was used. The reason for moving the link rules is implicit: they belong with the instructions for running the check rather than in a historical snapshot.

5. Did the Git checks succeed for every Windows PV driver repository, and do the corresponding status rows reflect those results? I'd also compare the documented exceptions and excluded directories against `check_index.py`.

6. I skimmed these unchanged sentences:

   > Mailed reports were checked in the list archives (lore.kernel.org, lists.xenproject.org, lists.freedesktop.org, mail.coreboot.org) and in the audit's inbox.

   > To recheck that the patch groups apply in the correct order to **copied remote snapshots without changing source trees**, run `python3 verification/maintainer-triage/check_series.py --scratch /srv/qubes-lab/runs` on the AWS lab; it records full patch/source hashes and detects ordering conflicts, **not** compilation or functional correctness.

   > [Patch 26's real-source regression](../../reproducers/fourth-pass/userspace-xenstored-guid-pacat/verify_m2_01_real_source.py) is a separate, runnable example of a limited but honest before/after test.

7. There is no “Testing and verification” section in the supplied text. I'd open one if it documented the Git checks, since that is the factual change I'd most want to confirm.
