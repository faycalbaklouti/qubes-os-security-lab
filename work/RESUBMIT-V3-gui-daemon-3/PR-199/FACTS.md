# Facts for the body of QubesOS/qubes-gui-daemon#199

Written by Claude Opus 5.5 (this lane) on 16 Dec 2026 from the final diff (tree `245befb58f4fb415eacfd8cf6a711fba9ff1785a`, commit `c7ffe6dabef357deacb2e8c7f51cbba9716e4148`), the proof folder and council rounds 1 to 3. Nothing is taken from the body now on the PR. Nobody has commented on or reviewed the PR.

Place: V visible, S inside the bold `Testing and verification` spoiler, F a plain fold below it (one per run, decisive lines only), X leave out. `PROOF_URL` is the proof page (the publisher replaces it); `TRACKER_SHA` in an image URL is the tracker commit (also replaced).

## Shape (qubes-description-quality D2.1, D2.6)

Plain paragraphs, no headings, written for the package maintainer (marmarek). Visible: symptom, who is affected, cause, the change. Then `<details><summary><strong>Testing and verification</strong></summary>` with three to five sentences, the screenshot pair and the proof link. Then plain `<details><summary>...</summary>` folds: `main`, this change, the check with privcmd accessible, build and unit tests. Then `Related to QubesOS/qubes-issues#9717`. The last line, the disclosure sentence, is added afterwards by the lane, not by the writer.

Title (unchanged from the commit subject plus tag): `shmoverride: keep mapping grant refs without privcmd [bug:low]`.

## Facts

| # | Fact | Place |
|---|---|---|
| 1 | An X server that can't open `/dev/xen/privcmd` shows no qube windows. `shmoverride.so` turns itself off when `xc_interface_open()` fails (it logs `running without override`), and `qubes-guid` then exits with `Missing /var/run/qubes/shm.id.18; run X with preloaded shmoverride`. | V |
| 2 | Who hits it: an X server without privcmd access, for example in an interface qube once privcmd is made root-only, which QubesOS/qubes-issues#9717 proposes. A default install isn't affected: privcmd is open to the `qubes` group today. The restriction hasn't shipped; this change is a prerequisite for it. | V, one or two sentences |
| 3 | Cause: only MFN mappings need privcmd, and `qubes-guid` accepts MFN dumps only in dom0 (`handle_mfndump()`). Window contents shared with grant references go through `/dev/xen/gntdev`. | V |
| 4 | The change: a failed `xc_interface_open()` is logged (`shmoverride xc_interface_open (MFN mappings disabled)`) and the override stays active. `mmap_mfns()`, the only user of the handle, fails with EINVAL when there is none, so an MFN request gets `MAP_FAILED` instead of passing a NULL handle to `xc_map_foreign_pages()`. One file, 11 insertions and 2 deletions. | V (no line counts) |
| 5 | No security claim: the change makes no permission tighter. | X (the tag says bug) |
| 6 | Where it ran: Qubes OS 4.3.2 on real hardware. dom0 stood in for the interface qube. A nested X server (Xephyr) with `shmoverride.so` preloaded ran as the desktop user in a mount namespace where privcmd gives EACCES, and `qubes-guid` for a throwaway qube ran on it. Builds installed in turn: `main`, this change, `main` again, as RPMs built from the repository's spec. | S, one or two sentences |
| 7 | Result: with `main` the nested X server stays empty and `qubes-guid` exits; with this change the qube's xterm is shown; with `main` again it is empty again. An MFN request without privcmd gets EINVAL with this change. | S, one sentence |
| 8 | The run installed RPMs of an earlier commit of this branch, which differs from this one in one comment line; its `shmoverride.so` and an RPM build of this commit have identical `.text`, `.rodata` and `.data` sections (table on the proof page). | S, one sentence |
| 9 | Not tested: a real interface qube (sys-gui) with a root-only privcmd; dom0's own running X server with the new library; a successful MFN mapping on hardware (no client sends MFN requests for a real guest page). | S, one sentence |
| 10 | Proof page: PROOF_URL | S, as a link |
| 11 | Screenshots, full dom0 screen, checked by eye: `main` (the nested X server stays black) `https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__199-revision/screens/main-no-privcmd.png`; this change (the qube's yellow xterm with "qube window content") `https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__199-revision/screens/change-no-privcmd.png`. Embed both with `![...](url)` and a short caption each. | S |
| 12 | The stub test with stubbed Xen libraries from the PR's first version, and the cleanup-path defect it also tests | X (proof page and tracker note) |
| 13 | How the PR changed over time, lab names, run tags, KSM, kernel and Xen versions | X |

## Folds (F): copy these lines exactly; the writer may only choose the summary text of each fold

Fold 1, `main`:

```text
# Xephyr :18, shmoverride.so preloaded, privcmd bind-mounted to a mode-000 file; then qubes-guid for the qube on :18
privcmd-open-denied gntdev-open-ok
shmoverride xc_interface_open: Permission denied
shmoverride: running without override
Missing /var/run/qubes/shm.id.18; run X with preloaded shmoverride
qubes-guid running: NO; qube windows on :18: 0
```

Fold 2, this change (same setup, then the MFN probe):

```text
privcmd-open-denied gntdev-open-ok
shmoverride xc_interface_open (MFN mappings disabled): Permission denied
shmoverride: running with shm file /var/run/qubes/shm.id.18
qubes-guid running: yes; qube windows on :18: 1
RESULT MFN request: MAP_FAILED, errno 22 (Invalid argument)
```

Fold 3, this change with privcmd accessible:

```text
privcmd-open-ok gntdev-open-ok
shmoverride: running with shm file /var/run/qubes/shm.id.18
qubes-guid running: yes; qube windows on :18: 1
```

Fold 4, build and unit tests, on `main` and on this change (Qubes `host-fc41` CI image):

```text
make all BACKEND_VMM=xen: OK, 12 compiler calls with -Werror, 0 warnings
black: OK, 4 files would be left unchanged.
python unit tests: exit 0, Ran 9 tests in 0.003s OK
```

## Issue line

`Related to QubesOS/qubes-issues#9717` (the PR doesn't close it).
