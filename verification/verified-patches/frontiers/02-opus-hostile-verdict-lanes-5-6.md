# Verification ledger: lane 5 and lane 6 findings

**Verifier:** `anthropic/claude-opus-5-5` (opposite model family to `gemini-4-carbon`), working on the AWS lab host only.
**Date:** 2026-12-03
**Reports checked:**
1. `runs/frontiers-20261203/lane5-pipewire-stubdom-dom0upd/report.md` (STUB-01..05, PW-01..05, PA-01, DOM0-01..06)
2. `runs/frontiers-20261203/lane6-whonix-frontier/report.md` (SDW-01..05, OG-01..06, QW-01..03)

## Bottom line

- **31 findings checked. None qualifies as a Qubes security bulletin (QSB) candidate.**
- **29 are CONFIRMED_NON_QSB**: the code behaves as described, at least in part. But each one is either intra-VM, triggered only by a more-trusted domain, opt-in, or availability-only.
- **2 are REFUTED**: SDW-02 entirely, and QW-03, whose failure paths can't be reached in supported setups.
- Many sub-claims inside the confirmed items are wrong, and **every one of the 31 severities was too high**. None of the 7 items the reports rated HIGH stays HIGH: OG-01 ends at MEDIUM, the rest at LOW-MEDIUM or below, or refuted. Corrections are listed per item.
- **8 proposed patches have a regression or a regression risk** (see the patch table). The worst is PW-01, whose patch would break audio in every default VM.
- The most important real issue is **OG-01**. When a user enables the opt-in Bisq, Cwtch or Haveno onion-grater profile in `sys-whonix`, any workstation on that gateway can learn which onion addresses the other workstations look up or host. It's a privacy issue for Whonix, not a Qubes QSB. It was shown with a source-bound test, not live.

**Evidence tiers used here, which must stay distinct:**
- **S**: source reading at the pinned upstream commit, with file:line.
- **T**: a source-bound executable test on AWS. It runs upstream code verbatim, with only external APIs stubbed. It is **not** a live proof of concept (PoC).
- No live lab test was run. Per my task rules I didn't touch `/srv/qubes-lab/vm`, dom0, or local `/tmp`. Live package freshness was **not** verified by me.
- These are Opus-only verdicts. They don't replace the Fable + Gemini adversarial reviews the workspace rules require before publication.

## Sources and freshness (checked 2026-12-03 against `git ls-remote`)

| Repository | Audited ref | Live upstream HEAD | Match |
| :--- | :--- | :--- | :--- |
| qubes-gui-agent-xen-hvm-stubdom | origin/main `9c7c0302c40b` | `9c7c0302c40b` | yes |
| qubes-gui-agent-linux | origin/main `2ff799ab8542` (local checkout is on `fix/security-hardening`; I audited origin) | `2ff799ab8542` | yes |
| qubes-core-admin-linux | origin/main `27643ac15de4` | `27643ac15de4` | yes |
| qubes-vmm-xen-stubdom-linux | origin/main `33cfacfd50a1` | `33cfacfd50a1` | yes |
| qubes-core-vchan-xen | origin/main `6a629c8bd911` | `6a629c8bd911` | yes |
| qubes-core-qubesdb | origin/main `0e21ba358084` | `0e21ba358084` | yes |
| qubes-gui-common / qubes-linux-utils | `f8237f662f1b` / `a760ba7cd959` | same | yes |
| onion-grater | origin/master `83b58299ff12` (debian 3:14.4-1) | `83b58299ff12` | yes |
| qubes-whonix | origin/master `a5f177505bf5` (debian 1:25.8-1) | `a5f177505bf5` | yes |
| sdwdate | origin/master `3587cf463a49` (debian 3:29.6-1) | `3587cf463a49` | yes |

**Extra reference code, each recorded with its commit:**
- Xen 4.19.6 + Qubes patches `libxenvchan` (`runs/wave4-xen-qemu/wt-xen-4.19-base` @ `1e04cd7c`).
- Tor main `70097778a0f3` (`control_events.c`, `hs_control.c`).
- dracut-ng main `6a4b9e39bfac` (`dracut-lib.sh`, `src/util/util.c`).
- privleap `2ecb29c9809a` (= live HEAD).
- anon-gw-anonymizer-config `d85b0131e52a` (= live HEAD, provides `30_whonix-default.yml`).
- PulseAudio master `src/pulsecore/sink.c`.

**Lab snapshot note:** the whonix-gateway package list in `vm-pkgs-clean.txt` is **older than upstream**: onion-grater 3:14.1 vs 3:14.4, qubes-whonix 1:25.0 vs 1:25.8, sdwdate 3:28.5 vs 3:29.6. Any future live test must update the template first.

## Ranked verdicts (most important real issue first)

