# Council EXP-U49-02-FABLE-A2-pr, round 1 (prose, QubesOS/qubes-zfs), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut pr-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 25 s |
| reader pr-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |
| cut pr-body.md: openai/gpt-6.3-astra | 18 cuts applied, 0 not found | - | - | 43 s |
| reader pr-body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |
| cut commit-msg.txt: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 30 s |
| reader commit-msg.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## pr-title.txt

Cut text: `/srv/lanes/council/EXP-U49-02-FABLE-A2-pr/round-1/cut-pr-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a security fix for ZFS pool imports. It proposes excluding qube volumes from the import process.

2. Not stated.

3. It skips qube volumes during `zpool import`.

4. Not stated.

5. Which qube volumes are currently included, what security impact does that have, and how does the change distinguish them from legitimate pool devices?

6. None. The title is the only visible text.

7. Yes. I’d want to see the security impact demonstrated and confirm that legitimate pools still import. No “Testing and verification” section is visible here.

## pr-body.md

Cut text: `/srv/lanes/council/EXP-U49-02-FABLE-A2-pr/round-1/cut-pr-body.md` (18 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I reproduced this on Qubes OS 4.3.2: dom0 mounted" WITH "On Qubes OS 4.3.2, dom0 mounted"
- REPLACE "The problem needs ZFS in dom0, which is opt-in, and a user who runs `zpool import -a` there, for example for a backup pool." WITH "This requires ZFS in dom0 (opt-in) and a user running `zpool import -a` there, e.g. for a backup pool."
- REPLACE "Even a plain `zpool import` lists the pool from the qube's volume, and the dom0 kernel loads the pool configuration to do so." WITH "Even listing the qube's pool with `zpool import` makes the dom0 kernel load its configuration."
- REPLACE "The Qubes OS udev rules already set `DM_UDEV_DISABLE_DISK_RULES_FLAG=1` on qube volumes, so that udev doesn't probe them. `zpool import` doesn't look at that mark." WITH "Qubes OS sets `DM_UDEV_DISABLE_DISK_RULES_FLAG=1` on qube volumes to prevent udev probes, but `zpool import` ignores it."
- REPLACE "In the default search, libblkid picks the block devices that hold a ZFS label." WITH "By default, libblkid selects block devices with a ZFS label."
- REPLACE "The carried patch makes `zpool import` skip a block device before opening it if its udev entry has that flag set to 1. It also skips devices that udev hasn't processed yet and devices whose udev lookup fails." WITH "With this patch, `zpool import` skips block devices before opening them if the flag is 1, udev hasn't processed them yet or the udev lookup fails."
- REPLACE "It reads the mark the udev rules already keep, so there is no second list of allowed devices." WITH "It uses the existing udev mark instead of a second list of allowed devices."
- REPLACE "The check follows the udev mark, not who owns a device." WITH "The check follows the udev mark, not device ownership."
- REPLACE "The rules also mark every loop device and every LV named `vm-*`, so pools on those aren't found any more, not even with `-d`." WITH "The rules also mark all loop devices and LVs named `vm-*`, so even `-d` no longer finds pools on them."
- REPLACE "One read of qube volumes stays: in the default search, libblkid still probes block devices, qube volumes included, to find ZFS labels." WITH "By default, libblkid still probes block devices, including qube volumes, for ZFS labels."
- REPLACE "`zpool import -d /dev` doesn't use libblkid, and this change filters that scan too. But that scan shows devices by their kernel names (`sdc`, `dm-67`) instead of their stable names." WITH "The patch also filters `zpool import -d /dev`, which bypasses libblkid but shows kernel names (`sdc`, `dm-67`) instead of stable names."
- REPLACE "The tested tree is 9ace9833c825f3f210bc1726018041f86e544196, the tree of this PR." WITH "I tested this PR's tree, 9ace9833c825f3f210bc1726018041f86e544196."
- REPLACE "I tested in dom0 of Qubes OS 4.3.2 (kernel 6.18.66-2, qubes-core-dom0 4.3.53). It ran in a VM with QEMU disks, not on real hardware." WITH "I tested in Qubes OS 4.3.2 dom0 (kernel 6.18.66-2, qubes-core-dom0 4.3.53) in a VM with QEMU disks."
- REPLACE "The kernel-load check ran for the halted qubes' listing. For the running qubes the runs record the listing and the import. For the unprocessed LV they record the listing only." WITH "I checked kernel loads only when listing halted qubes' pools. For running qubes I checked listing and import; for the unprocessed LV, listing only."
- REPLACE "An import from a cache file worked, and so did a pool in a regular file with `-d <dir>`." WITH "Imports from a cache file and from a regular file with `-d <dir>` worked."
- REPLACE "A disk without device links was still listed, and so was a LUKS mapping set read-only with `blockdev --setro`." WITH "A disk without device links and a LUKS mapping set read-only with `blockdev --setro` were still listed."
- REPLACE "Only one thing changed: the same image file attached as a loop device was no longer listed." WITH "The only change was that the same image file was no longer listed as a loop device."
- REPLACE "The build log shows the commit before its message was reworded. The tree is the same." WITH "The build log predates the commit message change but shows the same tree."

### Reader

1. This prevents dom0 from importing ZFS pools stored on untrusted qube volumes. It uses the existing udev flag to exclude those devices from ZFS import searches, with some consequences for legitimate pools.

2. Users who install ZFS in dom0 and import all available pools can inadvertently mount a compromised qube's datasets in dom0. The description reports that this led to code execution as the dom0 user, even though the qube was halted.

3. The patch skips block devices marked for exclusion, devices udev hasn't processed yet and devices whose udev lookup fails. It applies the check across import search modes and leaves regular files alone. The default libblkid probe still reads qube volumes.

4. Qubes already marks the devices that shouldn't be probed. Reusing that mark avoids maintaining another device allow-list, which caused compatibility problems in lvm2.

5. I'd want to know whether the remaining libblkid probes are acceptable and whether switching to `/dev` would justify losing stable device names. I'd also check how users recover legitimate pools on loop devices or in environments without a udev database. The `#ISSUE` placeholder needs replacing.

