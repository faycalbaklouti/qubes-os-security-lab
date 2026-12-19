BLOCKING: none

NON-BLOCKING:
- `vm/adminvm: add the virt_mode property` (C5.1) triggers the sole style-check warning. The repository guide §5 favors capitalized, unprefixed subjects outside established prefixes. [Ben's example](https://github.com/QubesOS/qubes-core-admin/pull/883) follows that form. | Prefer `Add a read-only virt_mode property to dom0`.
- Commit 1 explains the failure, the choice of kernel data over libvirt, the empty result on failure, and why successful reads can be cached. The revised retry wording matches the diff. [Marek asked for the rationale in the commit itself](https://github.com/QubesOS/qubes-core-admin/pull/910). | Keep the body.
- Commit 2 describes the PV and PVH cases, rejected assignment, repeated successful accesses and recovery after errors. The single-open assertion supports the revised wording. The separate `tests:` subject follows the repository guide §§3 and 5. | Keep the subject and body.
- Both `For:` trailers identify [the related PR](https://github.com/QubesOS/qubes-core-admin/pull/855) without claiming to close an issue (C5.1). Neither message needs verification folds or disclosure (D2.8). Both checks exited 0. No D0 wording violations found. | Keep both trailers.

CHOICE: Prefer the unprefixed first subject. It identifies dom0 directly while retaining the property name. Keep both revised bodies.

VERDICT: ready after the non-blocking changes