| # | ID | Verdict | Report severity -> corrected | What is actually true, in one sentence | Evidence |
| :-- | :-- | :-- | :-- | :-- | :-- |
| 1 | OG-01 | CONFIRMED_NON_QSB | HIGH -> MEDIUM (opt-in, privacy) | With the opt-in 40_bisq/40_cwtch/40_haveno profiles, any workstation subscribed to `HS_DESC` receives the onion addresses other workstations fetch (`RECEIVED`) or host (`UPLOAD`/`UPLOADED`), and 40_bisq lets any workstation turn Tor's network off for everyone (by design). | T + S (Tor source) |
| 2 | DOM0-02 | CONFIRMED_NON_QSB | MEDIUM -> LOW-MEDIUM | On R4.3 the GUI updater path takes `qubes-dom0-update` line 400, where a pipe through `sed` makes failed or "updates available" downloads look like success. | T |
| 3 | DOM0-06 | CONFIRMED_NON_QSB | MEDIUM -> LOW-MEDIUM | If a user splits the PCI hide list over several `rd.qubes.hide_pci=` options, only the last one is used; the VMD and uppercase cases fail closed. | T |
| 4 | STUB-01 | CONFIRMED_NON_QSB | HIGH -> LOW-MEDIUM | When the GUI daemon reconnects with unsent data still queued, stubdom QEMU reads past a heap buffer; and after any reconnect a `sys-gui` can never reattach (hardcoded domain 0). | T (ASan) + S |
| 5 | STUB-04 | CONFIRMED_NON_QSB | MEDIUM -> LOW-MEDIUM | A GUI daemon that disconnects while the HVM is drawing makes QEMU call `exit()`, which kills the HVM. | S |
| 6 | OG-04 | CONFIRMED_NON_QSB | MEDIUM -> LOW-MEDIUM (DoS) | onion-grater has no connection limit and no idle timeout, so one workstation can exhaust its file descriptors for all workstations. | S |
| 7 | QW-01 | CONFIRMED_NON_QSB | HIGH -> LOW-MEDIUM (opt-in tool) | A malicious support requester can plant an `@cert-authority *` line in the provider VM's `~/.ssh/known_hosts`. | T |
| 8 | SDW-01 | CONFIRMED_NON_QSB | HIGH -> LOW-MEDIUM | `requests.get()` defaults decompress about 1000x and follow redirects, so a malicious pool server can cause a memory spike in sys-whonix. The "body-stall skew" part is refuted. | T |
| 9 | PW-02 | CONFIRMED_NON_QSB | MEDIUM-HIGH -> LOW-MEDIUM | After a module unload or init failure, the QubesDB watch stays registered with a freed pointer (use-after-free on the next QubesDB event), intra-VM only. | S |
| 10 | OG-06 | CONFIRMED_NON_QSB | MEDIUM -> LOW | Enabling `40_wahay` crashes `onion-grater-merger` after it has deleted the merged file, so the control-port filter goes down (fail closed). | T |
| 11 | PA-01 | CONFIRMED_NON_QSB | MEDIUM -> LOW | A failed vchan reconnect leaves `rec_ctrl == NULL`, which is then dereferenced; the `-1`/`SIZE_MAX` and length-0 sub-claims are refuted. This is the legacy PulseAudio path. | S |
| 12 | PW-04 | CONFIRMED_NON_QSB | MEDIUM -> LOW | A blocking vchan lets an AudioVM stall the AppVM's PipeWire realtime thread (AudioVM-side DoS); 2 of 3 sub-claims are refuted. | S |
| 13 | PW-03 | CONFIRMED_NON_QSB | MEDIUM-HIGH -> LOW | `chunk->size` is not clamped to `maxsize` before sending, an intra-VM issue; the `ready < 0` buffer-leak path is dead code. | S |
| 14 | DOM0-01 | CONFIRMED_NON_QSB | MEDIUM -> LOW | The UpdateVM can race `qubes.ReceiveUpdates` (no lock) and choose filenames that fake or hide the "major Xen upgrade" prompt; availability only, signatures stay intact. | S |
| 15 | PW-01 | CONFIRMED_NON_QSB | MEDIUM-HIGH -> LOW | The PipeWire property override never takes effect, and malformed domain-ID text maps to domid 0; dom0 never writes such text. **The proposed patch breaks default audio.** | T |
| 16 | DOM0-04 | CONFIRMED_NON_QSB | MEDIUM -> LOW | `qvm-move-to-vm --ignore-symlinks` deletes the skipped symlinks, and a destination VM's error filename can carry Pango markup into a dom0 Zenity dialog. | S |
| 17 | DOM0-05 | CONFIRMED_NON_QSB | MEDIUM -> LOW | `qubes.repos.*` imports the DNF4 Python module without declaring a dependency on it, and `%post` has a latent `;`-vs-`&&` bug; no untrusted caller exists by default. | S |
| 18 | DOM0-03 | CONFIRMED_NON_QSB | LOW-MEDIUM -> LOW | Hardening gaps in the setuid unpacker, but no privilege boundary: group `qubes` is already `NOPASSWD: ALL`. | S |
| 19 | STUB-05 | CONFIRMED_NON_QSB | MEDIUM -> LOW | Every guest display-mode change leaks the grant-ref array (guest self-DoS); the signed-overflow sub-claim can't be reached. | S |
| 20 | STUB-02 | CONFIRMED_NON_QSB | HIGH -> LOW | Only the `memcpy(..., NULL, 0)` undefined behaviour holds; the integer overflow can't be reached and the "`-1` buffer space" underflow is refuted. | T |
| 21 | STUB-03 | CONFIRMED_NON_QSB | MEDIUM-HIGH -> LOW (hygiene) | 16 uninitialised stack bytes go to the GUI domain, which is more trusted, so there is no confidentiality impact; the NULL-name and missing-NUL sub-claims are refuted. | S |
| 22 | SDW-03 | CONFIRMED_NON_QSB | MEDIUM -> LOW | A padded time-only `Date` header is accepted and gets the local date; the report's own leading-space example is rejected. | T |
| 23 | OG-05 | CONFIRMED_NON_QSB | MEDIUM -> LOW | The unsubscribe skip and lowercase-command crash are real but fail closed or stay within the profile's policy. | T |
| 24 | OG-02 | CONFIRMED_NON_QSB | HIGH -> LOW (latent) | The fail-open on multi-line events is real code, but no shipped profile has response rules on any multi-line event. | T |
| 25 | OG-03 | CONFIRMED_NON_QSB | MEDIUM -> LOW (latent) | The alternation-anchor footgun is real, but no shipped or generated pattern uses top-level `\|`. | T |
| 26 | SDW-04 | CONFIRMED_NON_QSB | MEDIUM -> LOW | Pool-config parsing quirks only apply to custom root-owned configs; the default pool lines are not affected. | S |
| 27 | SDW-05 | CONFIRMED_NON_QSB | MEDIUM -> LOW | Only a rare Stem controller leak holds; the FIFO injection is refuted, the EPERM loop is unrealistic, and the `sclockadj` UB can't be reached. | S |
| 28 | QW-02 | CONFIRMED_NON_QSB | MEDIUM -> LOW | IP rewriting has no left boundary and treats hex digits as boundaries, but only a coincidental address collision triggers it. | T |
| 29 | PW-05 | CONFIRMED_NON_QSB | LOW-MEDIUM -> LOW (trivial) | One `timerfd` leaks per module load; NaN UB needs rate == duration == 0. | S |
| 30 | SDW-02 | **REFUTED** | HIGH -> none | privleapd auto-authorizes uid 0 and always opens a comm socket for root, so `leaprun` from root works; there is no post-resume outage. | T |
| 31 | QW-03 | **REFUTED** | LOW -> none | dom0 never writes an empty `/qubes-netvm-gateway6`, and only dom0 can call `qubes.SetDateTime`; the remaining path needs an unsupported gateway config. | S |

