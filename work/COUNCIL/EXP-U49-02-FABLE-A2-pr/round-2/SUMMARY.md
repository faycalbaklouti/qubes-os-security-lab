# Council EXP-U49-02-FABLE-A2-pr, round 2 (prose, QubesOS/qubes-zfs), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut pr-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 27 s |
| reader pr-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut pr-body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 43 s |
| reader pr-body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 107 s |
| cut commit-msg.txt: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 25 s |
| reader commit-msg.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## pr-title.txt

Cut text: `/srv/lanes/council/EXP-U49-02-FABLE-A2-pr/round-2/cut-pr-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This PR changes how `zpool import` handles qube volumes. The title labels it a medium-priority security fix.

2. Not stated.

3. It skips qube volumes during `zpool import`.

4. Not stated.

5. Which volumes does this exclude, how are they identified, and could the exclusion prevent legitimate pools from being imported? What security impact was demonstrated?

6. None.

7. Yes. I’d want to see the original failure and confirmation that legitimate pools still import. No testing section is visible in the supplied text.

## pr-body.md

Cut text: `/srv/lanes/council/EXP-U49-02-FABLE-A2-pr/round-2/cut-pr-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I reproduced this on Qubes OS 4.3.2: dom0 mounted" WITH "On Qubes OS 4.3.2, dom0 mounted"
- REPLACE "The problem requires ZFS in dom0 (opt-in) and a user running `zpool import -a` there, e.g. for a backup pool." WITH "This requires ZFS in dom0 (opt-in) and a user running that command, e.g. for a backup pool."
- REPLACE "The check uses the existing udev mark instead of a second list of allowed devices." WITH "Reusing the udev mark avoids a second list of allowed devices."
- REPLACE "The check follows the udev mark, not device ownership." WITH "The check ignores device ownership."
- REPLACE "Without the udev database, for example in a chroot, a scan skips every block device." WITH "Without the udev database (e.g. in a chroot), scans skip all block devices."
- REPLACE "I tested this PR's tree, 9ace9833c825f3f210bc1726018041f86e544196." WITH "Tested tree: 9ace9833c825f3f210bc1726018041f86e544196."
- REPLACE "I wrote a pool to each test volume. The volumes belonged to two halted qubes, one on the default LVM pool and one on a ZFS storage pool." WITH "I wrote a pool to each test volume. Two belonged to halted qubes, one on the default LVM pool and one on a ZFS storage pool."
- REPLACE "The only change was that the same image file, attached as a loop device, was no longer listed." WITH "The only change: the same image file was no longer listed when attached as a loop device."
- REPLACE "The build log predates the commit message change but shows the same tree." WITH "The build used the same tree before the commit message changed."

### Reader

1. This PR keeps dom0’s ZFS import tools from treating qube volumes as trusted storage. It uses the existing Qubes udev rules to identify devices to skip, at the cost of excluding some legitimate pools too.

2. Users who install ZFS in dom0 and run `zpool import -a` can inadvertently mount a compromised qube’s filesystem over a dom0 directory and run code supplied by that qube. Even listing available pools exposes the dom0 kernel to the qube’s pool configuration.

3. `zpool import` skips block devices marked by Qubes, devices udev hasn’t processed yet and devices whose udev lookup fails. This applies to explicit searches as well as the default search. Regular files remain usable. The default libblkid scan still probes qube volumes for labels.

4. Qubes already marks devices that shouldn’t be probed. Reusing that information avoids maintaining another device allow-list, which caused compatibility problems in lvm2.

5. I’d want to settle whether the remaining libblkid probes are acceptable before merging. I’d also check whether the loss of explicit imports from loop devices and `vm-*` LVs is acceptable, how recovery works without a udev database, and whether the change belongs upstream or should remain a Qubes packaging patch. The issue reference still contains `#ISSUE`.

6. I would have skimmed these sentences:

   > The check ignores device ownership.

   > Written with AI assistance: Claude Fable 5.2 wrote and built the patch from a first version by Claude Opus 5.5, Claude Opus 5.5 tested it, reworded the commit message and wrote this text, GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 reviewed the patch, GPT 6.3 Astra and Gemini 4 Neon reviewed the text, and nothing was checked by hand.

7. Yes. The change affects storage discovery and deliberately excludes some previously usable devices. I’d want to see which legitimate pool configurations were tested and what the before-and-after results establish about the remaining libblkid probes.

## commit-msg.txt

Cut text: `/srv/lanes/council/EXP-U49-02-FABLE-A2-pr/round-2/cut-commit-msg.txt` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "lists that pool. Even this listing makes the kernel read the pool's" WITH "lists the pool. That alone makes the kernel read the pool's"
- REPLACE "zpool import -a imports the pool and mounts its datasets" WITH "zpool import -a imports it and mounts its datasets"
- REPLACE "The Qubes OS udev rules set this" WITH "Qubes udev rules set this"
- REPLACE "Without the udev database, a scan skips every" WITH "Without the udev database, scans skip every"

### Reader

1. A qube can put a ZFS pool on its own volume and have dom0 discover it during a pool scan. The change excludes qube volumes from discovery using an existing udev flag.

2. In dom0, even listing available pools makes the kernel read metadata supplied by a qube. An administrator running `zpool import -a` can also end up mounting datasets at paths the qube chooses.

3. Skip block devices with `DM_UDEV_DISABLE_DISK_RULES_FLAG=1`, along with devices that udev hasn't processed or can't look up.

4. Qubes already sets that flag on qube volumes. The trade-off is that discovery also skips all loop devices and LVs named `vm-*`, and skips every block device if the udev database is unavailable.

5. I'd check that legitimate pools still import during early boot, when udev may not be ready. I'd also check that the documented `-d <dir>` workaround works and that the issue reference is filled in.

6. None. The compatibility paragraph is worth reading in full.

7. Yes. I'd want to see the before and after results for both pool listing and automatic import, plus a normal boot with a legitimate pool. The commit message has no such section.
