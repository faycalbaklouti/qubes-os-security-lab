# Council RESUBMIT-V3-linux-utils-PR-156-body-r2, round 1 (prose, QubesOS/qubes-linux-utils), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 44 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 24 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-linux-utils-PR-156-body-r2/round-1/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Copying files between qubes uses more CPU than it needs to, in both qubes." WITH "File copies use too much CPU in both qubes."
- REPLACE "Each side computes the file copy checksum with one table lookup per byte, over all the copied data, and the copy loop moves the data 4 KiB at a time." WITH "Each side computes the checksum with one table lookup per byte. The copy loop moves 4 KiB at a time."
- REPLACE "You pay this cost on every qvm-copy and qvm-move, on copies from dom0, and when you verify a backup restored from a qube." WITH "This affects every qvm-copy and qvm-move, copies from dom0 and verification of backups restored from a qube."
- REPLACE "This PR computes the checksum with zlib's crc32_z() and copies file data in 64 KiB chunks. 64 KiB is the largest qrexec data message since R4.1." WITH "Use zlib's crc32_z() for the checksum and copy files in 64 KiB chunks, the largest qrexec data message since R4.1."
- REPLACE "The checksum value doesn't change, so old and new versions can still exchange files." WITH "The checksum stays the same, so old and new versions can exchange files."
- REPLACE "The first commit adds a small test of the checksum, and that test also passes on main's code." WITH "The first commit adds a small checksum test."
- REPLACE "This revision drops the hand-written slicing-by-4 table from the earlier version. zlib replaces the table and is faster." WITH "zlib is faster than the hand-written slicing-by-4 table it replaces."
- REPLACE "This repository already uses zlib for the same CRC-32 in gptfixer, and zlib is already installed in dom0 and in the Fedora 44 and Debian 13 templates." WITH "gptfixer already uses zlib for the same CRC-32. It's installed in dom0 and the Fedora 44 and Debian 13 templates."
- REPLACE "The file copy library now links zlib, which is a new runtime dependency." WITH "Linking zlib adds a runtime dependency to the file copy library."
- REPLACE "One limitation: an older sender uses more CPU when it copies to an updated qube." WITH "An older sender uses more CPU when copying to an updated qube."
- REPLACE "The repository's CI commands pass on main and on each commit." WITH "The new checksum test passes with main's code."
- REPLACE "The zlib versions were zlib-ng-compat 2.2.3 in dom0, zlib-ng-compat 2.3.3 in fedora-44-xfce and zlib 1.3.1 in Debian 13." WITH "dom0 used zlib-ng-compat 2.2.3, fedora-44-xfce used 2.3.3 and Debian 13 used zlib 1.3.1."

### Reader

1. This PR reduces the CPU cost of copying files between qubes. It switches the checksum calculation to zlib and increases the copy buffer from 4 KiB to 64 KiB while preserving compatibility with older versions.

2. Both qubes spend too much CPU time copying files. This affects anyone using `qvm-copy`, `qvm-move`, copies from dom0, or backup verification during restores from a qube.

3. It replaces the existing CRC-32 implementation with zlib's `crc32_z()`, increases the copy chunk size, and adds a checksum test. The file copy library gains a runtime dependency on zlib.

4. zlib is faster, already implements the same checksum for `gptfixer`, and is installed in the environments named. The larger buffer matches the maximum qrexec data message size since R4.1.

5. I'd want to know why an older sender uses more CPU with an updated receiver, how large that regression is, and whether total CPU time and elapsed time still improve. I'd also check compatibility in both directions and whether the package dependencies cover all supported environments.

6. I would have skimmed these sentences:
   - “The first commit adds a small checksum test.”
   - “It's installed in dom0 and the Fedora 44 and Debian 13 templates.”
   - “Written with AI assistance: users reported the slow checksum, and AI agents wrote the code and this text and ran the tests on bare-metal Qubes OS and on a build host, with nothing checked by hand.”

7. Yes. The performance improvement is the reason to merge, and the older-sender regression is the reason to look closely. I'd want the results across all five runs, including CPU time on each side and elapsed transfer time.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-linux-utils-PR-156-body-r2/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a file copy performance improvement. It speeds up checksum calculation and uses 64 KiB chunks.

2. Not stated.

3. It makes checksumming faster and sets the file copy chunk size to 64 KiB.

4. Not stated.

5. How much faster are actual inter-qube copies? Why 64 KiB? Does the change preserve checksum compatibility with older senders and receivers?

6. None. I read the entire title.

7. Yes. I'd want to see before-and-after timings for small and large files and confirmation that mixed-version copies still work.
