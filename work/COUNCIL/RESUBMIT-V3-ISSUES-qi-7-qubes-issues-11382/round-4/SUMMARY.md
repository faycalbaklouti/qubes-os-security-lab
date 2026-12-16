# Council RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11382, round 4 (issue, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 21 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 25 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11382/round-4/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "With the ext4 label `aem/../../../lib`, AEM accepts the USB stick but fails to unseal, so no secret is shown." WITH "With the ext4 label `aem/../../../lib`, AEM fails to unseal and shows no secret."
- REPLACE "After the disk is unlocked" WITH "After disk unlock"
- REPLACE "I reproduced this in a Fedora 41 VM with an emulated TPM 2.0, without booting Qubes OS." WITH "Reproduced in a Fedora 41 VM with an emulated TPM 2.0, without booting Qubes OS."
- REPLACE "`anti-evil-maid-unseal` only checks that the label starts with `aem`" WITH "`anti-evil-maid-unseal` checks only for the `aem` prefix"
- REPLACE "Before it unseals, it saves the rest of the label for the sealing service" WITH "Before unsealing, it saves the label suffix for the sealing service"

### Reader

1. AEM accepts a USB partition label that redirects the sealing service outside its intended directories. Even though unsealing fails, the service later mounts the stick over `/usr/lib` and writes the freshness token to `/var/lib`.

2. AEM users who boot with a relabelled stick and unlock the disk despite seeing no secret can end up with the stick mounted over a system directory. The report reproduced this in a Fedora VM, not on a running Qubes system.

3. QubesOS/qubes-antievilmaid#49 checks the label during installation, sealing and unsealing.

4. The current prefix check accepts a label whose suffix the sealing service later uses to construct paths. The text doesn't explain why all three checks are necessary or which labels remain valid.

5. I'd check that the fix accepts existing legitimate labels, rejects invalid ones before saving the suffix, and prevents both the mount and the misplaced token write. I'd also ask whether the same behavior occurs during an actual Qubes boot.

6. I would have skimmed these sentences:
   - “Upstream main has the same code.”
   - “The scripts, per-boot logs and full serial consoles are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/188922135a5ae3c132b8f35b8982ab7b86999a52/proofs/QubesOS__qubes-antievilmaid__49/README.md).”
   - “Written with AI assistance: AI models found the bug, ran the test in a VM and wrote this text, and nobody checked it by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines from the stock boot” to see whether the logs confirm the actual mount destination and token write after unsealing failed.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11382/round-4/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. Anti Evil Maid mounts its USB stick over `/usr/lib` when the stick has a particular label. The label contains `..` path components that appear to take the mount outside its intended directory.

2. Users of Anti Evil Maid with a USB stick labeled `aem/../../../lib` lose access to the original contents of `/usr/lib` while the stick is mounted there.

3. Not stated.

4. Not stated.

5. Who controls the USB label? Which system's `/usr/lib` gets covered, and what happens during boot? Does the proposed fix preserve support for legitimate labels?

6. None.

7. Yes. I'd want to see the actual mount point before and after the fix, plus a successful boot with a normally labeled stick. No testing section is visible in the supplied title.
