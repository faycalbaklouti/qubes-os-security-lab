BLOCKING: none

NON-BLOCKING:
- Smallest fix | Remove the wildcard import and let the existing profile select the dom0 update keys for the installed release. The diff does only that.
- Ownership | `ImportRPMKeysTask.run()` in `pyanaconda/modules/payloads/payload/dnf/installation.py:378-406` owns the import. `dnf.py:470-473` schedules it once. `qubesos.conf:38-41` supplies the list. Deleting `50-qubes.ks:3` removes the second installer import. The spec changes at `anaconda.spec.in:25,436` remove its packaging references.
- Existing helpers | I searched both trees and upstream Anaconda for `default_rpm_gpg_keys`, `ImportRPMKeysTask`, `--import`, `rpm-gpg` and matching tests. `payload.py:142-144` parses the list. `installation.py:396-403` already substitutes the target's `VERSION_ID`. The spec installs the profile at `anaconda.spec.in:444`, so the numbered profile patch needs no edit.
- Removals | None. Keeping the fixed R4.3 primary path would select the wrong key on devel. Dropping the unstable entry would lose the R4.3 unstable key. No new branches or tests exercise a guard.
- Behaviour beyond the bug | The recorded devel container run logs one failed import because the devel unstable key is absent, then continues with Fedora 41 and the devel host key (`traces.md:416-422`). Keep that limitation explicit. Existing installations, other installer defaults, operators and existing tests are unchanged.

CHOICE: n/a

VERDICT: ship
