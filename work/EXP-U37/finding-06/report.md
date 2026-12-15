# EXP-U37-06: SecureDrop Inbox source-key pin bypassed by delete-then-reinsert

securedrop-client#3563 added a trust-on-first-use pin for a source's key: the SQLite trigger `sources_key_material_immutable` aborts any `UPDATE` that changes a stored source's `public_key` or `fingerprint` (fixing #2955). The trigger only runs on `UPDATE`. The sync code deletes a source when the server leaves it out of `/api/v1/index` (`reconcileIndex`) or sends `null` for it in a batch (`updateSources`). A later sync can then insert the same source UUID with a different key, and nothing stops it. Replies are encrypted to the stored key (`addPendingReplySentEvent` passes `sourceMetadata.public_key` to `encryptSourceMessage`). So after the swap, the journalist's next reply to that source is encrypted to the new key. `items_source_immutable` and `items_kind_immutable` have the same update-only gap.

## Attacker and impact

- Attacker: a compromised SecureDrop server, or a compromised sd-proxy (it relays every API response).
- Gained: the attacker can decrypt replies the journalist writes to an existing source after the swap. The source vanishes and reappears in the journalist's list, which a journalist may notice.
- Limits: the maintainer noted in #2955 that someone who has compromised the server "has other methods of reading plaintext". This is a bypass of a hardening control, suggested tag `[bug:low]`.

## Evidence

Live in the installed sd-app (`poc/verify-finding-06.log`): a scratch SQLite database built inside sd-app from the installed client's 12 shipped migrations (`/usr/lib/securedrop-app/resources/migrations`, up to `20260805000000_immutable_source_key.sql`) with its bundled `dbmate`. The running Inbox application and the journalist's real database were not touched.

| Check | stock | patched | reverted |
|---|---|---|---|
| direct key update | blocked | blocked | blocked |
| delete, then re-add source with a new key | **accepted** (`ATTACKER_PUBKEY_B`) | blocked | **accepted** |
| delete, then re-add item with a new source and kind | **accepted** | blocked | **accepted** |
| same-key re-add, metadata update, delete, new source | work | work | work |

Harness on aws2 (same result, no Qubes): SQLite 3.45.1 with the client's real `app/src/main/database/schema.sql` (main 72630be6f5) and the client's exact upsert and delete statements. Output from `poc/verify-finding-06-sqlite-harness.log`:

```
=== ARM STOCK ===
2. in-place key change via upsert: REJECTED (sources key material is immutable)
3. source omitted from server index -> client deletes S1: OK
4. next sync re-adds S1 with KEY-REPLACED: ACCEPTED
RESULT STOCK: stored public_key for S1 = KEY-REPLACED

=== ARM PATCHED ===
3/4. delete-then-reinsert with new key: REJECTED (sources key material is immutable)
5. re-add of S1 with its original key: ACCEPTED
RESULT PATCHED: stored public_key for S1 = KEY-ORIGINAL
```

Reproduce: `python3 poc/f06_sqlite_harness.py <securedrop-client checkout> patch/06-securedrop-client-pin-source-keys-and-items.patch`.

## Patch (prototype)

`patch/06-securedrop-client-pin-source-keys-and-items.patch` adds a migration with append-only pin tables (`source_key_pins`, and item identity pins) that are checked on `INSERT` as well as `UPDATE`, plus a datastore test. It was written in this lane by Gemini 4 Neon and Claude Opus 5.5, not by Fable, and needs a Fable rewrite. One design question is left for the maintainers: pins outlive a source deleted on purpose, so a source that truly re-keys can't come back under the same UUID.

## Reporting

It bypasses a control that came from a Bugcrowd report, so any report goes privately to security@freedom.press (their `SECURITY.md`), never as a public issue. Tracker-only until the orchestrator decides.
