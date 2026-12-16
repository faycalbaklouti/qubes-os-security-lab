File copies use too much CPU in both qubes. Each side computes the checksum with one table lookup per byte. The copy loop moves 4 KiB at a time. This affects every qvm-copy and qvm-move, copies from dom0 and verification of backups restored from a qube.

Use zlib's crc32_z() for the checksum and copy files in 64 KiB chunks, the largest qrexec data message since R4.1. The checksum stays the same, so old and new versions can exchange files. The first commit adds a small checksum test.

zlib is faster than the hand-written slicing-by-4 table it replaces. gptfixer already uses zlib for the same CRC-32. It's installed in dom0 and the Fedora 44 and Debian 13 templates. Linking zlib adds a runtime dependency to the file copy library.

An older sender uses more CPU when copying to an updated qube.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2. I built the test packages on top of v4.3.19 and installed them in template clones. For a 512 MiB copy between two Fedora 44 qubes (median of 5 runs), the sender used 1.64 s of CPU and the receiver 1.71 s with the official packages. With both commits they used 0.44 s and 0.60 s, and reverting the commits brought them back to 1.66 s and 1.75 s. With an official sender, an updated receiver cost the sender 2.32 s instead of 1.81 s, but the median copy still finished sooner (1.76 s vs 1.90 s).

These all worked: copies between updated and official qubes in both directions, Debian 13 <-> Fedora 44, copies from dom0, directory trees with symlinks, qvm-move, and backup restore verification. The new checksum test passes with main's code. I didn't test an Arch Linux template (only the library build and make check, in a container) or a real qubes-dom0-update run.

dom0 used zlib-ng-compat 2.2.3, fedora-44-xfce used 2.3.3 and Debian 13 used zlib 1.3.1.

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

<details><summary>CI commands on the last commit (the same result on main and each commit)</summary>

```
python3 -m coverage run -m unittest discover -v imgconverter -p test.py
export CFLAGS="--coverage -DCOVERAGE" LDFLAGS=--coverage
make -C qrexec-lib check NO_REBUILD_TABLE=1
gptfixer/test.sh
```

```
Ran 14 tests in 0.017s

OK
LD_LIBRARY_PATH=. ./validator-test
LD_LIBRARY_PATH=. ./filecopy-test
make-check-exit=0
gptfixer-test-exit=0
```

</details>

Related to QubesOS/qubes-issues#5866

Written with AI assistance: users reported the slow checksum, and AI agents wrote the code and this text and ran the tests on bare-metal Qubes OS and on a build host, with nothing checked by hand.
