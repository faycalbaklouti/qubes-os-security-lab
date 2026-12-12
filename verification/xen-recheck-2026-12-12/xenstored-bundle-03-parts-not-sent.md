# C xenstored bundle 03: the parts that are not going upstream, and why

Patch [`03-xen-staging-xenstored-0001-connection-reset-target-release.patch`](../../patches/verified/ecosystem-xenstored-20261211/03-xen-staging-xenstored-0001-connection-reset-target-release.patch) bundled about seven changes. Only two of them fix bugs a guest can reach. Those two went upstream as a two-patch RFC on 12 December 2026 ([`<179706346248.2832069.3370258683460011985@proton.me>`](https://lore.kernel.org/all/179706346248.2832069.3370258683460011985@proton.me/)). See [the release note](xenstored-release-stubdom-reference.md) and [the reset note](xenstored-conn-reset-dangling-in.md).

The rest is dropped. Each part was re-checked against xen.git `staging` `fd1959f8f6f5` with the same ASan/UBSan harness (real `tools/xenstored/*.c`, Xen libraries mocked).

| Part of 03 | Bug on staging? | Who can reach it | Verdict |
|---|---|---|---|
| `do_check_domain()` rewritten to use `disconnect_domain()` | No memory error. Harness mode 5 (guest dies while its stubdomain is alive, stubdomain sends a request, then dies) passes on unpatched staging. The connection is handed to the stubdomain on purpose and freed when it dies. | n/a | Dropped, no bug shown |
| `do_set_target()`: drop the old reference on retarget | No. Mode 7 (retarget 3->2, then 3->4, all die) frees every connection on unpatched staging. | dom0 only | Dropped, no bug shown |
| `do_set_target()`: reject target cycles | Yes, a leak. Mode 8 (3->2 and 2->3) leaves both connections, their domain structs and ring mappings allocated after both domains die. | dom0 only (`XS_SET_TARGET` is privileged). `libxl` never sets a cycle. | Dropped: dom0 attacking dom0 |
| Purge delayed requests in `ignore_connection()` and `domain_conn_reset()` | Yes. Mode 9: while an admin's live update is pending, a guest's delayed `XS_TRANSACTION_START` still runs after its connection is ignored and creates a transaction on it. | A guest, but only while dom0 has a live update pending | Dropped: the only effect is an open transaction on the guest's own dead connection, which any guest can already hold by simply leaving a transaction open. 03's version also freed requests that `lu_status->in` still points to, so it would need rework. |
| `lu_abort_for_conn()` | No bug shown. `lu_status` is a talloc child of the connection that started the live update, so freeing that connection already ends it. | dom0 only | Dropped |
| `memcpy(dst, NULL, 0)` guards in `write_node_raw()` and `add_child()` | Undefined behaviour under C17 that UBSan reports on almost every node write (`core.c:850`, `core.c:852`). glibc never reads the pointer, nothing after the call depends on it, and C2y makes it defined. | Anyone, no effect | Dropped: no observable effect |
| `fd >= 0` checks in `destroy_conn()`, `initialize_fds()` and the live-update dump | Not separate bugs. 03 needed them because it left a domain connection alive without a domain. The two-patch fix doesn't create that state. | n/a | Not needed |

Not run: any of the above on a live system. The table reflects the harness and source reading only.