---

## Lane 5: details

### STUB-01: CONFIRMED_NON_QSB (corrected severity LOW-MEDIUM)

**What holds:**
- **The buffer re-init.** `double_buffer_init()` (`gui-common/double-buffer.c:34-42` @ 9c7c0302) replaces `buffer` without freeing it or resetting `data_offset`/`data_count`.
- **The OOB read, reproduced.** A source-bound ASan test replays the reconnect sequence of `qubes-gui.c:470-488` on the verbatim upstream file. Result: `heap-buffer-overflow ... READ of size 12288 ... located 0 bytes after 8192-byte region`, in `double_buffer_append` at `double-buffer.c:66`. Log: `tests/stub/t_reconnect.log`.
- **The hardcoded reconnect domain.** `qubes-gui.c:481-482` uses `peer_server_init(0, 6000)` with an upstream `FIXME`, while the initial setup at `:618` uses `qubesgui_domid`. libxl passes the GUI VM's domid when the GUI VM is not dom0 (`qubes-vmm-xen 1012-libxl-add-qubes-gui-graphics.patch`; core-admin `templates/libvirt/xen.xml:237-240`). So in `sys-gui` setups, a viewer reconnect can never succeed.
- **The handshake hang.** `:471-474` runs before the `is_open` check at `:475`, so a mid-handshake disconnect leaves the channel stuck.

**What is wrong:**
- **"Heap leaked to semi-trusted sys-gui" is self-contradictory.** After a reconnect the new vchan is offered to domain **0**, so sys-gui cannot even connect. And with no connection, `qubesgui_init_connection()` never runs, so the OOB read doesn't happen.
- **There is no confidentiality boundary.** Whoever reconnects (dom0 by default) is the HVM's GUI domain and is *more* trusted than the stubdom. It already sees the HVM's screen and sends its input.

**Threat model:** the disconnect and reconnect are done by the trusted GUI domain. The result is a reliability bug plus a broken sys-gui reconnect.

**Patch review:**
- The `double-buffer.c` part (free, `calloc`, reset counters) passes the same ASan test: `tests/stub/t_reconnect_fixed.log`, `report-patch-STUB-01.diff`.
- The reordering of the `is_open` check is safe: `libvchan_is_open()` returns `VCHAN_WAITING` (2, truthy) before the client connects (`qubes-core-vchan-xen vchan/io.c:249-276`).

### STUB-02: CONFIRMED_NON_QSB (corrected severity LOW)

**What holds:** only item 2. `write_data(vchan, NULL, 0)` leads to `memcpy(..., NULL, 0)`. UBSan reports `double-buffer.c:72:5: runtime error: null pointer passed as argument 2, which is declared to never be null` (`tests/stub/t_nullzero.log`). This is undefined behaviour in C11 with no practical effect.

**What is refuted:**
- **Item 3 (heap underflow from a `-1` buffer space).** `libvchan_buffer_space()` can't return a negative value:
  - Xen 4.19.6 `tools/libs/vchan/io.c:161-170` (`raw_get_buffer_space`) returns **0** when the peer corrupts the ring indexes. This is the XSA-86 hardening.
  - The Qubes wrapper returns 0 when there is no vchan (`vchan/io.c:243-247`).
  - The same holds for `data_ready` (`io.c:119-128`).
- **Item 1 (signed overflow).** No caller passes a size anywhere near `INT_MAX`. The largest is the grant-ref list, about 1 MB at most.

**Threat model:** only the GUI domain could corrupt the ring indexes, and it is the trusted side.

### STUB-03: CONFIRMED_NON_QSB (corrected severity LOW, hygiene)

**What holds:** `send_wmhints()` (`qubes-gui.c:165-179`) leaves `width_inc`, `height_inc`, `base_width` and `base_height` uninitialised. `struct msg_window_hints` has 9 `uint32_t` fields (`qubes-gui-common include/qubes-gui-protocol.h:289-299`). `msg_wmname.data[127]` is also never written.

**What is wrong:**
- **No security impact.** The bytes go to the GUI domain, which is more trusted. gui-daemon ignores the fields unless the matching flag bit is set (`xside.c:3492-3512`), and the flags are only `PMinSize|PMaxSize`.
- **The NULL dereference is refuted.** libxl always passes `-name` (`libxl_dm.c:1280-1281`).
- **The missing-NUL claim is refuted.** Qubes VM names are at most 31 characters, and `strncpy` NUL-pads up to 127 bytes.

### STUB-04: CONFIRMED_NON_QSB (corrected severity LOW-MEDIUM, availability)

**What holds:**
- **`exit()` on vchan errors.** `handle_vchan_error()` (`txrx-vchan.c:33-42`) calls `exit(0)`/`exit(1)` inside stubdom QEMU. So when the GUI daemon disconnects while the HVM is drawing, a write (`write_data_exact` -> `libvchan_write` returns -1) kills the HVM.
- **`untrusted_len` to `int`.** At `qubes-gui.c:530` a large value can wedge the GUI channel. Only the GUI domain can send that header.
- **`handle_motion()` NULL surface.** `:343-344` lacks the NULL-surface check, a plausible startup race.

