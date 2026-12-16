File copies between qubes spend most of their CPU time on the file copy checksum, in both qubes. The checksum looks up one table entry per byte, and both ends run it over all the data. With 4.3.19, a 512 MiB copy between two Fedora 44 qubes uses about 1.6 CPU seconds in the sending qube and 1.7 in the receiving one. Backup restore verification pays the same way.

This computes the checksum with zlib's crc32_z() and copies file data in 64 KiB chunks instead of 4 KiB. The checksum value stays the same, so old and new versions still exchange files. The same copy now uses 0.44 s in the sender and 0.60 s in the receiver. zlib is already used in this repository for the same CRC-32 (gptfixer) and is installed in every template and in dom0. On Fedora it is zlib-ng, which uses CPU acceleration. libqubes-rpc-filecopy now links zlib (RPM BuildRequires, Arch PKGBUILD; Debian already build-depends on libz-dev). 64 KiB is the maximum qrexec data payload since R4.1. The first commit adds a small test of the checksum, which passes on main's code too.

One thing to weigh: an official 4.3.19 sender copying into an updated qube uses more CPU, 2.3 s instead of 1.8 s per 512 MiB, although the copy finishes sooner and the receiver uses less. The checksum commit alone causes it, and I didn't find out why. Once both sides are updated the sender is at 0.44 s.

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
