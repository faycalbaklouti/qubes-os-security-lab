# Council RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11382, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 43 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 19 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 2 | not stated: 2, 3 | 25 s |

RESULT: blocking (2 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11382/round-2/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- DELETE "Anti Evil Maid accepts a USB stick with a crafted label at boot, and its sealing service then mounts the stick over /usr/lib."
- REPLACE "the unseal step accepts the stick and only fails to unseal, so no secret is shown." WITH "AEM accepts the USB stick but fails to unseal, so no secret is shown."
- REPLACE "I reproduced this in a Fedora 41 VM with an emulated TPM 2.0. I did not boot Qubes OS." WITH "I reproduced this in a Fedora 41 VM with an emulated TPM 2.0, without booting Qubes OS."
- REPLACE "I filed this as a bug and not as a security issue." WITH "This is a bug, not a security issue."
- REPLACE "The stock boot is in trace-stock.txt there." WITH "See `trace-stock.txt` for the stock boot."

### Reader

1. Anti Evil Maid accepts a USB partition label that lets the sealing service build paths outside its intended directories. The reporter reproduced this in a Fedora VM with an emulated TPM, without booting Qubes OS.

2. AEM users with a stick carrying the malformed label see no secret at boot. If they unlock the disk anyway, the sealing service mounts the stick over `/usr/lib` and writes the freshness token to `/var/lib/secret.fre`.

3. QubesOS/qubes-antievilmaid#49 adds label validation to the seal, unseal and install scripts.

4. The existing check accepts anything beginning with `aem`. The sealing service uses the remaining characters to construct paths, so checking the label prevents an invalid suffix from reaching those paths.

5. Which labels does the fix allow? Does it preserve existing installations with valid custom labels? I'd also check that a rejected label prevents both the mount and the token write, and that normal sealing and unsealing still work on Qubes OS.

6. I would have skimmed these sentences:
   - “main has the same code.”
   - “AEM accepts the label at boot.”
   - “The sealing service later mounts the stick over /usr/lib and writes the freshness token to /var/lib.”
   - “The test VM was set up like dom0 for AEM: a LUKS2 root, swtpm, and two emulated USB sticks, sealing to PCRs 0 and 13.”
   - “Written with AI assistance: AI models found the bug, ran the test in a VM and wrote this text, and nobody checked it by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines from the stock boot” to see whether the trace confirms the mount over `/usr/lib` and the token write after unsealing failed.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11382/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "when the stick's label is" WITH "when the label is"

### Reader

1. Anti Evil Maid mounts its USB stick over `/usr/lib` when the stick has the label `aem/../../../lib`. The title reports a bug of medium priority.

2. Anti Evil Maid users can have `/usr/lib` obscured by the USB mount. The consequences for those users are not stated.

3. Not stated.

4. Not stated.

5. Where does the mount occur, who controls the label, and what happens to the boot process? Does the fix keep mounts within the intended directory while accepting legitimate labels?

6. None.

7. Yes. I'd want to see the mount location before and after the fix and confirm that a normally labelled stick still works. No such section is visible in the supplied text.
