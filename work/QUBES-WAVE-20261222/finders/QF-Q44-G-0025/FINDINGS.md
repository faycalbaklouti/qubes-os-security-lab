# Findings: Q44-G-0025

## LEAD Q44-G-0025-01 | qubes-core-qrexec/agent/qrexec-agent.c:1066 | Bidirectional 4 KiB control-vchan AB-BA deadlock wedges victim qube qrexec

### Trust boundary and call chain
- **Trust boundary:** `cross-qube RPC` / `AppVM/TemplateVM -> victim qube (sys-net / sys-whonix / VaultVM / GuiVM)` (persistent denial of service wedging all subsequent qrexec calls to and from the victim qube, including `dom0 -> victim` management calls).
- **Victim agent call chain (in chunk `Q44-G-0025`):**
  1. `qubes-core-qrexec/agent/qrexec-agent.c:411` (`init`): initializes `ctrl_vchan` with 4096-byte read and 4096-byte write Xen vchan rings (`libvchan_server_init(0, VCHAN_BASE_PORT, 4096, 4096)`), blocking mode enabled (`qubes-core-vchan-xen/vchan/init.c:57`).
  2. `qubes-core-qrexec/agent/qrexec-agent.c:1066-1067` (`main`) -> `reap_children()` (`:808-836`) -> `release_connection()` (`:784-788`) -> `terminate_connection()` (`:790-806`) -> blocking `libvchan_send(ctrl_vchan, &data, sizeof(data))` (16 bytes, `MSG_CONNECTION_TERMINATED`), executed **without checking `libvchan_buffer_space(ctrl_vchan)`** and **before** draining `ctrl_vchan` at `:1137`.
  3. `qubes-core-qrexec/agent/qrexec-agent.c:1071-1083` (`main`): checks `libvchan_buffer_space(ctrl_vchan) > (int)sizeof(struct msg_header)` (only `> 8` bytes free) once, then adds up to `MAX_FDS` (256) `connection_info` FDs and up to `MAX_FDS` (256) `trigger_clients` FDs to `fds[]`.
  4. `qubes-core-qrexec/agent/qrexec-agent.c:1106-1132` (`main`) -> `handle_terminated_fork_client()` (`:981-990`) -> `release_connection()` (`:784-788`) -> blocking 16-byte `libvchan_send()` (`:804`), AND `handle_trigger_client_io()` (`:888-934`) -> blocking 8-byte `libvchan_send()` (`:921`) + blocking `write_vchan_all()` (`:923`, 161..65160 bytes) — all executed in one batch **without re-checking `libvchan_buffer_space(ctrl_vchan)`** and **before** reaching `while (libvchan_data_ready(ctrl_vchan)) handle_server_cmd();` at `:1137-1138`.
