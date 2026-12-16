# Council RESUBMIT-V3-linux-utils-PR-156-prose, round 1 (prose, QubesOS/qubes-linux-utils), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 47 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 29 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-linux-utils-PR-156-prose/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "File copies between qubes spend most of their CPU time on the file copy checksum, in both qubes. The checksum looks up one table entry per byte, and both ends run it over all the data." WITH "Both qubes spend most of their CPU time during a file copy computing the checksum, with one table lookup per byte."
- DELETE "With 4.3.19, a 512 MiB copy between two Fedora 44 qubes uses about 1.6 CPU seconds in the sending qube and 1.7 in the receiving one."
- REPLACE "This computes the checksum with zlib's crc32_z() and copies file data in 64 KiB chunks instead of 4 KiB." WITH "Use zlib's crc32_z() for the checksum and copy 64 KiB at a time instead of 4 KiB."
- DELETE "The same copy now uses 0.44 s in the sender and 0.60 s in the receiver."
- REPLACE "zlib is already used in this repository for the same CRC-32 (gptfixer) and is installed in every template and in dom0. On Fedora it is zlib-ng, which uses CPU acceleration." WITH "gptfixer already uses zlib for the same CRC-32. Every template and dom0 ship zlib. Fedora ships zlib-ng, which uses CPU acceleration."
- REPLACE "libqubes-rpc-filecopy now links zlib (RPM BuildRequires, Arch PKGBUILD; Debian already build-depends on libz-dev)." WITH "libqubes-rpc-filecopy now links zlib. RPM and Arch add a build dependency. Debian already has it."
- REPLACE "The first commit adds a small test of the checksum, which passes on main's code too." WITH "The first commit's new checksum test also passes on main."
- REPLACE "One thing to weigh: an official 4.3.19 sender copying into an updated qube uses more CPU, 2.3 s instead of 1.8 s per 512 MiB, although the copy finishes sooner and the receiver uses less." WITH "An official 4.3.19 sender uses 2.3 CPU seconds per 512 MiB instead of 1.8 when copying to an updated qube. The copy finishes sooner and the receiver uses less CPU."
- REPLACE "The checksum commit alone causes it, and I didn't find out why." WITH "The checksum commit alone causes the increase. Why is unclear."

### Reader

1. This speeds up file copies between qubes and checksum verification during backup restores. It replaces the existing CRC-32 implementation with zlib’s and increases the copy buffer from 4 KiB to 64 KiB.

2. Users copying files between qubes spend most of the CPU time on both sides computing checksums one byte at a time. Backup restore verification incurs the same cost.

3. It uses `crc32_z()` and copies 64 KiB at a time. The checksum remains compatible with older versions. An unpatched sender uses more CPU when copying to a patched receiver, although the copy finishes sooner.

4. zlib already ships in dom0 and every template, and `gptfixer` uses it for the same checksum. Fedora’s implementation supports CPU acceleration. The larger buffer matches the maximum qrexec data payload.

5. I’d check whether the extra CPU time on an unpatched sender is reproducible and whether it matters for users who update their qubes separately. I’d also check checksum compatibility in both directions and whether backup restore verification was tested.

6. I would have skimmed these sentences:
   - “libqubes-rpc-filecopy now links zlib.”
   - “RPM and Arch add a build dependency.”
   - “Debian already has it.”
   - “The first commit's new checksum test also passes on main.”

7. Yes. I’d want to see the results across all five rounds, particularly the elapsed time and combined CPU cost when only the receiver is updated.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-linux-utils-PR-156-prose/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a performance improvement for file copying. It speeds up checksum calculation and uses 64 KiB chunks.

2. Not stated.

3. It makes checksum calculation faster and sets the copy chunk size to 64 KiB.

4. Not stated.

5. How much faster are actual transfers? Why 64 KiB? Does the change preserve checksum results and compatibility with older senders and receivers?

6. None.

7. Yes. I'd want to see before-and-after transfer times and checks that the copied files are identical.
