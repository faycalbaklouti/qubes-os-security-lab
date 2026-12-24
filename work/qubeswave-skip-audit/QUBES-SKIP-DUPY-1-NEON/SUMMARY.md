# Triage Summary - `QUBES-SKIP-DUPY-1-NEON` (Rows 1..80 of `skipped-duphint-yes.tsv`)

Intermediate same-family deduplication audit of rows 1..80 (1-indexed data rows, `Q44-G-0001-02` through `Q44-G-0132-01`) of `/srv/lanes/qubeswave/skipped-duphint-yes.tsv` against `/srv/lanes/qubeswave/live-qubes-queue.tsv`, `/srv/lanes/tracker-push/docs/submissions.md`, `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/tracker-push/{advisories,audit,proofs,docs,patches,work}/`, `QUBES-HARNESS-BATCH1..12`, `QUBES-CLAIM-AUDIT-*`, sibling `QUBES-SKIP-*` lanes, and read-only source trees under `/srv/lanes/qubeswave/trees/{r44,r43}`.

Because this triage runs in the same model family as the first-pass finder, every non-duplicate survivor is marked `needs-second-family-or-live` and is not a final cross-family verdict.

## Counts

| Verdict | Count |
|---|---:|
| `queue-p1-sec` | 0 |
| `queue-p2-sec` | 5 |
| `bug-note` | 0 |
| `duplicate` | 75 |
| `refuted` | 0 |
| **Total checked** | **80 / 80** |

Status line: `done: 80/80 checked (0 queue-p1-sec, 5 queue-p2-sec, 0 bug-note, 75 dup, 0 refuted)`.

## False Duplicates Caught (`queue-p2-sec`, all `needs-second-family-or-live`)

### 1. Row 51 - `Q44-G-0075-01` (`qubes-app-linux-usb-proxy/qubes-rpc/qubes.USBAttach:16`)

