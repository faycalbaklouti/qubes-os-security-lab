# Council SG-D3-D6-BODIES-FACTS-11413, round 2 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/SG-D3-D6-BODIES-FACTS-11413/round-2/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- DELETE ", an LVM pool together with a non-LVM pool"
- REPLACE "The attacker has to know or guess the name of the user's volume group." WITH "The attacker must know or guess the user's volume group name."
- REPLACE "I showed only denial of service on the added pool, not access to other qubes' data." WITH "I showed denial of service on the added pool, not access to other qubes' data."
- REPLACE "I ran these steps in a virtual machine, on a fresh Qubes OS 4.3.2 install from the official ISO with the Btrfs layout (lvm2 2.03.25-4.fc41)." WITH "I tested a fresh Qubes OS 4.3.2 Btrfs install from the official ISO in a VM (lvm2 2.03.25-4.fc41)."
- REPLACE "Full logs are on the [proof page]" WITH "Full logs: [proof page]"

### Reader

1. On Qubes OS 4.3.2 installed with Btrfs, dom0 can read LVM metadata controlled by a compromised qube. If the user later adds an LVM thin pool on another disk, the compromised qube can make that pool unavailable by matching its volume group name.

2. Users with this mixed storage setup can lose the ability to start, create or resize qubes in the added pool until the compromised qube stops. The report demonstrates denial of service, not access to other qubes' data.

3. The proposed installer change creates an empty `/etc/lvm/devices/system.devices` if the file is missing. The author tested the effect of creating that file manually, but hasn't built or tested the proposed PR.

4. The installer currently leaves Btrfs installations without a devices file, and `pvcreate` won't create one if it already sees a volume group. Creating the file at installation avoids relying on what LVM sees when the user adds storage later.

5. I'd check that the actual installer change produces the intended file on a fresh Btrfs installation, that adding legitimate secondary storage still works, and that existing LVM installations retain their device lists. I'd also ask how existing Btrfs installations will receive the fix.

6. I skimmed these sentences:
   - “The R4.3 LVM devices file is meant to prevent this (#9421).”
   - “This is setup (a) of [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt).”
   - “Written with AI assistance: AI models found the problem, ran the steps and wrote this text, and no person re-ran them by hand.”

7. Yes. I'd want to see the evidence that the empty devices file prevents the failure while still allowing normal use of the added pool. The distinction between testing the workaround and testing the installer PR matters here.
