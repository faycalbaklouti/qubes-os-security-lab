# Qubes R4.4 missed-defect triage: rows 31–59

All 29 notes were classified against the local R4.4 source. The strongest findings concern backup and volume replacement: a backup can overwrite another backup, and a failed ZFS replacement can leave neither copy at the destination. The review did not establish a cross-boundary impact for any row.

| Verdict | Count |
|---|---:|
| `sec-candidate` | 0 |
| `bug-note` | 22 |
| `code-note` | 6 |
| `duplicate` | 1 |
| `refuted` | 0 |
| Total | 29 |

This was a source-only review of the named functions and relevant callers, with a duplicate check against `live-qubes-queue.tsv` and `submissions.md`. There was no live reproduction or upstream freshness check. All priorities are `none`. Row 46 matches queue entry `VAR-13`; the similarly named LVM and deferred-template entries describe different failures.

## Higher-impact functional findings

### Data preservation and storage consistency

- Row 45, failed ZFS replacement can remove the destination. `storage/zfs.py:2116-2124` removes an existing destination before renaming the temporary dataset. If the rename itself fails, both callers remove the temporary dataset during rollback (`2159-2162`, `2202-2205`). The old destination is not restored. This requires an existing destination and a rename failure after successful removal.
- Row 55, backups can collide in the same target directory. `qubes.Backup:9-11` uses a timestamp with one-second resolution and writes without reserving a unique filename. Two authorized jobs targeting the same directory in that interval can overwrite one another or leave one unusable archive. The caller in `qubes/api/admin.py:2535-2546` serializes jobs by profile, not by destination directory.
- Row 37, a failed callback can be reported after a successful import. `storage/callback.py:556-557` runs the completion hook after the backend finishes the import. A failing configured hook makes `qubes/api/internal.py:272-278` report failure even if the backend has already replaced the volume. The error does not imply that the old contents remain.
- Row 38, an online resize can update the file but not the running device. `storage/file.py:354-371` truncates the file before looking up its loop device. If that lookup fails without a matching line, the backend records the new size and returns without updating the running device. A later guest-side resize may still surface its own error (`storage/__init__.py:708-723`).
- Row 42, reflink cleanup can interrupt a sibling volume's startup. The prefix match at `storage/reflink.py:240-243` can select a temporary `private-changes` image while cleaning `private` in the same pool and VM directory. `storage/__init__.py:837-858` starts volumes concurrently; an unlinked temporary image cannot be renamed into place.
- Row 43, cancelling a reflink operation can release its lock before it stops writing. `storage/reflink.py:58-60` awaits a thread. Once the worker is running, cancellation can unwind the async lock (`storage/__init__.py:282-284`) while the worker continues. A later operation can then update the same volume before the first operation finishes.
- Row 44, a ZFS pool can ignore its documented retention setting. `storage/zfs.py:608` defaults the volume setting to `False`, even when the pool was configured to keep snap-on-start volumes after shutdown. Without a per-volume override, `2497-2511` removes the volume after shutdown, so its contents are not available for inspection.

### Qube startup and configuration

- Row 34, rejecting a custom persistence setting can still block the next start. `features.py:84-95` writes the feature before the handler in `ext/custom_persist.py:107-121` validates it. The failed API call does not save, but it leaves the value in memory. Startup validates it again at `97-105` and fails until the value is corrected or removed.
- Row 40, restarting with an inactive dirty LVM snapshot can leave the expected device unavailable. `storage/lvm.py:807-814` calls `_activate` for a dirty persistent volume, but `461-471` activates the current LV. With snapshots enabled, startup uses the snapshot at `856-867`, so activating only the base LV is not enough if the snapshot is inactive.
- Row 47, changing templates can reset an explicit volume setting. `vm/appvm.py:36-43` rebuilds eligible snap-on-start volume configs from class defaults instead of preserving per-volume overrides. This can change an explicitly read-only root volume back to the writable default. The review did not establish a change to a separate storage protection.
- Row 48, cancelling disposable startup can leave misleading readiness state. `vm/dispvm.py:737-748` catches cancellation during the readiness waits, including cancellation of the handler itself. The handler can still mark preloading complete at `763-769` without all checks finishing. On exceptional exit it does not drain all outstanding readiness tasks.