**What is refuted:** the `libvchan_read()` returns `0`/`-1` spin and "overflow loop" claims (`:535-538`, `txrx-vchan.c:88-91`).
- The stubdom vchan is created with `blocking = 1` (`qubes-core-vchan-xen vchan/init.c:59`).
- In that mode `libxenvchan_read` either returns available data or `-1` (`io.c:330-345`). It never returns 0.
- `data_ready` is never negative.

### STUB-05: CONFIRMED_NON_QSB (corrected severity LOW, guest self-DoS)

**What holds:** `surface->xen_refs` is allocated (`qubes-gui.c:704`, via `0004-QubesGUI-display-options.patch` display-surface.c) and freed nowhere. `git grep xen_refs` across both repos shows only allocation and reads. The 2026-11-10/11 upstream commits (`e859d11`, `766724f`) release grant pages but still not this array.

**What is wrong:** the signed overflow in `width*height*4` can't be reached, because VBE modes are limited by the 16 MiB default VRAM.

**Patch regression:** the proposed `qubesgui_surface_pages()` returns NULL for `height > MAX_WINDOW_HEIGHT` (6144). The patched `display-surface.c` then hits `assert(data != NULL)`, aborting QEMU. A guest can choose a mode such as 640x6553 at 32 bpp that fits in 16 MiB, so the patch turns a cosmetic problem into a crash.

### PW-01: CONFIRMED_NON_QSB (corrected severity LOW). **The proposed patch is a severe regression.**

**What holds:**
- **The ignored override.** `pipewire__module_init()` (`qubes-pw-module.c:1799-1818` @ 2ff799ab) never assigns `impl->domid` when the `org.qubes-os.audio-domain-xid` property is valid, so the override is ignored. Neither shipped config sets this property (`pipewire/30_qubes.conf`).
- **Malformed text maps to dom0.** The verbatim-extract test `tests/pw/t_domid.log` shows `""`, `"12abc"`, `"none"` and `"-1"` all return **0** from both `get_domid_from_props` and `get_domid_from_qdb`.
- **The precedence bug.** At `:1811`, `res = (add_qdb_cb(...) != 0)` is real but only matters on an error path.
- **The `:1754`/`:1758` error return.** By then `res` is already `0` or more (set at `:1656`, `:1683` and by the `parse_number` calls), so a failing `pw_properties_update_string()` jumps to `error` and returns success to PipeWire after `impl` was freed. This needs a malformed local `stream.*.props` argument or an out-of-memory failure. (An earlier draft of this ledger wrongly said `res` was still `-EFAULT`; corrected after re-reading `:1652-1725`.)

**What is wrong:**
- **Not reachable from dom0.** dom0 only ever writes `str(audiovm.xid)` for a *running* AudioVM, or removes the key (`qubes-core-admin qubes/ext/audio.py:47-54, 160-171`). A malformed value would need root inside the VM itself.
- **Not a security issue.** Granting ring pages to dom0 gives nothing away.

**Patch regression (critical):** the patch's context line shows `return -ENOENT;` for an absent property, but upstream returns **`-EINVAL`** (`:369`; the test confirms `property absent: get_domid_from_props=-22`). As written:
- The hunk won't apply.
- If it is hand-applied, the new `else if (domid_from_props == -ENOENT)` branch never runs, and the default (no-property) case falls into `goto error`. The module then fails to load and **every VM loses audio**.

### PW-02: CONFIRMED_NON_QSB (corrected severity LOW-MEDIUM, intra-VM)

**What holds:**
- **The UAF.** `impl_decref()` (`:764-793`) never removes `qdb_watch_source` from the main loop. The only `spa_loop_remove_source` calls are at `:450` and `:609`. So after `unload_module()` (`core_error` at `:1451-1459`) or an init failure after `add_qdb_cb()`, the next QubesDB event dispatches `qdb_cb()` on freed memory.
- **The watch-list leak.** `qdb_cb()` calls `qdb_read()` on the watch handle. In libqubesdb, `get_response()` queues `QDB_RESP_WATCH` messages on `watch_list` (`client/qdb-client.c:350-359`), and only `qdb_read_watch()` (`:780-808`) drains it. This is a tiny leak.
- **The `add_stream()` ordering bug.** `:643-651` is real but only matters on an error path.

**Threat model:** intra-VM and error-path only. Not cross-domain.

### PW-03: CONFIRMED_NON_QSB (corrected severity LOW, intra-VM)

**What holds:** `playback_stream_process()` (`:1290-1293`) uses `chunk->size` without clamping it to `maxsize`, and asserts on `chunk->offset` (`:1291`).

**What is wrong:** the `ready < 0` buffer-leak path (`:1295-1298`) is **dead code**, since `libvchan_buffer_space()` is never negative (see STUB-02).

**Threat model:** an app in the same VM that could shape these buffers can already send any audio to the AudioVM. There is no boundary between processes in one AppVM.

### PW-04: CONFIRMED_NON_QSB (corrected severity LOW, AudioVM-side DoS)

**What holds:** the vchan stays in blocking mode (`connect_stream()` `:673-675`; `vchan/init.c:59`). The peer controls the ring indexes, so an AudioVM can shrink the space between the check and the send, which blocks the realtime thread.

**What is refuted:**
- **The `VCHAN_WAITING` claim.** Writing into the ring before the client connects is valid vchan behaviour.
- **The short-read assert.** `spa_assert_se(size == r)` at `:1250` can't fire: `libxenvchan_recv()` returns exactly `size`, or `0`/`-1` (`io.c:313-328`).

**Threat model:** the AudioVM already controls all audio for its client VMs.

### PW-05: CONFIRMED_NON_QSB (trivial)

