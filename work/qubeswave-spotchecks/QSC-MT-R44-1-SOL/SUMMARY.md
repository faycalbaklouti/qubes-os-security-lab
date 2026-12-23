# Qubes R44 missed-defect triage

Source review classified 26 of the first 30 data rows. It found 18 functional or error-handling bugs and 8 lower-impact code notes. No matching duplicate was identified in the two local indexes.

| Result | Rows |
| --- | ---: |
| `bug-note` | 18 |
| `code-note` | 8 |
| `duplicate` | 0 |
| `refuted` | 0 |
| `sec-candidate` reported | 0 |
| Not assessed | 4 |

Rows 2, 3, 25, and 26 were not assessed and are omitted from `TRIAGE.tsv`. The review did not assess cross-boundary impact or assign live-verification priorities. The zero in the `sec-candidate` column is not a security conclusion.

## Functional bugs with the largest potential impact

### Row 24: Concurrent store creation can overwrite a new store

`Qubes.create_empty_store()` checks for an existing configuration before it initializes the new store (`qubes/app.py:1695-1706`). `save()` later takes a lock and replaces the file (`:1533-1574`). The lock opens the existing file if one is present and checks the timestamp only if the caller previously loaded a store (`:1616-1654`). Two administrative initializations can therefore both pass the existence check, and a later save can replace the first store instead of aborting.

### Row 21: VM removal can leave libvirt and Qubes with different records

`libvirt_undefine()` catches all libvirt errors, not just an already-absent domain (`qubes/vm/qubesvm.py:2805-2816`). Collection deletion then removes the VM from the application (`qubes/app.py:837-847`). The normal Admin API removal can continue to disk cleanup and save (`qubes/api/admin.py:1796-1822`), leaving libvirt with a stale definition. Separately, if a post-delete handler raises, collection deletion has already happened but the disposable ID is not recorded as recently used.

### Row 22: XenStore startup failure leaves a partially initialized connection

`VMMConnection` assigns the libvirt connection before opening XenStore (`qubes/app.py:186-211`). If opening XenStore raises after that assignment, the next call sees the cached libvirt connection and returns early. The `xs` property can then return `None` rather than retrying initialization or reporting the earlier error (`:236-246`).

### Row 20: Failed snapshot creation can leave loop devices attached

The snapshot script attaches file-backed inputs before querying their size or creating the mapper (`linux/system-config/create-snapshot:13-35, :38-61`). If either step fails, it exits without releasing the newly attached devices. The separate cleanup script expects a mapper node to look up the backing devices (`linux/system-config/destroy-snapshot:20-32, :61-73`). Repeated setup failures with different backing files can retain loop devices and file references.

## Verification scope

I read the checked-out source and relevant callers, then searched `live-qubes-queue.tsv` and `docs/submissions.md` for overlapping failure modes. The nearby submissions on bridge setup and firewall expiry describe different failures. No live Qubes testing, remote access, or source changes were part of this review.
