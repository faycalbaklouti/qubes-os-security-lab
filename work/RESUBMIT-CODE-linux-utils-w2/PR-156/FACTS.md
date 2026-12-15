# FACTS for QubesOS/qubes-linux-utils#156 (prose step input; D1 fact list)

Decision: rewrite (DECISION.md). The PR becomes two commits on main 3272160: a02b4614 "Compute the file copy checksum
with zlib" and 8985917b "Copy file data in 64 KiB chunks"; tree 11e4dbf9786d0df158959d1c5356915f8e1f6e8d; 7 files,
+40/-105 (the head it replaces: 97b92690, 5 files, +531/-9). The whole body is written again from this list (D2.9);
nothing of the old body is kept.

## 1. Symptom (V)
Copying files between qubes or from dom0 (`qvm-copy`, `qvm-move`, `qvm-copy-to-vm`) costs about 1.6-1.7 CPU seconds
per 512 MiB at each end on a 4.3.2 machine, most of it in the checksum that both ends compute over all data; users
report slow copies in QubesOS/qubes-issues#5866, and #7546 (closed as its duplicate) asked for a faster checksum.

## 2. Who hits it and when (V, one clause)
Every file copy and move between qubes and from dom0, dom0 updates and backup restores from a qube (tar2qfile), in all
Linux templates and dom0.

## 3. Cause (V)
`Crc32_ComputeBuf()` looks up one table entry per byte, one after the other; in a Fedora 44 qube it needs 1.87-1.90 CPU
s per GiB. And `copy_file()` moves file data through a 4 KiB buffer, so each end makes at least one `read()` and one
`write()` per 4 KiB.

## 4. The change (V)
- Commit 1: `Crc32_ComputeBuf()` returns zlib's `crc32_z()`, which computes the same CRC-32, so old and new versions
  work together (shown below in both directions). An empty call returns the previous value as before. The file copy
  library now links zlib, which gptfixer in this repository already uses. A small test in `make check` checks the
  known CRC-32 of "123456789" in two pieces at every split point and the empty call.
- Commit 2: `copy_file()` uses a 64 KiB buffer, the largest qrexec data message since R4.1.

## 5. Why this design (V, one sentence if any)
The repository already links zlib for the same CRC-32 (gptfixer), so this removes the second implementation instead of
tuning it; the PR's earlier version hand-wrote slicing-by-4 tables, which measured 0.69-0.73 CPU s/GiB in a qube
against 0.018-0.019 for zlib-ng (Fedora) and 0.197-0.207 for classic zlib (Debian 13).

## 5a. Packaging (V, required by the guide: a needed dependency change is stated in the description, #75)
libqubes-rpc-filecopy gets a runtime dependency on zlib: the RPM spec has `BuildRequires: pkgconfig(zlib)` and rpm adds
`libz.so.1()(64bit)` to qubes-utils-libs automatically; the Debian package gets `zlib1g` through shlibs (no debian/
edit; `libz-dev` was already a build dependency); the PKGBUILD adds `zlib` to qubes-vm-utils. zlib was installed in
every tested dom0 and template already (zlib-ng-compat in dom0 fc41 and Fedora 44, zlib1g in Debian 13). libqubes-pure
is unchanged and doesn't link zlib. No version, changelog or shlibs edits.

## 6. Verification (V: one or two sentences with the proof link; F: the traces)
Bare-metal Qubes OS 4.3.2 (Xen 4.19.6, dom0 6.18.66), KSM off, Fedora 44 qubes with 2 vCPUs and 1000 MB; packages
built from the spec as RPMs with both commits on v4.3.19 (the installed version) and installed in template clones;
512 MiB copies with `qvm-copy-to-vm`, 5 interleaved rounds per arm; CPU is the whole qube's busy time over the copy:

| Sender -> receiver | Wall s | Sender qube CPU s | Receiver qube CPU s |
|---|---|---|---|
| stock -> stock (official 4.3.19) | 2.06 [1.82-2.46] | 1.64 [1.53-1.72] | 1.71 [1.66-1.78] |
| checksum commit only, both ends | 1.21 [0.97-1.67] | 0.61 [0.57-0.63] | 0.71 [0.70-0.74] |
| both commits, both ends | 0.97 [0.73-1.66] | 0.44 [0.41-0.50] | 0.60 [0.55-0.63] |
| both commits reverted (tree = v4.3.19) | 2.02 [1.79-2.11] | 1.66 [1.55-1.93] | 1.75 [1.69-1.93] |
| stock -> both commits | 1.82 [1.63-2.57] | 2.32 [1.74-2.39] | 1.25 [0.82-1.49] |
| both commits -> stock | 2.05 [1.73-2.71] | 0.53 [0.45-0.60] | 1.71 [1.63-1.86] |