6. I would have skimmed these sentences:

   > By default, libblkid selects block devices with a ZFS label.

   > With `-d` or `-s`, every device in the scanned directories is a candidate.

   > In both cases `zpool_open_func()` opens and reads each candidate.

   > Like the lvm2 fix for QSB-078 (qubes-lvm2 2a17e61), the fix lives in the package.

   > Written with AI assistance: Claude Fable 5.2 wrote and built the patch from a first version by Claude Opus 5.5, Claude Opus 5.5 tested it, reworded the commit message and wrote this text, GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 reviewed the patch, GPT 6.3 Astra and Gemini 4 Neon reviewed earlier versions of this text, and nothing was checked by hand.

7. Yes. The change affects which pools users can discover and import. I'd open it to see which legitimate storage configurations were tested, whether ordinary imports still work and what remains untested.

## commit-msg.txt

Cut text: `/srv/lanes/council/EXP-U49-02-FABLE-A2-pr/round-1/cut-commit-msg.txt` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Patch zpool import to skip" WITH "Skip"
- REPLACE "Devices that udev hasn't processed yet, and" WITH "Also skip devices udev hasn't processed yet or"
- REPLACE "devices it can't look up, are skipped too." WITH "can't look up."
- REPLACE "The rules also set the flag on every loop device and on LVs named" WITH "The rules also flag every loop device and LV named"

### Reader

1. A qube can create a ZFS pool that dom0 discovers and may import. The change keeps qube volumes out of ZFS pool discovery using existing Qubes udev rules.

2. In dom0, even listing available pools makes the kernel read metadata controlled by a qube. Running `zpool import -a` can mount datasets at paths the qube chooses.

3. Skip block devices with `DM_UDEV_DISABLE_DISK_RULES_FLAG=1`, devices udev hasn't processed, and devices whose udev lookup fails.

4. Qubes already sets this flag on qube volumes. The message explains the resulting exclusions but doesn't say why excluding all loop devices and `vm-*` LVs is preferable to a narrower check.

5. I'd check whether legitimate pools remain discoverable during boot, especially before the udev database is available. I'd also check whether the broader exclusions are acceptable and whether explicit image imports still work. The issue reference needs its actual number.

6. None. Each sentence contributed either the reason for the change, its mechanism, or a consequence for users.

7. Yes. I'd want to see normal pool imports tested alongside the exclusions, particularly during boot. There is no “Testing and verification” section in the supplied commit message.
