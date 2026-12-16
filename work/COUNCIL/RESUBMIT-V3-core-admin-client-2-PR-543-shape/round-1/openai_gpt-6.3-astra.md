BLOCKING: none

NON-BLOCKING:
- Smallest fix | Remove both restore-only tags from qubes marked `backup-restore-in-progress` during finalization. The diff does only that.
- State ownership | `RestoreInDisposableVM.finalize_tags()` owns restored-qube cleanup. `qubesadmin/backup/dispvm.py:258-265` selects restored qubes, reads their tags once, removes the two reserved tags and reuses the list for the existing provenance check. No duplicate cleanup or scheduling was added.
- Existing helpers | Searched for `finalize_tags`, `dispvm_tag`, `storage_tag` and `tags.discard`. Keep the constants at `qubesadmin/backup/dispvm.py:134,138` and `Tags.discard()` at `qubesadmin/tags.py:84-89`. The membership check avoids unnecessary removal requests, consistent with [#499](https://github.com/QubesOS/qubes-core-admin-client/pull/499). `clear_old_tags()` at lines 163-168 operates on every qube before restoration and cannot replace finalization.
- Tests | Keep `qubesadmin/tests/backup/dispvm.py:264-270`. The existing `test_060_finalize_tags` fixture requires both removal calls for `restored1` and rejects either for `restored2`. Neither expectation tests only a guard. Delete nothing.
- Scope | No changed operators, defaults, public interfaces or unrelated behavior. The existing fallback tag and in-progress tag removal remain intact. The supplied shape check reports zero failures and zero warnings for the verified tree `36c8d59d6852214ecad7e39ea513dfbcc4f01a2f`.

CHOICE: n/a

VERDICT: ship
