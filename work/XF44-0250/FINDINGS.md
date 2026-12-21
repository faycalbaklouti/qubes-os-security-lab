# Findings — Chunk X44-0250 (`tools/xenstored/core.c:2930-3341`, tree `r44`)

## LEAD X44-0250-01 | tools/xenstored/core.c:2956 | Zero-length input buffer from xenbus ring race causes fwrite(..., 0, 1, fp) failure and aborts xenstored live-update

- **Path from attacker to the line**:
  1. Guest writes shared xenbus ring index `intf->req_prod` (`struct xenstore_domain_interface`) and signals its XenStore event channel.
  2. `core.c:2867` (`main`): calls `conn_can_read(conn)` -> `core.c:435` (`conn_can_read`) -> `domain.c:526,540` (`domain_can_read`), which reads `intf->req_cons != intf->req_prod` from shared guest memory and returns `true`.
  3. `core.c:2868` (`main`): calls `handle_input(conn)` (`core.c:2165`). At `core.c:2171-2172`, `conn->in` is allocated via `new_buffer(conn)` (`core.c:1008-1018`) with `inhdr = true` and `used = 0`.
  4. `core.c:2183` (`handle_input`): calls `conn->funcs->read(conn, in->hdr.raw + in->used, sizeof(in->hdr) - in->used)` -> `domain.c:489` (`readchn`). At `domain.c:497-498`, `readchn` re-reads `intf->req_cons` and `intf->req_prod`. If the guest resets `intf->req_prod = intf->req_cons` between `domain_can_read` and `readchn`, `check_indexes(cons, prod)` (`domain.c:433-436`) passes (`0 <= XENSTORE_RING_SIZE`), `get_input_chunk` (`domain.c:448-456`) sets `avail = 0`, and `readchn` returns `0`.
  5. `core.c:2189-2191` (`handle_input`): adds `bytes = 0` to `in->used`, sees `in->used != sizeof(in->hdr)`, and returns, leaving `conn->in != NULL` with `conn->in->inhdr == true` and `conn->in->used == 0` indefinitely (until the guest sends another byte).
  6. Later, when dom0 runs `xenstore-control live-update`: `control.c:364` (`do_control`) -> `lu.c:481` (`do_control_lu`) -> `lu.c:454` (`lu_start`) -> `lu.c:404,433` (`do_lu_start`) -> `lu.c:308,333` (`lu_dump_state`) -> `domain.c:2130,2158,2172` (`dump_state_connections`) -> `core.c:2932,2956` (`dump_state_buffered_data`) -> `core.c:2913,2920` (`dump_input_buffered_data`).

- **What the attacker controls and what goes wrong**:
  - The attacker controls `intf->req_prod` in its own shared xenbus ring page. Because `domain_can_read` (`domain.c:540`) and `readchn` (`domain.c:498`) fetch `intf->req_prod` separately, resetting `req_prod` back to `req_cons` between the two reads makes `readchn` return `0` after `handle_input` has already allocated `conn->in` with `inhdr = true` and `used = 0`.
  - In `tools/xenstored/core.c:2956`, `dump_state_buffered_data` calls `dump_input_buffered_data` unconditionally whenever `c->in` is non-NULL, and `dump_input_buffered_data` (`tools/xenstored/core.c:2917-2921`) passes `hlen = 0` directly to `fwrite`:
    ```c
    /* tools/xenstored/core.c:2913-2929 */
    static const char *dump_input_buffered_data(FILE *fp,
                                                const struct buffered_data *in,
                                                unsigned int *total_len)
    {
        unsigned int hlen = in->inhdr ? in->used : sizeof(in->hdr);

        *total_len += hlen;
        if (fp && fwrite(&in->hdr, hlen, 1, fp) != 1)
            return "Dump read data error";
        if (!in->inhdr && in->used) {
            *total_len += in->used;
            if (fp && fwrite(in->buffer, in->used, 1, fp) != 1)
                return "Dump read data error";
        }

        return NULL;
    }

    /* tools/xenstored/core.c:2956-2957 */
    if (c->in && (ret = dump_input_buffered_data(fp, c->in, &len)))
        return ret;
    ```
  - On the first pass (`fp == NULL`, `domain.c:2158`), `dump_input_buffered_data` adds `0` to `len` and succeeds. On the second pass (`fp != NULL`, `domain.c:2172`), `fwrite(&in->hdr, 0, 1, fp)` is called with `size = 0, nmemb = 1`. By C11 <public-ip> / POSIX, `fwrite` returns `0` when `size == 0`, so `!= 1` evaluates true and `dump_input_buffered_data` returns `"Dump read data error"`. (Contrast with `core.c:2922` and `core.c:2977`, which explicitly guard `in->used` and `out->hdr.msg.len` non-zero before calling `fwrite`.)
  - Consequences:
    - `shown`: `dump_state_buffered_data` returns `"Dump read data error"`, `dump_state_connections` and `lu_dump_state` abort, and `do_lu_start` replies `"Dump read data error"` and cancels live-update (even when invoked with `-F` to force past long-running transactions).
    - `shown`: No memory corruption, crash, privilege escalation, or information leak occurs; `xenstored` continues running normally, but dom0 cannot live-update `xenstored` until that guest writes at least one byte to its xenbus ring or is destroyed.

