Copying files between qubes uses more CPU than it needs to, in both qubes. Each side computes the file copy checksum with one table lookup per byte, over all the copied data, and the copy loop moves the data 4 KiB at a time. You pay this cost on every qvm-copy and qvm-move, on copies from dom0, and when you verify a backup restored from a qube.

This PR computes the checksum with zlib's crc32_z() and copies file data in 64 KiB chunks. 64 KiB is the largest qrexec data message since R4.1. The checksum value doesn't change, so old and new versions can still exchange files. The first commit adds a small test of the checksum, and that test also passes on main's code.

This revision drops the hand-written slicing-by-4 table from the earlier version. zlib replaces the table and is faster. This repository already uses zlib for the same CRC-32 in gptfixer, and zlib is already installed in dom0 and in the Fedora 44 and Debian 13 templates. The file copy library now links zlib, which is a new runtime dependency.

One limitation: an older sender uses more CPU when it copies to an updated qube.

Related to QubesOS/qubes-issues#5866

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2. I built the test packages on top of v4.3.19 and installed them in template clones. For a 512 MiB copy between two Fedora 44 qubes (median of 5 runs), the sender used 1.64 s of CPU and the receiver 1.71 s with the official packages. With both commits they used 0.44 s and 0.60 s, and reverting the commits brought them back to 1.66 s and 1.75 s. With an official sender, an updated receiver cost the sender 2.32 s instead of 1.81 s, but the median copy still finished sooner (1.76 s vs 1.90 s).

These all worked: copies between updated and official qubes in both directions, Debian 13 <-> Fedora 44, copies from dom0, directory trees with symlinks, qvm-move, and backup restore verification. The repository's CI commands pass on main and on each commit. I didn't test an Arch Linux template (only the library build and make check, in a container) or a real qubes-dom0-update run.

The zlib versions were zlib-ng-compat 2.2.3 in dom0, zlib-ng-compat 2.3.3 in fedora-44-xfce and zlib 1.3.1 in Debian 13.

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7493ef3f4dee0ac6e666f96201d047be5ef2911d/proofs/QubesOS__qubes-linux-utils__156/README.md

</details>

<details><summary>Before and after, round 1 of 5 (512 MiB, Fedora 44 to Fedora 44)</summary>

```
stock round 1 s1->s2: exit=0 wall=1.82 s sender_cpu=1.60 s receiver_cpu=1.70 s sha256=match
both round 1 b1->b2: exit=0 wall=0.97 s sender_cpu=0.48 s receiver_cpu=0.60 s sha256=match
reverted round 1 r1->r2: exit=0 wall=2.11 s sender_cpu=1.93 s receiver_cpu=1.93 s sha256=match
```

</details>

<details><summary>Official sender into each receiver, round 1 of 5</summary>

```
stock round 1 s1->s2: exit=0 wall=1.90 s sender_cpu=1.75 s receiver_cpu=1.76 s sha256=match
stock->crc-only round 1 s1->c2: exit=0 wall=1.87 s sender_cpu=2.27 s receiver_cpu=1.32 s sha256=match
stock->both round 1 s1->b2: exit=0 wall=1.76 s sender_cpu=2.36 s receiver_cpu=1.52 s sha256=match
```

</details>
