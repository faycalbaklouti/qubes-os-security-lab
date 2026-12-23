# Audit Summary: Q44-G-0057

- **Chunk**: `Q44-G-0057` (`qubes-core-qubesdb/daemon/db-daemon.c:1-869`, tree `r44`, class `G`)
- **Comparison tree (`r43`)**: `qubes-core-qubesdb/daemon/db-daemon.c` is byte-for-byte identical between `r43` and `r44` (`diff -u` empty).
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Ledger Counts (`LEDGER.tsv`)
- **Total functions**: 21
- **clean**: 19
- **lead**: 2 (`mainloop` POSIX `471-591`, `init_vchan` `707-752`)
- **unreachable**: 0
- **not-built**: 0

## Leads Grouped by Confidence (`FINDINGS.md`: 4 leads total)

### High (4)
1. **Q44-G-0057-01** (`qubes-core-qubesdb/daemon/db-daemon.c:541`, `mainloop` POSIX): Unbounded `while (libvchan_data_ready(d->vchan))` drain loop lets any untrusted qube starve dom0 local clients and `SIGTERM` indefinitely, and freeze dom0's single-threaded `qubesd` across all qubes via `qubes.FeaturesRequest` / `qubes.NotifyTools`. **Status**: New (also affects `r43`; sibling variants in `qrexec-daemon.c:1799` and `pacat-simple-vchan.c:454`).
2. **Q44-G-0057-02** (`qubes-core-qubesdb/daemon/db-daemon.c:729`, `init_vchan` / `mainloop` `509-552`): Unthrottled vchan server reinitialization allocates 3 fresh dom0 `xen_gntalloc` grant pages on every guest disconnect or invalid message; any ordinary AppVM/DispVM keeping prior grants mapped can exhaust dom0's global `1024`-page `xen_gntalloc` pool (~340 reconnects) across all qubes and flood `/var/log/qubes/qubesdb.<vm>.log`. **Status**: New (also affects `r43`; distinct from `ADV:61-MEDIUM` `qubes.GetDate`, which requires a compromised `clockvm`).
3. **Q44-G-0057-03** (`qubes-core-qubesdb/daemon/db-daemon.c:729`, `init_vchan`): `libvchan_server_init()` leaves dom0 vchan in blocking mode (`blocking = 1`) and `init_vchan()` never calls `libvchan_set_blocking(d->vchan, false)`, enabling shared-ring double-fetch TOCTOU hangs in `libvchan_write()` and `libvchan_recv()` (immune to `SIGTERM` via `EINTR` retry in `libvchan__wait_event`) that amplify to a dom0 `qubesd` freeze via `qubes.FeaturesRequest`. **Status**: Already reported upstream as `QubesOS/qubes-issues#7269` (dropped from PR `#88` rev2 as untested; still unfixed in `r44` and `r43`).
4. **Q44-G-0057-04** (`qubes-core-qubesdb/daemon/db-daemon.c:508`, `mainloop` POSIX): Unconditional `libvchan_wait(d->vchan)` on `fds[2].revents` enters `qubes-core-vchan-xen/vchan/io.c:328-360`'s infinite 10-second `poll()` loop (ignoring `SIGTERM`) on Xen < 4.22 when a connected guest sets `ring->cli_live = 2` and any unrelated domain exits to fire `@releaseDomain`, freezing `qubesdb-daemon` and amplifying to `qubesd` via `qubes.FeaturesRequest`. **Status**: New (also affects `r43` on Xen 4.19; sibling variant in `qubes-core-qrexec/libqrexec/process_io.c:315`).

### Medium (0)
- None.

### Low (0)
- None.
