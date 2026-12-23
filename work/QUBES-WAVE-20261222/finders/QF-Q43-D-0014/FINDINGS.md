# Findings: Chunk Q43-D-0014

## LEAD Q43-D-0014-01 | qubes-core-qrexec/agent/qrexec-agent.c:1069 | Blocking control-vchan writes before draining incoming dom0 messages allow bidirectional ctrl_vchan deadlock

- **Trust boundary**: `cross-qube RPC` (compromised peer qube with an allowed qrexec policy -> victim qube's `qrexec-agent` and its dom0 `qrexec-daemon`, e.g., `TemplateVM -> sys-net`/`sys-whonix` via `qubes.UpdatesProxy`, or `AppVM -> VaultVM` via `qubes.Gpg2`).
- **Call chain**:
  - Victim `qrexec-agent` side: `main()` (`qubes-core-qrexec/agent/qrexec-agent.c:1064-1136`) -> `reap_children()` (`qrexec-agent.c:1065`, calling `release_connection()` -> `terminate_connection()` -> blocking `libvchan_send()` at `qrexec-agent.c:789`), `handle_terminated_fork_client()` (`qrexec-agent.c:1114` -> `987` -> `release_connection()` -> blocking `libvchan_send()` at `789`), and `handle_trigger_client_io()` (`qrexec-agent.c:1128` -> blocking `libvchan_send()` at `919` and blocking `write_vchan_all()` at `921`), all executed **before** `while (libvchan_data_ready(ctrl_vchan)) handle_server_cmd();` (`qrexec-agent.c:1135-1136`).
  - Paired dom0 `qrexec-daemon` side for the victim qube: `main()` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1775-1808`) -> `handle_message_from_client()` (`1807`) -> `handle_cmdline_message_from_client()` (`709`) -> `handle_cmdline_body_from_client()` (`668-682`, blocking `libvchan_send()` into the 4096-byte dom0 -> victim `ctrl_vchan` ring without re-checking `libvchan_buffer_space(vchan)` across clients in the loop).
- **Attacker control and vulnerable code**:
  - Both directions of `ctrl_vchan` use a 4096-byte blocking ring (`qrexec-agent.c:409`: `libvchan_server_init(0, VCHAN_BASE_PORT, 4096, 4096)`).
  - An untrusted peer qube allowed by policy to invoke a service on the victim qube triggers concurrent `MSG_EXEC_CMDLINE` requests forwarded by dom0's `qrexec-daemon` into the 4096-byte dom0 -> victim ring (filling it and blocking `qrexec-daemon` inside `libvchan_send()`), and controls when its existing connections close (producing 16-byte `MSG_CONNECTION_TERMINATED` messages from `qrexec-agent` into the 4096-byte victim -> dom0 ring).
  - Vulnerable code in `qubes-core-qrexec/agent/qrexec-agent.c:1064-1136`:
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
        if (nfds > 1) {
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
  - And in `qubes-core-qrexec/agent/qrexec-agent.c:919-922`:
    ```c
    if (libvchan_send(ctrl_vchan, &client->hdr, sizeof(client->hdr)) != sizeof(client->hdr))
        handle_vchan_error("write hdr");
    if (!write_vchan_all(ctrl_vchan, client->params, client->hdr.len))
        handle_vchan_error("write params");
    ```
  - What goes wrong: `main()` checks `libvchan_buffer_space(ctrl_vchan) > 8` only once, then dispatches up to 256 `handle_terminated_fork_client()` calls (`16 B` each via blocking `libvchan_send`) and up to 256 `handle_trigger_client_io()` calls (`169..65168 B` each via blocking `libvchan_send` + `write_vchan_all`) before ever calling `handle_server_cmd()` to drain the incoming dom0 -> victim ring (`reap_children()` also does blocking `libvchan_send` before draining). If `qrexec-daemon` simultaneously blocks in `libvchan_send()` after filling the 4096-byte dom0 -> victim ring with queued `MSG_EXEC_CMDLINE` requests while `qrexec-agent` blocks in `libvchan_send()`/`write_vchan_all()` after filling the 4096-byte victim -> dom0 ring, both processes deadlock permanently and the victim qube loses all qrexec functionality (both incoming from dom0 and outgoing) until restarted.
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Requires at least one `allow` qrexec policy from a compromised peer qube to the victim qube (present by default for e.g. `TemplateVM -> sys-net`/`sys-whonix` via `qubes.UpdatesProxy`, or in split-GPG setups for `AppVM -> vault` via `qubes.Gpg2`).
  - Importantly, `allocate_vchan_port()` (`qrexec-daemon.c:506`) limits a single peer qube to 128 concurrent incoming ports (`step = 2`), so terminating all 128 connections yields at most `128 * 16 = 2048 B < 4096 B` of `MSG_CONNECTION_TERMINATED` in the victim -> dom0 ring. Even two compromised peers of opposite domid parity leave `256 - k` existing connections (`< 4096 B`) when `k` new calls are filling the dom0 -> victim ring. Therefore, triggering the deadlock requires the victim qube itself to also emit concurrent outgoing `MSG_TRIGGER_SERVICE4` traffic (at least `> 2048 B` with one peer, or `>= 1` outgoing request alongside two opposite-parity peers) inside the timing window while `qrexec-daemon` is blocked in `libvchan_send()`.
  - Unverified assumption: exact `libxenvchan` ring capacity behavior when filling to 4096 bytes vs 4095 bytes on Xen 4.19 (source-only review; not run live). Note also that if `08-qubes-core-qrexec-chunk-large-ctrl-vchan.patch` (switching `qrexec-daemon` `libvchan_send`/`libvchan_recv` to blocking `write_vchan_all`/`read_vchan_all`) is merged, a single `> 4096`-byte message in each direction deadlocks directly without needing a burst of small messages.
- **Decisive observation for verification**:
  - Using a pair of connected `qrexec-agent` and `qrexec-daemon` processes over a 4096-byte bidirectional vchan (or `libvchan-socket` with a 4096-byte socket buffer), queue `> 4096` bytes of `MSG_EXEC_CMDLINE` into `qrexec-daemon` simultaneously with `> 4096` bytes of `MSG_CONNECTION_TERMINATED` + `MSG_TRIGGER_SERVICE4` into `qrexec-agent`: observe both processes permanently blocked inside `libvchan_send`/`write_vchan_all` with no further qrexec calls succeeding, versus draining cleanly once both sides drain incoming messages first and bound non-blocking writes by available `libvchan_buffer_space()`.
- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **new** (not in QSBs, advisories, or open submissions).
  - Distinct from `QubesOS/qubes-issues#11377` (`ADV:25-LOW`, single `> 4 KiB` argument causing `libvchan_recv` failure/exit in `qrexec-daemon`) and distinct from `QubesOS/qubes-core-qrexec#259` (1-second idle wakeup). The queued tracker patch `08-qubes-core-qrexec-chunk-large-ctrl-vchan.patch` replaces `libvchan_send`/`libvchan_recv` with blocking `write_vchan_all`/`read_vchan_all` and does not resolve bidirectional blocking deadlock.
- **Other tree (`r44`) status**:
  - **Same vulnerable code present in `r44`**: `trees/r44/qubes-core-qrexec/agent/qrexec-agent.c:887-1147` is byte-for-byte identical to `r43` lines `885-1145`, and `trees/r44/qubes-core-qrexec/daemon/qrexec-daemon.c:1768-1806` has the identical single `libvchan_buffer_space(vchan) > 8` check before looping blocking client writes.
- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-qrexec/agent/qrexec-agent.c:main` and `handle_trigger_client_io`, plus `qubesidx.py query --tree r43 "ppoll_vchan libvchan_buffer_space libvchan_send libvchan_data_ready event loop bidirectional vchan write before read"` and cross-repo grep for `libvchan_buffer_space`/`ppoll_vchan`/`write_vchan_all`.
  - Checked hits:
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:main` (`1775-1808`) & `handle_cmdline_body_from_client` (`668-682`): **partner/variant** — drains `vchan` before writing (`1802-1803`), but checks `libvchan_buffer_space(vchan) > 8` only once (`1775`) before looping blocking `libvchan_send()` across all ready clients (`1805-1808`).
    - `qubes-core-qrexec/libqrexec/remote.c:167-199`: **clean** — properly loops `while ((buf_space = libvchan_buffer_space(vchan)) > sizeof(struct msg_header))` and caps each write to `buf_space - sizeof(struct msg_header)`.
    - `qubes-core-qubesdb/daemon/db-daemon.c:539-550` & `db-cmds.c:146`: **clean** — buffers writes bounded by `libvchan_buffer_space(vchan)` and drains `libvchan_data_ready()` before processing clients.
    - `qubes-core-qrexec/agent/qrexec-fork-server.c:main` (`107-157`): **clean** — does not touch `ctrl_vchan`.
    - `qubes-gui-daemon/gui-daemon/xside.c:discard_vchan_data` (`1240-1245`): **not a variant** — read-only discard helper.
- **Confidence**: `low` — the event-loop scheduling and unbounded blocking-write flaw in `qrexec-agent.c:1069-1136` (and `qrexec-daemon.c:1775-1808`) is real and confirmed in both `r43` and `r44`, but triggering a persistent cross-qube deadlock under default Qubes OS policies requires concurrent victim outgoing trigger traffic (or two opposite-parity peer qubes plus victim outgoing traffic) inside the narrow race window while `qrexec-daemon` is blocked filling the 4096-byte dom0 -> victim ring.