- **Preconditions under Qubes defaults**:
  - Any unprivileged qube with a xenbus ring (PVH AppVM, HVM qube, PV stub domain, or driver domain such as `sys-net` / `sys-usb`) can execute the ring-index double-fetch under default Qubes OS settings (no special XSM policy or config required).
  - Triggering `dump_state_buffered_data` requires dom0 to initiate `xenstore-control live-update`. Could not establish any automated Qubes OS service or upgrade hook that runs `xenstore-control live-update` by default (`qubes-vmm-xen/xen.spec.in` and `qubes-core-admin` do not call it; `xenstored` is packaged with live-update enabled because `O_CLOEXEC` is defined on Linux and `xenstore-control` is installed via `%{_bindir}/xenstore-*`).

- **Decisive observation for a lab test**:
  - Observe a running C `xenstored` where one unprivileged guest connection has `conn->in != NULL`, `conn->in->inhdr == true`, and `conn->in->used == 0` (reached when `domain_can_read` sees `req_prod != req_cons` and `readchn` immediately reads `req_prod == req_cons` and returns `0`).
  - Run `xenstore-control live-update -F /usr/sbin/xenstored` from dom0 and observe the command failing with `"Dump read data error"` while `xenstored` remains alive on the old PID, whereas after the guest sends a byte (or with a guard `if (!hlen) return NULL;` / `if (fp && hlen && fwrite(...))`) the same `live-update` command succeeds with `"OK"`.

- **Duplicate search**:
  - Newest upstream tree (`QubesOS/xen` `dev-qubes` HEAD `119f9b8f47`, `tools/xenstored/core.c`): `git log -L 2913,3001:tools/xenstored/core.c` shows the bug is still unfixed at HEAD (present since `ed6eebf17d` "tools/xenstore: dump the xenstore state for live update" and refactored into `dump_input_buffered_data` in `54f73e6fc6` "tools/xenstored: Dump delayed requests").
  - `xsa-history.tsv`: none of the 16 XSAs on `tools/xenstored/core.c` cover `dump_state_buffered_data` or `dump_input_buffered_data`.
  - Tracker grep (`/srv/qubes-lab/tracker/advisories/`, `docs/`, `proofs/`): zero hits for `dump_state_buffered_data`, `dump_input_buffered_data`, or `"Dump read data error"`.

- **Comparison with `r43`**:
  - Identical code in `r43` (`tools/xenstored/core.c:2877-2893` `dump_input_buffered_data` and `2896-2965` `dump_state_buffered_data`, call site at line `2920`).

- **Variants checked**:
  - `xenidx.py similar r44:tools/xenstored/core.c:dump_state_buffered_data -k 15` and `xenidx.py query --tree r44 "fwrite state dump buffered data length zero error" -k 15`:
    - `tools/xenstored/core.c:dump_input_buffered_data:2913-2929`: direct callee containing the unguarded `fwrite(&in->hdr, hlen, 1, fp) != 1` at line 2920 (part of this same defect; sits in adjacent chunk `X44-0249`).
    - `tools/xenstored/core.c:dump_state_node:3048-3093`: safe (`pathlen = strlen(...) + 1 >= 1`, `datalen` guarded by `if (node->hdr.datalen && fwrite(...))` at line 3084).
    - `tools/xenstored/core.c:dump_state_global:2896-2911`: safe (fixed `sizeof(head) == 8`, `sizeof(glb) == 8`).
    - `tools/xenstored/domain.c:dump_state_connections:2130-2188`, `dump_state_domain:2298-2335`, `dump_state_glb_quota:2364-2401`: safe (all `fwrite` sizes strictly positive).
    - `tools/xenstored/lu.c:lu_write_response:63-78` and `tools/xenstored/utils.c:dump_state_align:66-81`: safe (`sizeof(msg) == 16`, `sizeof("OK") == 3`; `dump_state_align` returns early when `!(len & 7)` so `8 - len` is `1..7`).
    - `tools/xenstored/watch.c:dump_state_watches:320-375`: no zero-size `fwrite` (`path_len >= 1`, `token_len >= 1`; has the separate already-tracked XSA-514 follow-up `sizeof(sw)` vs `sizeof(swe)` at line 357, recorded in tracker advisory `60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap.md`).

- **Optional features / modes / parameters**:
  - `NO_LIVE_UPDATE` compile-time guard (`tools/xenstored/core.h:41-52`): unset by default on Linux (`O_CLOEXEC` is defined in glibc `<fcntl.h>`), so live-update is compiled into Qubes `xenstored` (`qubes-vmm-xen/xen.spec.in` builds Linux C `xenstored` and ships `%{_bindir}/xenstore-*` including `xenstore-control`). The guest cannot enable or disable it.
  - Invoking `xenstore-control live-update`: dom0-only (`control.c:343` checks `domain_is_unprivileged(conn)`). Qubes default is not to invoke it automatically (no references in `qubes-vmm-xen/xen.spec.in`, `tools/hotplug/Linux/systemd/xenstored.service.in`, `launch-xenstore.in`, or `qubes-core-admin`); a guest cannot trigger live-update itself.

- **Ratings**:
  - `defect: high` — Clear C/POSIX `fwrite(..., 0, 1, fp) != 1` bug in `dump_state_buffered_data:2956` -> `dump_input_buffered_data:2920` reachable whenever `c->in` has `inhdr == true && used == 0`, which is reachable via the `domain_can_read`/`readchn` xenbus ring race.
  - `trigger under Qubes defaults: low` — Any unprivileged guest can win the ring race to leave `c->in` in the zero-used state, but live-update is only triggered manually by dom0 (not used by Qubes OS defaults) and the impact is limited to aborting live-update rather than crashing `xenstored` or crossing isolation boundaries.