(medians [min-max] of 5 runs each; every copy exited 0 and the received file's SHA-256 matched.) The visible text needs
at most three rows (D1.3): stock, both commits, reverted.

Also checked (F): directory trees with a symlink, an empty file and a 65,537-byte file between patched and stock qubes
in both directions (digests match, symlink kept); `qvm-move-to-vm` (source removed, hash matches); dom0
`qvm-copy-to-vm` with dom0's own library into a patched qube and with the patched fc41 library (loaded through
`LD_LIBRARY_PATH` for those commands only; the installed dom0 package was not changed) into stock and patched qubes;
`qvm-backup-restore --verify-only` of a backup stored in a qube, which runs tar2qfile in that qube and
qfile-dom0-unpacker in dom0, with patched and stock qubes and with dom0's own and the patched library (all "-> Done.");
a Debian 13 qube with the patched .deb (classic zlib 1.3.1) copying to and from a patched and a stock Fedora 44 qube
(8 transfers, all match). Unit: `make -C qrexec-lib check NO_REBUILD_TABLE=1` passes on the branch with CI's coverage
flags, under gcc ASan/UBSan and with clang `-Werror`; the new test passes with main's old checksum code and fails
without the empty-call guard; the RPM `%check`, the Debian build and an Arch Linux container build pass;
`imgconverter` tests pass. Interrupted copy and the old sender's CPU: section 6b.

## 6b. Follow-up runs (same host and qubes, 5 interleaved rounds, 512 MiB)

| Sender -> receiver | Wall s | Sender qube CPU s | Receiver qube CPU s |
|---|---|---|---|
| stock -> stock | 1.90 [1.83-2.09] | 1.81 [1.70-2.00] | 1.87 [1.73-2.01] |
| stock -> checksum commit only | 1.77 [1.59-1.87] | 2.31 [2.27-2.53] | 1.45 [1.32-1.65] |
| stock -> both commits | 1.76 [1.63-1.91] | 2.32 [2.27-2.42] | 1.50 [1.41-1.58] |

So with a sender that isn't updated yet, the updated receiver saves CPU and the copy finishes sooner, but the old
sender's qube uses about 0.5 CPU s more per 512 MiB than with an old receiver; the checksum commit alone does this, so
it comes from the receiver being faster, not from the buffer. Why the old sender spends more is not measured (a guess:
its 4 KiB writes meet an emptier qrexec buffer and cause more wakeups). Once the sender is updated too, its qube uses
0.41-0.60 s (main run).

Interrupted copy: a 2 GiB copy killed in the sender after 0.5 s left nothing in the receiver and no used space, with a
patched pair and with a stock pair. (In the main run the same check with the 512 MiB file left a complete file with
the patched pair, because that copy had finished before the kill; the 2 GiB run replaces it.)

An earlier attempt of this follow-up was cut off by another test on the same host restarting qubesd; its output was
discarded (kept in the lane dir) and the run repeated with a wait for qubesd before each copy.

## 7. Limits (V: the one that changes the merge decision)
- During an update: an old sender to a new receiver costs the old sender's qube about 0.5 CPU s more per 512 MiB than
  an old pair, while the receiver saves about 0.4 s and the copy is faster (6b).
- Not run end to end: an Arch Linux template (the library builds and passes `make check` in an Arch container) and a
  real `qubes-dom0-update` (its receiver, qfile-dom0-unpacker, ran in the restore test with the patched library).

## 8. References
- `QubesOS/qubes-issues#5866` as a related line (this makes copies cheaper; the issue is about wall time in general and
  isn't shown to be fixed), and #7546 if useful.
- Title: the current one still fits ("qrexec-lib: faster file copy checksum and 64 KiB chunks [perf:mid]"); a maintainer
  put the "Low priority" label on the PR, so the priority judge may want `[perf:low]`.
- PROOF_URL: the new proof folder QubesOS__qubes-linux-utils__156-rev-zlib (the earlier folder
  QubesOS__qubes-linux-utils__156 stays as it is for its permalinks).

## 9. Models (for the `Models used:` line)
finding: none (QubesOS/qubes-issues#5866 and #7546, reported by people); patch: Claude Opus 5.5 (this lane, 15 Dec;
the earlier version by Claude Opus 5.5 in another lane is replaced, none of its lines kept); verification: Claude Opus
5.5 (this lane); review: the council record RESUBMIT-CODE-linux-utils-w2-PR156 (GPT 6.3 Astra and the other critics
named there); text: the prose step.