**What holds:**
- `add_timeout_cb()` creates a third `timerfd` at `:587-592` that is never stored or closed. That is one fd per module load.
- `rate_match_duration()` (`:319-327`) produces NaN only if `rate == 0 && duration == 0`. I could not show this is reachable.

### PA-01: CONFIRMED_NON_QSB (corrected severity LOW, legacy PulseAudio module)

**What holds:**
- **The NULL dereference.** If `do_conn()` fails during reconnect, `rec_ctrl` is NULL (`module-vchan-sink.c:438-446`). Module unload then calls the state callbacks, which call `libvchan_send(u->rec_ctrl, ...)` (`:169`, `:234`) and dereference NULL. Since `do_conn()` rarely fails, reachability is low.
- **The blocking control ring.** An AudioVM can stall the IO thread this way (AudioVM DoS).
- **The card typo.** `data_sink.card` at `:781` is a functional typo.

**What is refuted:**
- **`-1` / `SIZE_MAX`.** The buffer space is never negative.
- **The length-0 assert.** PulseAudio's `pa_sink_render()` turns `length <= 0` into `MIX_BUFFER_LENGTH`, and the call only happens while the sink is open (PulseAudio master `sink.c`, `pa_sink_render`).
- **`pa_assert(l != 0)`.** A blocking `libvchan_write` never returns 0.

Qubes 4.3 templates use `pipewire-qubes`; the lab's Fedora 44 template, for example, has `pipewire-qubes-4.3.21`.

### DOM0-01: CONFIRMED_NON_QSB (corrected severity LOW)

**What holds:**
- **No lock.** `qubes-receive-updates` (`:62-138` @ 27643ac1) takes no lock, and the UpdateVM may call it at any time (`qubes-rpc-policy/90-default-linux.policy:2`).
- **Filename-driven check.** `qubes-dom0-update:440-443` decides "major Xen upgrade" from UpdateVM-chosen filenames.

**Impact limits:**
- The impact is limited to failed updates or a misleading shutdown/reboot prompt, which needs the user to confirm.
- Package authenticity is unaffected: `rpmcanon`, `rpmkeys -K` and dnf `gpgcheck` all remain in force.
- Major Xen versions don't change within R4.3, so suppressing the warning doesn't matter in practice.

### DOM0-02: CONFIRMED_NON_QSB (corrected severity LOW-MEDIUM, functional)

**What holds:**
- **The masking line.** `qubes-dom0-update:400` reads `qvm-run ... | sed ... ; RETCODE=$?`. The test (`tests/dom0/test_dom0_02.log`) feeds a mock `qvm-run` exit status of 0, 1 or 100, and gets `RETCODE=0` every time.
- **Reachable on R4.3.**
  - `version_check 4.3 4.4` is true, so `OLD_VERSION=1` and this legacy branch is taken.
  - The GUI updater runs `sudo qubes-dom0-update -y --just-print-progress` (`vmupdate/update_manager.py:485-487`), which sets `PROGRESS_REPORTING=1`.

**What is wrong:**
- **The `hostname` sub-claim.** dom0's hostname is fixed.
- **The `4.10` comparison.** It is only a future problem.
- **No security impact.** An untrusted UpdateVM can already report "no updates".

**Patch note:** quoting `"$YUM_ACTION"` changes behaviour for `--action=` with an empty value (an edge case).

### DOM0-03: CONFIRMED_NON_QSB (corrected severity LOW, hardening)

**What holds:** `atoi()` fallback to uid 0, ignored `initgroups()` failure, dead `setfsuid() < 0` check, and `atoll()` quota parsing (`qfile-dom0-unpacker.c:22-47, 85-94`).

**Why it isn't a boundary:**
- The binary is `4750 root:qubes` (`rpm_spec/core-dom0-linux.spec.in:288`), and group `qubes` already has `NOPASSWD: ALL` (`system-config/qubes.sudoers`).
- The arguments and environment come from trusted dom0 code.
- One detail is wrong: on `initgroups()` failure the leftover supplementary groups are the *caller's*, not root's.

**Patch note:** the patch's "refuse uid 0" is compatible with the normal path. qrexec-daemon runs as the first `qubes` group member (`qubes-core-admin qubes/vm/qubesvm.py:2425`, `runuser -u qubes_group.gr_mem[0]`), so `str(os.getuid())` is non-root.

### DOM0-04: CONFIRMED_NON_QSB (corrected severity LOW)

**What holds:**
- **Symlink data loss.** `qvm-copy-to-vm:41-43` runs `rm -rf -- "$@"` on the full argument list, so `--ignore-symlinks` with `qvm-move-to-vm` deletes the symlinks it skipped.
- **Markup injection.** `qfile-dom0-agent.c:60-64` calls `zenity --text` without `--no-markup`. The destination VM's `last_filename` keeps `<`, `>` and `&`: the sanitizer only replaces bytes outside 0x20-0x7E and `"` (`qubes-linux-utils qrexec-lib/pack.c:55-63, 99-129`).

**Impact limits:**
- It is the user's own dom0 command.
- Markup only restyles an error dialog. Link activation in dom0 was not tested.

**Patch regression:** prepending `--` to `"$@"` makes a user-supplied `--ignore-symlinks` a filename, which silently removes that option from `qvm-copy-to-vm`.

### DOM0-05: CONFIRMED_NON_QSB (corrected severity LOW)

**What holds:**
- **Undeclared dependency.** `qubes.repos.{List,Enable,Disable}` import the DNF4 Python module. The spec only requires `python-libdnf5` (`rpm_spec/core-dom0-linux.spec.in:51`), and no other dom0 spec I checked requires `python3-dnf`. Global Config calls `qubes.repos.List` (`qubes-desktop-linux-manager qubes_config/global_config/updates_handler.py:119`). Whether 4.3 dom0 actually lacks DNF4 is **unverified**, because I didn't touch dom0.
- **The `%post` bug.** `:220-222` reads `[ -f /etc/dnf/dnf.conf ]; sed ...` under `set -eo pipefail`. It aborts `%post` only if the file is missing.

