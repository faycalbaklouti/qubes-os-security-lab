An X server that can't open `/dev/xen/privcmd` shows no qube windows. `shmoverride.so` turns itself off when `xc_interface_open()` fails and logs `running without override`. `qubes-guid` then exits with `Missing /var/run/qubes/shm.id.18; run X with preloaded shmoverride`.

A default install isn't affected, because privcmd is open to the `qubes` group today. An interface qube would hit this once privcmd is made root-only, as QubesOS/qubes-issues#9717 proposes, so this change is needed before that restriction can ship.

Only MFN mappings need privcmd, and `qubes-guid` accepts MFN dumps only in dom0. Window contents shared with grant references go through `/dev/xen/gntdev`.

With this change, a failed `xc_interface_open()` is logged as `shmoverride xc_interface_open (MFN mappings disabled)` and the override stays active. When there is no handle, `mmap_mfns()` fails with EINVAL. An MFN request then gets `MAP_FAILED` instead of passing a NULL handle to `xc_map_foreign_pages()`.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 on real hardware, with dom0 standing in for the interface qube: an Xephyr X server with `shmoverride.so` preloaded ran as the desktop user in a mount namespace where privcmd gives EACCES, and `qubes-guid` for a test qube ran on it. I installed `main`, this change and `main` again in turn: with `main` the Xephyr window stayed empty and `qubes-guid` exited, with this change the qube's xterm was shown, and with `main` again it was empty again. The RPMs were built from the repository's spec at an earlier commit of this branch that differs only in one comment line, and its `shmoverride.so` has the same `.text`, `.rodata` and `.data` sections as a build of this commit. I didn't test a real sys-gui with a root-only privcmd, dom0's own running X server with the new library, or a successful MFN mapping on hardware. Full logs and the section comparison are on the [proof page](PROOF_URL).

![main: the Xephyr window stays black](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__199-revision/screens/main-no-privcmd.png)
*`main`, privcmd denied: the Xephyr window stays black.*

![This change: the qube's xterm is shown](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__199-revision/screens/change-no-privcmd.png)
*This change, privcmd denied: the qube's xterm is shown.*

</details>

<details><summary><code>main</code>, privcmd denied</summary>

```text
# Xephyr :18, shmoverride.so preloaded, privcmd bind-mounted to a mode-000 file; then qubes-guid for the qube on :18
privcmd-open-denied gntdev-open-ok
shmoverride xc_interface_open: Permission denied
shmoverride: running without override
Missing /var/run/qubes/shm.id.18; run X with preloaded shmoverride
qubes-guid running: NO; qube windows on :18: 0
```

</details>

<details><summary>This change, privcmd denied, then an MFN request</summary>

```text
privcmd-open-denied gntdev-open-ok
shmoverride xc_interface_open (MFN mappings disabled): Permission denied
shmoverride: running with shm file /var/run/qubes/shm.id.18
qubes-guid running: yes; qube windows on :18: 1
RESULT MFN request: MAP_FAILED, errno 22 (Invalid argument)
```

</details>

<details><summary>This change, privcmd accessible</summary>

```text
privcmd-open-ok gntdev-open-ok
shmoverride: running with shm file /var/run/qubes/shm.id.18
qubes-guid running: yes; qube windows on :18: 1
```

</details>

<details><summary>Build and unit tests, on <code>main</code> and on this change (<code>host-fc41</code> CI image)</summary>

```text
make all BACKEND_VMM=xen: OK, 12 compiler calls with -Werror, 0 warnings
black: OK, 4 files would be left unchanged.
python unit tests: exit 0, Ran 9 tests in 0.003s OK
```

</details>

Related to QubesOS/qubes-issues#9717

Written with AI assistance: AI models found the problem, wrote the patch and this text, and ran the builds and the test on Qubes OS on real hardware, and nothing was checked by hand.
