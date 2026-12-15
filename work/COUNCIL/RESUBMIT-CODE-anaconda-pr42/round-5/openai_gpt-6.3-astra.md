BLOCKING: none

NON-BLOCKING:
- Smallest fix | Remove the wildcard import and let Anaconda import only the Fedora key and the installed release’s primary and unstable keys. The diff does only that.
- Ownership | `ImportRPMKeysTask.run()` owns the import (`pyanaconda/modules/payloads/payload/dnf/installation.py:378-406`). `dnf.py:470-473` schedules it once. `qubesos.conf:38-41` supplies the sole effective list. The deletion of `50-qubes.ks:1-5` removes the second importer. Both references in `anaconda.spec.in:25,437` must go with it.
- Reuse | I searched both trees for `default_rpm_gpg_keys`, `ImportRPMKeysTask`, `rpm --import`, `appendPostScripts`, key paths and profile tests. `installation.py:396-403` already substitutes the target’s `VERSION_ID` and imports each key. `test_profile.py:186-250` loads source profiles, whereas `anaconda.spec.in:445` installs the separate Qubes profile. The packaged-profile test exercises the right copy.
- Deletions and tests | Delete nothing further. Keep the unstable key for the optional repository and `$releasever` for devel builds. Removing the script and its two packaging references follows [the previous removal of a post-script](https://github.com/QubesOS/qubes-anaconda/commit/9dc9cf4). No new branches or tests appear in the diff. The external tests check actual keyrings and signature verification, not guards.
- Behaviour beyond R4.3 | The devel container retained Fedora and devel host keys, dropped the R4.3 keys and both template keys, and logged one nonfatal missing unstable-key import. The commit explains this. No devel ISO installation was run. Existing installations, repository enablement, operators and existing tests are unchanged.

CHOICE: n/a

VERDICT: ship