**What is wrong:** the security sub-claims. The policy file states `qubes.repos.*` are deny-by-default, and the repo files are owned by dom0.

### DOM0-06: CONFIRMED_NON_QSB (corrected severity LOW-MEDIUM, defense in depth)

**What holds:** `getarg rd.qubes.hide_pci` (`qubes-pciback.sh:55`) keeps only the **last** occurrence.
- dracut-ng's C helper overwrites `end_value` on every match (`src/util/util.c:207-219` @ 6a4b9e39).
- Compiled and run on AWS, `dracut-getarg` returns `[03:00.0]` while `dracut-getargs` returns `[02:00.0 03:00.0]`. So the device in the first option is not hidden (`tests/dom0/test_dom0_06_getarg.log`).

**Impact limits:**
- Qubes documents a comma-separated list. Network and USB controllers are hidden by PCI class anyway, and the report's own example `00:1f.6` (an Intel NIC) would still be hidden.
- **The VMD, uppercase and mixed-separator cases fail closed**: `die`, or the device stays hidden. They are not isolation bypasses. VMD segments hold storage controllers, which nobody hides from dom0.

**Patch regression:** with two tokens, `getargs` output contains a newline, so the unchanged sanity `case` at `:56-58` now always warns "Bogus rd.qubes.hide_pci option" (`tests/dom0/test_dom0_06_patch_regressions.log`). The `return 1` changes have no effect, for the reason in "New observations" item 1 below.

---

## Lane 6: details

### SDW-01: CONFIRMED_NON_QSB (corrected severity LOW-MEDIUM)

**What holds:** `url_to_unixtime:120` calls `requests.get(url, proxies=proxies)` with default `stream=False`, `allow_redirects=True` and no timeout. The service has no `MemoryMax=` (`sdwdate.service`), and the 120 s subprocess timeout lives in `remote_times.py:30-52`. The test (`tests/sdwdate/test_sdw01_03.log`) confirms the library behaviour:
- A 302 redirect is followed.
- A 255 KiB gzip body decodes to 256 MiB, with a peak child RSS of 541 MiB.

**What is refuted:**
- **"Body-stall 118 s skew."** A malicious pool server can simply put any value in its `Date` header. The code also already subtracts half the round trip (`remote_times.py:233`).
- **"Exit-isolation defeat."** A malicious server gains nothing from redirecting compared with lying directly.

**Not shown:** whether the OOM killer would hit anything other than `url_to_unixtime` itself.

**Patch notes:**
- `timeout=(30, 30)` may raise failure rates for slow onion connections.
- The `main()` change is incomplete as written.

### SDW-02: REFUTED

The claim was that root's `leaprun` calls fail, so sdwdate stays dead after suspend/resume. Current privleap shows otherwise:
- **Root is auto-authorized.** `authorize_user()` returns `AUTHORIZED` for uid 0 (`privleapd.py:756-758`), and has since commit `4853296` (2025-02-01).
- **Root always gets a socket.** `/usr/lib/privleap/conf.d/privleap.conf` sets `[persistent-users] User=0`, so root always has `/run/privleapd/comm/0`.
- **Nested calls are fine.** Each comm session gets its own thread (`privleapd.py:1213-1227`), so a nested `leaprun` doesn't block.

**Test:** `tests/sdwdate/test_sdw02_root_leaprun.log` runs unmodified privleap code against sdwdate's action definitions. uid 0 gets `AUTHORIZED` for `sdwdate-clock-jump-do-once-file-create` and `restart-sdwdate`, and `nobody` gets `UNAUTHORIZED` as a control.

**Patch note:** the proposed patch is unnecessary.

### SDW-03: CONFIRMED_NON_QSB (corrected severity LOW)

**What holds** (test `tests/sdwdate/test_sdw01_03.log`):
- `Date: 10:00:00 on on on on on on on on` is accepted and gets the host's local date (2026-12-03).
- `... XYZ` is accepted as UTC, with an `UnknownTimezoneWarning`.

**What is wrong:**
- **The report's example is rejected.** A leading-space header is stripped by the HTTP parser to 8 characters, so it fails the length check (`exit 2`).
- **No security impact demonstrated.** A malicious time source can already send any time, and the consensus-window and median-of-3 checks still apply.

### SDW-04: CONFIRMED_NON_QSB (corrected severity LOW)

**What holds:** pools from `/etc/sdwdate.d/*.conf` are appended, not overridden (`config.py:179-222`). The defaults file itself says `50_user.conf` "will override" (`30_default.conf:9-10`). The greedy `"(.*)#` regex (`:142, :157`) and the empty-pool `IndexError` are real.

**Impact limits:** all of it needs a custom root-owned config. None of the 57 default pool lines contains a second `#`.

### SDW-05: CONFIRMED_NON_QSB (corrected severity LOW)

**What holds:** `timesanitycheck.py:37-46` returns without `controller.close()` on a `get_info` error. That is rare, because the code only runs after a successful fetch through Tor.

**What is refuted or unrealistic:**
- **FIFO injection (refuted).** `mkfifo` fails with EEXIST on a pre-created path, and `set -o errexit` ends the watcher. An attacker only gets a restart.
- **The EPERM crash loop (unrealistic).** It needs the watcher to restart during the suspend window.
- **`sclockadj` UB (unreachable).** The only caller is sdwdate, with sanity-bounded inputs; see the source comment at `sclockadj.c:46`.

### OG-01: CONFIRMED_NON_QSB (corrected severity MEDIUM, opt-in privacy; the top lane-6 item)

