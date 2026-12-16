Both qubes spend most of their CPU time during a file copy computing the checksum, with one table lookup per byte.  Backup restore verification pays the same way.

Use zlib's crc32_z() for the checksum and copy 64 KiB at a time instead of 4 KiB. The checksum value stays the same, so old and new versions still exchange files.  gptfixer already uses zlib for the same CRC-32. Every template and dom0 ship zlib. Fedora ships zlib-ng, which uses CPU acceleration. libqubes-rpc-filecopy now links zlib. RPM and Arch add a build dependency. Debian already has it. 64 KiB is the maximum qrexec data payload since R4.1. The first commit's new checksum test also passes on main.

An official 4.3.19 sender uses 2.3 CPU seconds per 512 MiB instead of 1.8 when copying to an updated qube. The copy finishes sooner and the receiver uses less CPU. The checksum commit alone causes the increase. Why is unclear. Once both sides are updated the sender is at 0.44 s.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2, with packages built from the repository's spec and Debian files on top of v4.3.19 and installed in template clones. A 512 MiB copy between two Fedora 44 qubes went from 1.64 s sender / 1.71 s receiver CPU to 0.44 s / 0.60 s (median of 5 interleaved runs), and every copy arrived with a matching SHA-256. Copies between updated and official qubes in both directions, Debian 13 to and from Fedora 44, from dom0, directory trees with symlinks, qvm-move, an interrupted copy, and backup restore verification all worked, and the repository's CI commands pass on each commit. I didn't test an Arch Linux template beyond building the library and running make check in a container, nor a real qubes-dom0-update run. Full logs: PROOF_URL

</details>

<details><summary>Before and after: 512 MiB copy, round 1 of 5 (logs/fedora-and-dom0.log)</summary>

```
stock round 1 s1->s2: exit=0 wall=1.82 s sender_cpu=1.60 s receiver_cpu=1.70 s sha256=match
both round 1 b1->b2: exit=0 wall=0.97 s sender_cpu=0.48 s receiver_cpu=0.60 s sha256=match
reverted round 1 r1->r2: exit=0 wall=2.11 s sender_cpu=1.93 s receiver_cpu=1.93 s sha256=match
```

s = official packages, b = both commits, r = both reverted. CPU is whole-qube busy time over the copy.

</details>

<details><summary>Official sender into each receiver, round 1 of 5 (logs/followup.log)</summary>

```
stock round 1 s1->s2: exit=0 wall=1.90 s sender_cpu=1.75 s receiver_cpu=1.76 s sha256=match
stock->crc-only round 1 s1->c2: exit=0 wall=1.87 s sender_cpu=2.27 s receiver_cpu=1.32 s sha256=match
stock->both round 1 s1->b2: exit=0 wall=1.76 s sender_cpu=2.36 s receiver_cpu=1.52 s sha256=match
```

s = official packages, c = checksum commit only, b = both commits.

</details>

Related to QubesOS/qubes-issues#5866

Written with AI assistance: users reported the slow checksum, and AI agents wrote the code and this text and ran every test on bare-metal Qubes OS, with nothing checked by hand.
