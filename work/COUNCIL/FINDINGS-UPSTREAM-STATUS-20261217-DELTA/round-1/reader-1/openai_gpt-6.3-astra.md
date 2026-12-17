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