- Status: `queue-p2-sec` (`needs-second-family-or-live`).
- Affected trees: `r44` and `r43` (identical in `qubes-rpc/qubes.USBAttach`, `src/usb-import`, `qubesusbproxy/core3ext.py`, and `qubes/ext/utils.py`).
- Why it is a false duplicate: The finder itself recorded `Status: New (not previously reported or fixed)` in `QF-Q44-G-0075/FINDINGS.md`, but the row was flagged `dup_hint=yes`. `ADV:61` (`qubes-issues#11373`, `qubes-core-admin#1016`) covers `qubes.GetDate` (`sys-net -> dom0`), not USB attach. `ADV:13` and `ADV:50` cover `qubes.USBDetach` exit-status and input validation bugs, not handshake timeouts. `QUBES-HARNESS-BATCH1` (`Q44-G-0076-01`) and `QUBES-HARNESS-BATCH7` (`Q43-D-0034-01`, `live-qubes-queue.tsv` #27) cover a compromised frontend VM stalling `qubes.USBAttach` to keep runtime policy files alive or OOM `qubesd`, whereas `Q44-G-0075-01` crosses the opposite boundary (`sys-usb -> honest frontend AppVM/HVM stubdom` and `sys-usb -> dom0`).
- Verified mechanism: `qubes-rpc/qubes.USBAttach:12-20` backgrounds `qrexec-client-vm "$domain" "qubes.USB+$busid" /usr/lib/qubes/usb-import "$statefile"` and blocks indefinitely on `wait "$!"` (line 16), while `src/usb-import:120` blocks indefinitely on `read untrusted_devid untrusted_speed untrusted_extra` waiting for `sys-usb`. On `/qubes-usb-devices` QubesDB updates, `qubes/ext/utils.py:110` (`device_list_change`) schedules unthrottled `asyncio.ensure_future(resolve_conflicts_and_attach(ext, to_attach))`, and `core3ext.py:714` awaits an untimed `vm.run_service_for_stdio("qubes.USBAttach", ...)`.
- Security boundary and preconditions: Compromised `sys-usb` against any running qube with an opt-in `AUTO` USB assignment can toggle or advertise matching ports while accepting `qubes.USB+<port>` without replying, accumulating concurrent stalled attaches that hold `/run/qubes/policy.d/50-usb-proxy-*.policy` files, dom0 `qrexec-client` connections (~33 Xen grant pages each; ~31 stalls exhaust dom0's 1024-page `xen_gntalloc` pool), and 2 frontend `qrexec-agent` `MAX_FDS=256` slots per stall (persisting even if dom0 kills `qrexec-client`, because `libqrexec/process_io.c` waits in `waitpid` until `qubes.USBAttach` exits). Manual `qvm-usb attach` also hangs indefinitely and leaks its temporary policy file and frontend slot.

### 2. Row 54 - `Q44-G-0080-03` (`qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:332`)

- Status: `queue-p2-sec` (`needs-second-family-or-live`).
- Affected trees: `r44` and `r43` (byte-identical `helpers/vchan-socket-proxy.c`; same source ships in upstream Xen dom0 `tools/vchan/vchan-socket-proxy.c`).
- Why it is a false duplicate: The finder explicitly noted that Items 1, 2, and 3 are new, and the row received `dup_hint=yes` only because a minor 4th item cited `ADV:31-MEDIUM` Bug 2 (`ctrl->blocking` / `qubes-vmm-xen#224`). Direct inspection of `patches/verified/userspace-c/m2-04-xen-419-vchan-socket-proxy.patch` confirms none of Items 1-3 are fixed or covered in `ADV:31`, `audit/phase2/stubdom-virt.md`, or `live-qubes-queue.tsv` (and it is distinct from `Q44-G-0080-04` `discard_buffers()` in `QUBES-SKIP-MED-1-NEON`).
- Verified mechanism:
  1. `data_loop:332-333` loops `while (outsiz) socket_wr(state->output_fd);` on a socket marked `O_NONBLOCK` (`main:546`, `connect_socket:182`). When `write()` returns `EAGAIN`, `socket_wr:126-128` leaves `outsiz` unchanged, creating a 100%-CPU spin with no `select()`/`poll()`.
  2. `data_loop:353-356` loops `while (insiz) { vchan_wr(state->ctrl); libxenvchan_wait(state->ctrl); }` on socket EOF without checking `libxenvchan_is_open(state->ctrl)`, hanging permanently if the vchan peer closes or stops draining the ring.
  3. `socket_wr:126-128` ignores neither `SIGPIPE` nor `EPIPE`, exiting the proxy process instead of closing only the failed socket connection.
- Security boundary and preconditions: Inside `qubes-vmm-xen-stubdom-linux` (`rootfs/init:212`, server mode), the attacker is a compromised QEMU inside the stubdomain causing self-DoS on its own proxy. On the identical Xen dom0 client-mode binary (`tools/vchan/vchan-socket-proxy.c`), the attacker is a compromised HVM stubdomain crossing `stubdom -> dom0` to pin a root-owned dom0 QMP proxy at 100% CPU or permanently hang it.

### 3. Row 59 - `Q44-G-0089-01` (`qubes-core-admin/qubes/app.py:581`)

- Status: `queue-p2-sec` (`needs-second-family-or-live`).
- Affected trees: `r44` only (`r43/qubes-core-admin/qubes/app.py:367-440` does not contain `query_xs_memory`, `memory_with_swap_used`, or `swap_used`).
- Why it is a false duplicate: Zero hits exist in `live-qubes-queue.tsv`, `docs/submissions.md`, `history.tsv`, `advisories/`, `audit/`, `proofs/`, `QUBES-HARNESS-BATCH1..12`, or sibling `QUBES-SKIP-*` lanes. `ADV:06` covers `qubes/qmemman/algo.py` (`memory/meminfo` in `qmemmand`), not `qubes/app.py:query_xs_memory` or `memory/swapinfo`. The only prior mention in `tracker-push` is a single optional bullet in an internal scratch spec (`work/EXP-U36/finding-05/patch/PATCH-SPEC.md:11`).
- Verified mechanism: On startup, `QubesVM.create_xs_entries()` (`qubes/vm/qubesvm.py:3261-3270`) grants every default memory-balanced guest XenStore write ownership of `/local/domain/{xid}/memory/meminfo` and `/local/domain/{xid}/memory/swapinfo`. In `r44`, `QubesHost.get_vm_stats().query_xs_memory()` (`qubes/app.py:564-583`) checks only `untrusted_value.isascii() and untrusted_value.isdigit()` with no digit-length cap (unlike `AbstractQubesAPI.validate_number`, which caps at `< 20` digits), calls `int(untrusted_value)` at line 581, and broadcasts the resulting ~2,048-digit integers (~`10^2048`) every 3 seconds via `admin.vm.Stats` (`qubes/api/admin.py:2635, 2642`) to all dom0/GuiVM subscribers (`qui-domains`, `qubes-manager`).
- Security boundary and preconditions: Any default memory-balanced AppVM/DispVM/TemplateVM -> `dom0`/`GuiVM` `admin.vm.Stats` consumers. A guest can keep `memory/meminfo` small (avoiding `qmemman`) while writing >= 309 digits to `memory/swapinfo`, triggering `OverflowError: int too large to convert to float` in any Python consumer performing float division (e.g. `/ 1024`) or 64-bit integer overflow in native consumers. Needs a live R4.4 check against real `qui-domains` and `qubes-manager` consumers.

### 4. Row 71 - `Q44-G-0108-02` (`qubes-core-admin/qubes/ext/admin.py:109`)

- Status: `queue-p2-sec` (`needs-second-family-or-live`).
- Affected trees: `r44` (`qubes/ext/admin.py:53,109-123`, `qubes/api/admin.py:1783`) and `r43` (`qubes/ext/admin.py:48,76-90`, `qubes/api/admin.py:1352`).
- Why it is a false duplicate: The `backup-restore-` half of Row 71 is a true duplicate of `ADV:02`, `QubesOS/qubes-issues#11358`, and open PR `QubesOS/qubes-core-admin#1032`. However, direct inspection of `proofs/QubesOS__qubes-core-admin__1032-r3/commits.patch` and `patches/qubes-core-admin.patch` confirms that `"disp-created-by-"` is omitted from both open PR `#1032` and every tracker patch, and has zero hits across `live-qubes-queue.tsv`, `submissions.md`, `history.tsv`, `advisories/`, `audit/`, `proofs/`, and `QUBES-HARNESS-BATCH*`.
- Verified mechanism: `QubesAdminAPI.vm_create_disposable` (`r44 api/admin.py:1782-1783`, `r43:1351-1352`) stamps both `"created-by-" + str(self.src)` and `"disp-created-by-" + str(self.src)` on newly created disposables, while `PROTECTED_TAG_PREFIXES` (`ext/admin.py:53` / `r43:48`) lists only `("created-by-", "guivm-", "audiovm-", "relayvm-")` (and PR `#1032` adds only `"backup-restore-"`).
- Security boundary and preconditions: Any non-dom0 caller granted `admin.vm.tag.Set` or `admin.vm.tag.Remove` (such as `@tag:backup-restore-mgmt` on `@tag:backup-restore-in-progress` under default `85-admin-backup-restore.policy:21`, or an opt-in delegated GuiVM/MgmtVM under `admin-local-rwx`) can forge or remove `disp-created-by-*` tags. Requires an opt-in custom Admin API policy referencing `@tag:disp-created-by-*` (no shipped policy currently references it), making it a clean 1-line follow-up to PR `#1032`.

### 5. Row 74 - `Q44-G-0110-05` (`qubes-core-admin/qubes/ext/gui.py:170`)

- Status: `queue-p2-sec` (`needs-second-family-or-live`).
- Affected trees: `r44` (`ext/gui.py:170-176`, `ext/audio.py:87-93`, `ext/relay.py:26-32`) and `r43` (`ext/gui.py:61-65`, `ext/audio.py:87-93`, `ext/relay.py:26-32`).
- Why it is a false duplicate: The `DispVM.__init__` / missing `clone-properties` half of Row 74 (and Row 73 `Q44-G-0108-05`) duplicates `ADV:49`, `QubesOS/qubes-issues#11371`, and open PR `QubesOS/qubes-core-admin#1014` (the finder mis-cited `#11372`/`#1015`). Direct inspection of `work/GITHUB-SNAPSHOT/QubesOS__qubes-core-admin__1014.diff` and `patches/qubes-core-admin.patch` confirms that PR `#1014` only adds `clone-properties` handlers and does **not** fix `on_domain_init_load` in `ext/gui.py`, `ext/audio.py`, or `ext/relay.py`, and no existing queue, batch, advisory, or proof entry covers this `domain-load` reconciliation defect.
- Verified mechanism: In `GUI.on_domain_init_load` (`r44 ext/gui.py:170-176`), `if not guivm: return` exits immediately without pruning stale `guivm-*` tags when `vm.guivm` is `None`, and `if "guivm-" + guivm.name not in vm.tags:` skips calling `on_property_set` whenever the expected tag coexists with an extra stale `guivm-<other>` tag. `AUDIO.on_domain_init_load` (`ext/audio.py:87-93`, also noted in Row 73 `Q44-G-0108-05`) and `Relay.on_domain_init_load` (`ext/relay.py:26-32`) share the identical defect.
- Security boundary and preconditions: Opt-in non-dom0 `GuiVM` (`sys-gui*`), `AudioVM` (`sys-audio`), or `RelayVM` setups where a qube acquired stale/duplicate protected tags (for example via `Q44-G-0108-06`/`Q44-G-0110-01` `property-reset:default_{gui,audio}vm` or pre-`#1014` named disposables). Because `on_domain_init_load` skips reconciliation, those stale authorization tags survive `qubesd` restarts and reboots permanently instead of being pruned on load.

## Notable Verified True Duplicates Checked Against Harness Batches and Queue

Several rows looked like potential false duplicates from `history.tsv` alone but were confirmed exact duplicates once cross-checked against `QUBES-HARNESS-BATCH1..12`, `live-qubes-queue.tsv`, and full proof/patch diffs:

- Row 5 (`Q44-G-0007-01`, `xside.c:747` missing `O_CLOEXEC` on `appviewer.lock`): exact `r44` twin of `Q43-D-0003-01` reproduced on both `r44` and `r43` in `QUBES-HARNESS-BATCH9` (#5) and queued in `live-qubes-queue.tsv` #33.
- Row 17 (`Q44-G-0018-02`, `pacat-simple-vchan.c:1098` blocking playback vchan): verified directly in `proofs/QubesOS__qubes-gui-daemon__198-revision/patches/0001-pulse-wait-for-record-vchan-space-in-the-main-loop.patch` (lines 20 and 132-138 switch `vchan_play_async_connect` to non-blocking `false`).
- Row 19 (`Q44-G-0020-01`, `mic.py:102`): `untrusted_qdb` mic state and forged-`"1"` copy duplicate `ADV:23-MEDIUM` (`H03-04`), while the `QubesVMError` `property-set:audiovm` DoS and halted-`newvalue` `AttributeError` fallthrough duplicate `live-qubes-queue.tsv` #77 (`Q43-D-0010-03` via `QUBES-SKIP-HI-2-NEON`).
- Row 25 (`Q44-G-0031-03`, `qrexec-daemon.c:1088` 4096-byte RemoteVM response cap triggering `qrexec-policy-exec` fallback): exact `r44` twin of `Q43-D-0018-03` reproduced on both `r44` and `r43` in `QUBES-HARNESS-BATCH9` (#2), extending `ADV:41` (`S6-03`).
- Row 46 (`Q44-G-0057-03`, `db-daemon.c:729` blocking vchan TOCTOU): duplicates `QubesOS/qubes-issues#7269`, `QUBES-HARNESS-BATCH4` (#5 `Q44-G-0055-01`), and `proofs/QubesOS__qubes-core-vchan-xen__48-blocking-toctou`.
- Row 60 (`Q44-G-0090-03`, `qubes/app.py:1533` `\x0b`/`\x0c` breaking `Qubes.save()`): duplicates `ADV:11-LOW:48-52`, `audit/phase1/core-admin.md` M3, and `QUBES-HARNESS-BATCH6` (#7 `Q43-D-0053-03`).
- Row 61 (`Q44-G-0093-02`, `qubes/backup.py:954`): sub-defects 1-2 duplicate `qubes-issues#9739` / `qubes-core-admin#1024`, and sub-defect 3 (stalled/EOF-ignoring `target_vm`) is upstream `qubes-issues#6537`, explicitly noted in `proofs/QubesOS__qubes-core-admin__backup-target-vm-hang/README.md:89`.
- Row 64 (`Q44-G-0098-04`, `qubes/firewall.py:484`): duplicates `ADV:05-MEDIUM` / `#11319` / `#999`, `#1036`, and `live-qubes-queue.tsv` #123 (`Q43-D-0055-01` for uncancelled `Firewall.save()` `TimerHandle` accumulation).
- Row 75 (`Q44-G-0112-02`, `supported_features.py:102` rotating `supported-rpc.*` -> `Emitter._match_event_handlers` `@functools.cache` bypass of PR `#1023`): exact duplicate of `Q44-G-0097-01` reproduced in `QUBES-HARNESS-BATCH1` (#6 / `QUBES-CLAIM-AUDIT-PILOT-ASTRA`; see also `QUBES-SKIP-HI-1-NEON` Row 17 `Q44-G-0110-02`) and open PR `qubes-core-admin#1023` (Path B).
