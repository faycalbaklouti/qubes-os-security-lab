An X server that can't open `/dev/xen/privcmd` shows no qube windows. `shmoverride.so` turns itself off when `xc_interface_open()` fails and logs `running without override`. `qubes-guid` then exits with `Missing /var/run/qubes/shm.id.18; run X with preloaded shmoverride`.

Default installs are unaffected: the `qubes` group can open privcmd. Interface qubes need this fix before privcmd can become root-only as proposed in QubesOS/qubes-issues#9717.

Only MFN mappings need privcmd, and `qubes-guid` accepts MFN dumps only in dom0. Grant references use `/dev/xen/gntdev`.

The override now stays active when `xc_interface_open()` fails and logs `shmoverride xc_interface_open (MFN mappings disabled)`. Without a handle, `mmap_mfns()` returns `MAP_FAILED` with EINVAL instead of passing NULL to `xc_map_foreign_pages()`.

[collapsed: Testing and verification]

[collapsed: main, privcmd denied]

[collapsed: This change, privcmd denied, then an MFN request]

[collapsed: This change, privcmd accessible]

[collapsed: Build and unit tests on main and this change (host-fc41 CI image)]

Related to QubesOS/qubes-issues#9717

Written with AI assistance: AI models found the problem, wrote the patch and this text, and ran the builds and the test on Qubes OS on real hardware, and nothing was checked by hand.
