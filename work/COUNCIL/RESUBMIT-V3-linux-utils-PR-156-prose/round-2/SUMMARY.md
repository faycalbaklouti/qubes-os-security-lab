# Council RESUBMIT-V3-linux-utils-PR-156-prose, round 2 (prose, QubesOS/qubes-linux-utils), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 44 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 25 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-linux-utils-PR-156-prose/round-2/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Both qubes spend most of their CPU time during a file copy computing the checksum, with one table lookup per byte. Backup restore verification pays the same way." WITH "During file copies, both qubes spend most of their CPU time computing the checksum, one table lookup per byte. Backup restore verification has the same cost."
- REPLACE "Use zlib's crc32_z() for the checksum and copy 64 KiB at a time instead of 4 KiB." WITH "Use zlib's crc32_z() and raise the copy size from 4 to 64 KiB."
- REPLACE "The checksum value stays the same, so old and new versions still exchange files." WITH "Identical checksums keep old and new versions compatible."
- REPLACE "gptfixer already uses zlib for the same CRC-32. dom0 and the Fedora and Debian templates already have it." WITH "gptfixer uses zlib for the same CRC-32. dom0 and the Fedora and Debian templates already have it."
- REPLACE "An official 4.3.19 sender uses 2.3 CPU seconds per 512 MiB instead of 1.8 when copying to an updated qube." WITH "With an updated receiver, an official 4.3.19 sender uses 2.3 instead of 1.8 CPU seconds per 512 MiB."
- REPLACE "The checksum commit alone causes the increase. Why is unclear." WITH "The checksum commit alone causes the increase for unknown reasons."
- DELETE "Once both sides are updated the sender is at 0.44 s."

### Reader

1. File copies between qubes spend most of their CPU time computing CRC-32 checksums. This change uses zlib and larger copy buffers to speed up transfers, though an older sender uses more CPU when copying to an updated receiver.

2. Users copying files between qubes or verifying backup restores pay a high CPU cost for computing checksums. Both ends of a file copy incur that cost.

3. It replaces the byte-at-a-time checksum implementation with zlib's `crc32_z()`, links `libqubes-rpc-filecopy` against zlib, and increases the copy buffer from 4 to 64 KiB.

4. zlib produces compatible checksums, is already available in dom0 and the Fedora and Debian templates, and is already used by `gptfixer`. The larger buffer matches qrexec's maximum data payload.

5. I'd check whether the increase in CPU time on the older sender is consistent across all five runs, how much total CPU time and elapsed time improve, and whether the reverse version pairing was tested. I'd also check that backup restore verification benefits and that the package dependencies cover every supported installation.

6. I would have skimmed these sentences:
   - “gptfixer uses zlib for the same CRC-32.”
   - “dom0 and the Fedora and Debian templates already have it.”
   - “Written with AI assistance: users reported the slow checksum, and AI agents wrote the code and this text and ran every test on bare-metal Qubes OS, with nothing checked by hand.”

7. Yes. The older sender's CPU increase is quantified, but the receiver's savings and the reduction in elapsed time aren't. I'd open the section to see whether the gains justify that regression.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-linux-utils-PR-156-prose/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a performance improvement to file copying. It speeds up checksum calculation and uses 64 KiB chunks.

2. Not stated.

3. It makes checksum calculation faster and changes the file copy chunk size to 64 KiB.

4. Not stated.

5. How much faster are actual file transfers? Why 64 KiB? Do checksums remain identical, and does copying still work between old and new versions?

6. None. I read the whole title.

7. Yes. I'd want to see before-and-after transfer times and compatibility tests.