- **Paired dom0 daemon call chain (`victim`'s `qrexec-daemon` in dom0):**
  1. `qubes-core-qrexec/daemon/qrexec-daemon.c:1768-1777` (`main`): checks `libvchan_buffer_space(vchan) > (int)sizeof(struct msg_header)` (`> 8` bytes) once before polling up to `MAX_CLIENTS` (256) dom0 Unix client sockets.
  2. `qubes-core-qrexec/daemon/qrexec-daemon.c:1798-1803` (`main`): drains `handle_message_from_agent()` once, then loops over every ready dom0 client (`for (size_t i = 2; i < nfds; i++)`), calling `handle_message_from_client()` (`:748`) -> `handle_cmdline_body_from_client()` (`:560-690`) -> blocking `libvchan_send(vchan, hdr, 8)` (`:668`) and blocking `libvchan_send(vchan, params, hdr->len)` (`:681`, up to ~4096 bytes per `MSG_EXEC_CMDLINE`), without re-checking `libvchan_buffer_space(vchan)` or draining `vchan` between clients.

### Attacker-controlled input, vulnerable code, and failure mode
An untrusted peer qube allowed by qrexec policy to call a service on a victim qube (for example `qubes.UpdatesProxy+*` from a compromised TemplateVM to `sys-net`/`sys-whonix`, or an allowed service such as `qubes.Gpg2` to `vault`) controls the concurrency, service-argument length (up to ~3935 bytes per `MSG_TRIGGER_SERVICE4` without hitting `#11377`), and completion timing of incoming `MSG_EXEC_CMDLINE` requests delivered to the victim qube's `qrexec-daemon` in dom0.

Vulnerable code in `qubes-core-qrexec/agent/qrexec-agent.c:1066-1141`:
```c
        if (child_exited)
            reap_children();

        expire_trigger_clients();

        if (libvchan_buffer_space(ctrl_vchan) > (int)sizeof(struct msg_header)) {
            /* vchan has space, so poll for clients */

            nfds++; /* for trigger_fd */
            for (size_t i = 0; i < MAX_FDS; i++) {
                if (connection_info[i].pid != 0 && connection_info[i].fd != -1)
                    fds[nfds++] = (struct pollfd) { connection_info[i].fd, POLLIN | POLLHUP, 0 };
            }
            for (size_t i = 0; i < MAX_FDS; i++) {
                if (trigger_clients[i].fd != -1)
                    fds[nfds++] = (struct pollfd) { trigger_clients[i].fd, POLLIN | POLLHUP, 0 };
            }
        }
...
            for (size_t i = 0; i < MAX_FDS; i++) {
                if (connection_info[i].pid != 0 && connection_info[i].fd != -1) {
...
                    if (fd_info.revents)
                        handle_terminated_fork_client(i);
                }
            }

            for (size_t i = 0; i < MAX_FDS; i++) {
                if (trigger_clients[i].fd != -1) {
...
                    if (fd_info.revents)
                        handle_trigger_client_io(&trigger_clients[i]);
                }
            }

            assert(fds_checked == nfds);
        }

        while (libvchan_data_ready(ctrl_vchan))
            handle_server_cmd();
```

And the blocking writes in `handle_trigger_client_io` (`:921-924`) and `terminate_connection` (`:804`, called via `reap_children` at `:1067` and `handle_terminated_fork_client` at `:989`):
```c
    if (libvchan_send(ctrl_vchan, &client->hdr, sizeof(client->hdr)) != sizeof(client->hdr))
        handle_vchan_error("write hdr");
    if (!write_vchan_all(ctrl_vchan, client->params, client->hdr.len))
        handle_vchan_error("write params");
```

**What goes wrong:**
1. When multiple incoming RPC calls (`MSG_EXEC_CMDLINE`) totaling `> 4096` bytes arrive concurrently at the victim's `qrexec-daemon` (e.g., 2+ calls with ~3500-byte arguments, or ~70 short calls), `qrexec-daemon` enters its client loop (`qrexec-daemon.c:1800-1803`), fills the 4096-byte `dom0 -> victim` control ring, and blocks in `libvchan_send()` waiting for the victim's `qrexec-agent` to drain `ctrl_vchan`. Until that entire batch finishes, `qrexec-daemon` does not return to `handle_message_from_agent()` (`qrexec-daemon.c:1798`) to drain the reverse `victim -> dom0` ring.
2. While `qrexec-daemon` is mid-batch and not reading `victim -> dom0`, if the victim's `qrexec-agent` accumulates `> 4096` bytes of outgoing control messages (`MSG_CONNECTION_TERMINATED` at 16 bytes each from `reap_children()` / `handle_terminated_fork_client()`, plus any outbound `MSG_TRIGGER_SERVICE4` from `handle_trigger_client_io()` at 169..65168 bytes each), the 4096-byte `victim -> dom0` ring fills completely.
3. Because `main()` calls `reap_children()` unconditionally (`:1067`) and dispatches entire batches of `handle_terminated_fork_client()` (`:1116`) and `handle_trigger_client_io()` (`:1130`) after only a single `> 8`-byte check (`:1071`) — all **before** draining `ctrl_vchan` (`:1137`) — `qrexec-agent` blocks inside `libvchan_send()` / `write_vchan_all()` waiting for `qrexec-daemon` to drain `victim -> dom0`, while `qrexec-daemon` is blocked inside `libvchan_send()` waiting for `qrexec-agent` to drain `dom0 -> victim`.
4. Neither process ever wakes from `libvchan_send()`, permanently wedging qrexec for the victim qube (every subsequent `qvm-run`, RPC call, or graceful qrexec shutdown hangs until the daemon/agent or qube is killed).

### Preconditions under Qubes OS defaults and unverified assumptions
- **Default policy precondition:** Under `qubes-core-admin/qubes-rpc-policy/90-default.policy`, the only non-dom0, non-`@dispvm` `allow` rule is `qubes.UpdatesProxy * @type:TemplateVM @default allow target=sys-net` (and `target=sys-whonix` for `@tag:whonix-updatevm`). Opt-in policies (`qubes.Gpg2` to `vault`, `qubes.WindowIconUpdater` to `sys-gui`, or custom `allow` rules) also expose victim qubes.
- **Reverse-ring fill precondition (significant constraint):** `qrexec-daemon.c:479-516` (`allocate_vchan_port`) allocates ports with `step = 2` for non-dom0 peers, capping a single peer qube at `128` concurrent ports on the victim (`128 * 16 = 2048` bytes of `MSG_CONNECTION_TERMINATED`, half of the 4096-byte ring; `libxenvchan_buffer_space` returns up to full `4096` bytes on a 4096-byte ring). Even two straddling compromised peers (`domA < victim < domB`) only reach `256 * 16 = 4096` bytes (which leaves 0 bytes free without blocking on byte 4096 itself). Therefore, actually blocking `qrexec-agent` in the reverse direction requires one of:
  1. an allowed incoming service in the victim qube that itself invokes `qrexec-client-vm` (e.g., triggering `qubes.Notifications` or a relay/proxy call per request, ~190+ bytes each, so ~25 concurrent requests exceed 4096 bytes from a single attacker qube), OR
  2. two straddling compromised peers (`domA < victim < domB`) with `allow` rules to the victim plus at least one concurrent outbound `qrexec-client-vm` call from the victim (~180+ bytes) during the batch window, OR
  3. the victim independently generating `>= 2049` bytes of outbound `MSG_TRIGGER_SERVICE4` calls during the burst window from a single attacker qube.
- **Unverified assumptions:** Exact scheduling interleaving under live Xen vchan event delivery has not been executed (source review only); in `sys-net` specifically, `sys-net` typically has the lowest domid (`domid = 1`), so all TemplateVMs share the same 128 odd ports and cannot supply 256 ports without outbound triggers from `sys-net`.

### Decisive observation for verification
- Using a 4096-byte control-vchan pair connecting real `qrexec-daemon` and `qrexec-agent` binaries:
  1. Queue a single batch of ready `MSG_EXEC_CMDLINE` requests totaling `> 8192` bytes (e.g., 20 requests of ~1000 bytes each) into `qrexec-daemon` while simultaneously having `qrexec-agent` emit `> 4096` bytes of outgoing `MSG_CONNECTION_TERMINATED` + `MSG_TRIGGER_SERVICE4` messages (e.g., 25 local `qrexec-client-vm` triggers of ~200 bytes each, or 256 terminating children plus 1 local trigger).
  2. **Pre-fix observation:** Both `qrexec-daemon` and `qrexec-agent` stall indefinitely inside `libvchan_send()` / `write_vchan_all()` (observable via `/proc/<pid>/wchan` or stack trace showing both blocked in vchan wait), and a fresh `qvm-run` / `MSG_EXEC_CMDLINE` probe to the victim times out with zero progress.
  3. **Post-fix observation:** With incoming `ctrl_vchan` drained before outgoing writes and outgoing control messages queued non-blockingly (as in `qubes-core-qubesdb`) or bounded strictly to available `libvchan_buffer_space()`, all queued requests complete and subsequent probes succeed.

### Duplicate check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:** **New.**
  - `QubesOS/qubes-issues#11377` and `QubesOS/qubes-core-qrexec#261` (closed) cover a single `MSG_TRIGGER_SERVICE4` payload `> 4096` bytes causing the calling VM's `qrexec-daemon` to exit on single-call `libvchan_recv` (`qrexec-daemon.c:1545`), not a bidirectional control-ring AB-BA deadlock between `qrexec-agent` and `qrexec-daemon`.
  - `QubesOS/qubes-core-qrexec#259` covers the 1-second idle `ppoll` wakeup in `qrexec-agent.c:1062`, not vchan write backpressure or drain ordering.
  - `ref/tracker/audit/phase1/qrexec.md` does not list this deadlock.

### Comparison with r43 tree
- **Present in `r43`:** Yes. `r43/qubes-core-qrexec/agent/qrexec-agent.c:885-1145` is byte-identical to `r44/qubes-core-qrexec/agent/qrexec-agent.c:887-1147` (same `reap_children()` at `:1065`, same `> sizeof(struct msg_header)` check at `:1069`, same pre-drain loops at `:1104-1130`, and same `handle_server_cmd()` at `:1135`).

### Cross-repo variant check
- **`qubesidx.py similar r44:qubes-core-qrexec/agent/qrexec-agent.c:main -k 15`** and **`qubesidx.py query 'poll loop checks libvchan_buffer_space once then calls blocking libvchan_send or write_vchan_all before draining libvchan_data_ready' -k 15`** hits checked:
  1. `qubes-core-qrexec/daemon/qrexec-daemon.c:main` (`1691-1812`): **Direct symmetric variant (vulnerable half of the same AB-BA pair).** Checks `libvchan_buffer_space(vchan) > (int)sizeof(struct msg_header)` once (`:1768`), drains `vchan` once (`:1798`), then loops through all ready dom0 client FDs (`:1800-1803`) calling blocking `libvchan_send()` (`:668`, `:681`) without re-checking buffer space or draining `vchan`.
  2. `qubes-core-qubesdb/daemon/db-daemon.c:mainloop` (`471-591`) + `db-cmds.c:vchan_write_nonblock` (`145-155`) / `write_vchan_or_client` (`162-231`): **Safe.** Uses non-blocking bounded writes capped to `libvchan_buffer_space()` with an outgoing `vchan_buffer` queue and drains `libvchan_data_ready()` before handling client sockets.
  3. `qubes-core-qrexec/libqrexec/process_io.c:qrexec_process_io` (`93-407`): **Safe.** Caps each data write to `libvchan_buffer_space()` and drains incoming vchan data inside the same poll loop.
  4. `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:data_loop` (`294-400`): **Mostly safe** (uses non-blocking `vchan_wr` bounded by `libxenvchan_buffer_space` in the main select loop), except on local socket EOF (`:352-355`) where `while (insiz) { vchan_wr(state->ctrl); libxenvchan_wait(state->ctrl); }` waits to flush without reading incoming vchan data (separate chunk/component).

### Confidence
- **`low`** — The blocking write / drain-order / insufficient `> 8`-byte pre-check flaw in `qrexec-agent.c:main()` (and symmetrically in `qrexec-daemon.c:main()`) is definitely present in the code, and a confirmed AB-BA deadlock permanently wedges the victim qube's qrexec. However, triggering it strictly from a single untrusted peer qube under default Qubes OS policies (`90-default.policy`) is constrained by `allocate_vchan_port()`'s 128-port-per-peer limit (`128 * 16 = 2048` bytes `< 4096` bytes), so reaching a full 4096-byte reverse ring requires either a victim service that emits outbound `qrexec-client-vm` calls per request, concurrent outbound trigger traffic from the victim, or two straddling compromised peers plus an outbound trigger during the burst window.