**What holds** (test `tests/onion-grater/test_og.log` runs upstream onion-grater code paths using Tor main's exact event formats):
- **(a) Network kill switch, by design.** `SETCONF DisableNetwork=1` is allowed by merged `30_whonix-default` + `40_bisq` (`40_bisq.yml:37-41`). This is deliberate: upstream security fix `a0bc80d` (2026-06-24) narrowed the rule to `=[01]` and kept `=1`. It is DoS only.
- **(b) Unredacted upload fields.** 40_bisq forwards `HS_DESC UPLOAD` HSDir, descriptor-ID and index fields verbatim. Their sensitivity is low.
- **(c) Cross-workstation address leak (the real issue).**
  - Tor delivers each event to every control connection with that event bit set, with no per-origin filtering (`control_events.c:537-558`).
  - With 40_bisq, 40_cwtch or 40_haveno, `HS_DESC RECEIVED <other client's onion> ...` and `UPLOAD`/`UPLOADED` are forwarded with the onion address. 40_onionshare forwards it for `UPLOAD`/`UPLOADED`.

**What is refuted:** the `REQUESTED` part. v3 `REQUESTED` events carry `HSDIR_INDEX=` (`control_events.c:2013-2023`, `hs_control.c:52-56`), so they fall through to the `.*` catch-all and are **dropped**.

**Preconditions:**
- The user enabled one of these opt-in profiles in `sys-whonix`.
- A compromised workstation is on the same gateway. Note that Whonix disposables share `sys-whonix`.
- Another workstation (or sdwdate) is doing onion activity.

**Classification:** not a Qubes QSB (Whonix component, opt-in, no live demonstration). It's a credible Whonix privacy report once it's shown live.

**Patch regression:** the profiles allow `HSFETCH` (`40_bisq.yml:33-34`), so removing `RECEIVED` passthrough will likely break these apps' fetch flow. A correct fix would scope `HS_DESC` events to addresses that session created (`ADD_ONION`) or fetched (`HSFETCH`).

### OG-02: CONFIRMED_NON_QSB (latent; corrected severity LOW)

**What holds:** `rewrite_matched_line()` (`usr/lib/onion-grater:382-386`) returns the original text when no rule matches. A multi-line string with a `.*` -> `''` catch-all comes back unchanged (test).

**What is wrong:** the reachability. The only event with response rules in any shipped profile is `HS_DESC` (test), and Tor always emits `HS_DESC` as a single line. The multi-line `HS_DESC_CONTENT` is `suppress: true`.

### OG-03: CONFIRMED_NON_QSB (latent; corrected severity LOW)

**What holds:** a synthetic rule `version|status/circuit-established` allows `GETINFO version address` (test).

**What is wrong:** the reachability.
- The default profile filters that command (test).
- Every `|` in shipped profiles sits inside `(?:...)`.
- `add_allowed_confs_commands()` wraps its alternations in groups.
- `arg_str` can't contain `\n`.

**Patch regression:** switching to `re.fullmatch` in `_args_rewriter` breaks clients that end lines with a bare `\n`. Today `rewrite_line()` only strips `\r\n`, and `$` matches before a trailing `\n`.

### OG-04: CONFIRMED_NON_QSB (corrected severity LOW-MEDIUM, DoS)

**What holds:**
- `ThreadingTCPServer` has no limit (`:981-991`).
- `socket.timeout` just loops, so idle clients are never dropped (`:562-567`).
- `onion-grater.service` sets no `LimitNOFILE`/`TasksMax`.
- whonix-firewall accepts 9051 from `eth1` with no rate limit.

**Not measured:** the per-connection fd cost and the exhaustion point. Exhaustion fails closed for the other workstations.

### OG-05: CONFIRMED_NON_QSB (corrected severity LOW)

**What holds** (test):
- `SETEVENTS` with an empty list leaves `STREAM` subscribed, and makes only 1 `remove_event_listener` call. The cause is mutating the list while iterating it (`:488-490`). Only events the profile allows keep flowing.
- A lowercase `add_onion` hitting a rewrite rule raises `NoRewriteMatch` before anything reaches Tor. That fails closed.
- The `name not in filter_` check and the `", ".join(dicts)` error message are diagnostics bugs only.

### OG-06: CONFIRMED_NON_QSB (corrected severity LOW)

**What holds:**
- **The crash.** Merging `30_whonix-default` + `40_wahay` (in the merger's reverse lexical order) raises `TypeError: 'NoneType' object is not iterable` (test). The merger has already removed `30_autogenerated.yml` (`onion-grater-merger:71-72`) and only catches YAML parse errors, so the filter ends up missing (fail closed).
- **Hygiene items.** Obsolete `match-*` keys and the `(\S+)` port groups are hygiene only. The target port group is always prefixed with `{client-address}:`.

### QW-01: CONFIRMED_NON_QSB (corrected severity LOW-MEDIUM, opt-in tool)

**What holds** (test `tests/whonix/test_qw01.log` runs `qubes-remote-support-provider:144-184` verbatim):
- A newline in `ssh_fingerprint` produces a second `known_hosts` line: `@cert-authority * ssh-ed25519 ...ATTACKERCA`.
- A 62-character hostname starting with `-F` passes all three checks. ssh option injection is then limited by the allowed characters `[.0-9a-zA-Z_-]` (no `=` or spaces).

**What is refuted:** "local file disclosure via qvm-copy into sys-whonix". The copy goes to the provider's *own* sys-whonix, and qvm-copy sends symlinks as links, not their contents.

**Impact limits:**
- The script refuses to run if `~/.ssh` exists (`:54-65`), so the poisoned file lives in a fresh provider VM.
- The attacker is the remote-support requester.

### QW-02: CONFIRMED_NON_QSB (corrected severity LOW)

**What holds** (test, with upstream `ip_line_fixup()`):
- `Bridge obfs4 210.137.0.8:443` becomes `210.138.5.1:443` when `last_ip=10.137.0.8`.
- `[...::a89:8a]` becomes `[...::a89:9a]`.
- `/usr/local/etc/torrc.d/50_user.conf` is in the gateway's rewrite list.

**Impact limits:** it needs a coincidental address collision. The bridge fingerprint makes the rewritten bridge fail rather than misroute.

### QW-03: REFUTED

- **Empty `gateway6`.** dom0 writes `/qubes-netvm-gateway6` only `if self.gateway6` (`qubes-core-admin qubes/vm/qubesvm.py:3198-3201`), so the empty-value failure at `network-proxy-setup:69,78-79` can't happen.
- **Missing `gateway`.** `/qubes-netvm-gateway` is always written when `provides_network` is set (`:3197`). The only remaining path needs a gateway that serves no clients.
- **`qubes.SetDateTime`.** No default policy lets a VM call it, so only dom0 (trusted) supplies its input.

---

## New observations from this verification (not in either report)

1. **`qubes-pciback.sh:75-106` error handling is weaker than intended. (T, no security impact shown.)**
   - **Cause:** the loop runs as `( set -e ... ) || { die ... }`, and bash ignores `set -e` inside a command on the left of `||`.
   - **Effect:** a failed pciback write for any device *other than the last one* is ignored, and boot continues. In the test, the failing device first gives "subshell status 0: boot continues"; the failing device last gives "die" (`tests/dom0/test_dom0_06_errexit.log`).
   - **Impact:** needs a real unbind/bind failure to matter.
2. **`module-vchan-sink.c:338` frame-alignment abort. (S only, unverified.)**
   - **Cause:** the code passes the peer-influenced `libvchan_buffer_space()` straight to `pa_sink_render()`, which asserts `pa_frame_aligned(length)`.
   - **Effect:** an AudioVM that consumes an odd number of bytes could abort the client's PulseAudio.
   - **Impact:** AudioVM-side DoS on the legacy path.
3. **PW-01 patch mismatch.** The patch misquotes upstream (`-ENOENT` vs the real `-EINVAL`). Applying it as intended would disable audio by default; see PW-01.

## Proposed-patch regressions found

| Patch | Problem |
| :--- | :--- |
| PW-01 | Context line doesn't match upstream. As intended, it makes module init fail whenever the property is absent, which is the default, so audio stops working. |
| STUB-05 | Returning NULL for tall but valid VBE modes hits `assert(data != NULL)` and aborts QEMU. |
| DOM0-04 | Adding `--` before `"$@"` turns `--ignore-symlinks` into a filename. |
| DOM0-06 | `getargs` output plus the unchanged sanity `case` always warns with 2+ tokens; the `return 1` changes are moot (observation 1). |
| OG-01 | Removing `RECEIVED` passthrough likely breaks the `HSFETCH` users these profiles exist for. |
| OG-03 | `re.fullmatch` breaks bare-LF clients on rewrite rules. |
| SDW-01 | A 30 s connect timeout may increase onion failures; the patch is incomplete. |
| SDW-02 | Not needed (the finding is refuted). |
| DOM0-02 | Quoting changes behaviour for `--action=` with an empty value (edge case). |
| STUB-01 | The `double-buffer.c` part was tested and passes. |

## Test and evidence index (all under `/srv/qubes-lab/runs/frontiers-20261203/verify-opus-56/`)

| Path | What it shows | Tier |
| :--- | :--- | :--- |
| `tests/stub/t_reconnect.log`, `t_reconnect_fixed.log`, `report-patch-STUB-01.diff` | STUB-01 heap OOB read before the fix; clean after the `double-buffer.c` fix | T |
| `tests/stub/t_nullzero.log` | STUB-02 `memcpy(NULL, 0)` UBSan finding | T |
| `tests/pw/t_domid.log` | PW-01 domid mapping, and `-EINVAL` for an absent property | T |
| `tests/dom0/test_dom0_06_getarg.log`, `test_dom0_06_patch_regressions.log`, `test_dom0_06_errexit.log` | DOM0-06, its patch regression, new observation 1 | T |
| `tests/dom0/test_dom0_02.log` | DOM0-02 exit-status masking, `version_check` | T |
| `tests/sdwdate/test_sdw02_root_leaprun.log` | SDW-02 refutation | T |
| `tests/sdwdate/test_sdw01_03.log` | SDW-01 library defaults, SDW-03 parsing | T |
| `tests/onion-grater/test_og.log` | OG-01/02/03/05/06 | T |
| `tests/whonix/test_qw01.log`, `test_qw02.log` | QW-01, QW-02 | T |
| `ref/tor`, `ref/dracut`, `ref/privleap-2ecb29c9809a`, `ref/pulseaudio` | Fetched reference sources, commits recorded above | S |

Upstream files were extracted with `git show <sha>:<path>`. Their sha256 sums are listed in `SOURCES.sha256`, for example `double-buffer.c` `19fd68be...` and `qubes-pw-module.c` `ee5bf0f3...`. The full copy of `qubes-remote-support-provider` was removed after hashing, because it contains upstream's own placeholder `BEGIN OPENSSH PRIVATE KEY` example comment, which trips secret scanners. The QW-01 test only needs `tests/whonix/extract_qrsp_144_184.sh`, which does not contain it. A secret-pattern re-scan of this directory has no hits.

## What would be needed to upgrade any claim

- **OG-01:** a live run on an updated `whonix-gateway-18` (onion-grater 3:14.4). Enable `40_cwtch` or `40_bisq`. From workstation A, subscribe with `SETEVENTS HS_DESC` through `10.152.152.10:9051`. From disposable workstation B, visit a fresh onion. Record that A receives `650 HS_DESC RECEIVED <B's onion> ...`, and that it stops after a scoped fix. That is the bar for a Whonix report. It still wouldn't be a Qubes QSB, because the profile is opt-in.
- **Everything else:** reliability or hardening items, which should stay in `02-outside-threat-model-worth-fixing` or be dropped. Any publication still needs the Fable and Gemini adversarial reviews required by the workspace rules.
