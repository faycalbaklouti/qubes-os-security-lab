# RESUBMIT-V3-core-qubesdb lane notes

writer model: anthropic/claude-opus-5-5 (family.note 2026-12-16T02:33:25Z: Fable unavailable at lane start)
skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-16T02:40Z
guide read: qubes-core-qubesdb 2026-12-16T02:40Z (references/repos/qubes-core-qubesdb.md)

PR #88 head seen: d6b5e2834ba2fbb324be3b4cbcf5ec297fe21974 (snapshot taken 2026-12-16T01:58:57Z; no comments, no reviews)
Base: main ec6e82998c4a86d99ad7bd0ba1173a75c0029ba9 (version 4.3.4, unchanged since 8 Dec)
Earlier rework: RESUBMIT-CODE-core-qubesdb-w2 (15 Dec): internal review by openai/gpt-6.3-astra, no code, held. Nothing reused as code.

## Owner note (C1.2)

1. Owner: `struct qubesdb` in daemon/db-core.c holds the entries; `qubesdb_write()`
   and `qubesdb_remove()` are the only places that add, replace or free them.
   The policy "this write came from the VM" is known only in `handle_write()`
   (daemon/db-cmds.c), where `client == NULL` means vchan and `d->remote_name`
   is set only in dom0's per-VM daemon.
2. Existing helper: `discard_data_and_send_error()` (db-cmds.c) reads and drops
   the data of a refused message and answers QDB_RESP_ERROR; the repository guide
   names it as the helper to reuse (#72).
3. Siblings: the only other store entry point fed by the vchan is
   `handle_vchan_multiread_resp()`, valid only while `multiread_requested` is set,
   and only the VM daemon sets it (db-daemon.c:205-211, :257-272, :519-527, :1041-1047).
   dom0 treats a MULTIREAD response from the VM as an error. So `handle_write()` is
   the single VM-to-dom0 store path.
4. Places this patch will change: struct qubesdb (one counter), qubesdb_init,
   qubesdb_write, qubesdb_remove, handle_write, one constant.

## Duplication count (C3.7)

- store size bookkeeping (`db->size`): 0 places on base, 3 on head (write adds,
  write subtracts the old value, remove subtracts): one per mutation, no copy.
- refusal reply for a VM write: reuses discard_data_and_send_error (1 new call).
