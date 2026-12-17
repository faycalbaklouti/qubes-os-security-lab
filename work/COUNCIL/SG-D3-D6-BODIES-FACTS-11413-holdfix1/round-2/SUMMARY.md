# Council SG-D3-D6-BODIES-FACTS-11413-holdfix1, round 2 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 45 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 23 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/SG-D3-D6-BODIES-FACTS-11413-holdfix1/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- DELETE ", as in the secondary-storage guide"
- REPLACE "LVM also has to see some volume group" WITH "LVM must also see a volume group"
- REPLACE "Create a qube in the new pool, then start it and shut it down. This works." WITH "Create, start and shut down a qube in the new pool. All three succeed."
- REPLACE "This first start still works." WITH "The first start succeeds."
- REPLACE "It also repairs a system that already has the pool." WITH "It also works if the pool already exists."
- REPLACE "creates an empty `/etc/lvm/devices/system.devices` at install time when the file is missing." WITH "creates an empty `/etc/lvm/devices/system.devices` at install time if missing."

### Reader

1. On Qubes OS 4.3.2, a Btrfs installation can leave dom0's LVM reading metadata from qube-controlled disks. If the user later adds an LVM thin pool, a compromised qube can make that pool unavailable.

2. Users with this uncommon storage setup can lose the ability to start, create or resize qubes in the added pool while the compromised qube runs. The report demonstrates denial of service, not access to other qubes' data.

3. QubesOS/qubes-anaconda-addon#31 proposes creating an empty LVM devices file at installation if none exists.

4. The installer currently leaves Btrfs installations without that file, and LVM doesn't always create it when the second pool is added. Creating it at installation avoids relying on that later behavior.

5. I'd want to see the actual installer PR tested on a fresh Btrfs installation, confirmation that adding and using legitimate secondary storage still works, and clarification of how existing installations are handled.

6. I would have skimmed these sentences:
   - “This is setup (a) of [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt).”
   - “Written with AI assistance: AI models found the problem, ran the steps and wrote this text, and no person re-ran them by hand.”

7. Yes. The report explicitly says the proposed PR hasn't been built or tested. I'd open the section to see what the separate empty-file experiment established and what remains unverified.

## title.txt

Cut text: `/srv/lanes/council/SG-D3-D6-BODIES-FACTS-11413-holdfix1/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Btrfs installs have no LVM devices file" WITH "Btrfs installs lack an LVM devices file"

### Reader

1. A Qubes installation on Btrfs lacks an LVM devices file. This lets a qube block an LVM storage pool added after installation.

2. Users who install Qubes on Btrfs and later add an LVM pool can have a qube prevent them from using that pool.

3. Not stated.

4. Not stated.

5. I'd ask what access the qube needs, what “block” means in practice, and whether the proposed fix preserves access to existing pools. I'd also ask what justifies the security classification beyond denial of service.

6. None. I read the entire title.

7. Yes, if available. I'd want to see the observed failure and whether the fix lets users add and use an LVM pool normally. No testing section is visible here.
