An X server that can't open `/dev/xen/privcmd` shows no qube windows. `shmoverride.so` turns itself off when `xc_interface_open()` fails and logs `running without override`. `qubes-guid` then exits with `Missing /var/run/qubes/shm.id.18; run X with preloaded shmoverride`.

Default installs are unaffected: the `qubes` group can open privcmd. Interface qubes need this fix before privcmd can become root-only as proposed in QubesOS/qubes-issues#9717.

Only MFN mappings need privcmd, and `qubes-guid` accepts MFN dumps only in dom0. Grant references use `/dev/xen/gntdev`.

The override now stays active when `xc_interface_open()` fails and logs `shmoverride xc_interface_open (MFN mappings disabled)`. Without a handle, `mmap_mfns()` returns `MAP_FAILED` with EINVAL instead of passing NULL to `xc_map_foreign_pages()`.

<details><summary><strong>Testing and verification</strong></summary>

On real hardware running Qubes OS 4.3.2, dom0 stood in for the interface qube. I ran Xephyr as the desktop user with `shmoverride.so` preloaded in a mount namespace where privcmd returned EACCES. The test qube's `qubes-guid` used that display. On `main`, Xephyr stayed empty and `qubes-guid` exited. Installing this change showed the qube's xterm. Reinstalling `main` left Xephyr empty again. The tested RPMs used the repository's spec at an earlier commit differing only by one comment line. Its `shmoverride.so` matches this build's `.text`, `.rodata` and `.data` sections. I didn't test a real sys-gui with a root-only privcmd, dom0's own running X server with the new library, or a successful MFN mapping on hardware. Full logs and the section comparison are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13f990f7e995180d201cd90452e46255da708eeb/proofs/QubesOS__qubes-gui-daemon__199-revision/README.md).

![main: the Xephyr window stays black](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/13f990f7e995180d201cd90452e46255da708eeb/proofs/QubesOS__qubes-gui-daemon__199-revision/screens/main-no-privcmd.png)
*`main`, privcmd denied: the Xephyr window stays black.*

![This change: the qube's xterm is shown](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/13f990f7e995180d201cd90452e46255da708eeb/proofs/QubesOS__qubes-gui-daemon__199-revision/screens/change-no-privcmd.png)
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

<details><summary>Build and unit tests on <code>main</code> and this change (<code>host-fc41</code> CI image)</summary>

```text
make all BACKEND_VMM=xen: OK, 12 compiler calls with -Werror, 0 warnings
black: OK, 4 files would be left unchanged.
python unit tests: exit 0, Ran 9 tests in 0.003s OK
```

</details>

Related to QubesOS/qubes-issues#9717

Written with AI assistance: AI models found the problem, wrote the patch and this text, and ran the builds and the test on Qubes OS on real hardware, and nothing was checked by hand.
