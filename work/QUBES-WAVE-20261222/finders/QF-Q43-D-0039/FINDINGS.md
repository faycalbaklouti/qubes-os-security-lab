# Security Audit Findings: Q43-D-0039

## LEAD Q43-D-0039-01 | qubes-core-admin/qubes/app.py:1198 | Synchronous full-store XML save and double fsync on qubesd event loop triggerable unconditionally by any qube

- **Trust boundary**: `guest -> dom0` (any unprivileged AppVM, DispVM, StandaloneVM, or TemplateVM -> `qubesd` running as `root` in dom0).
- **Exact call chain**:
  1. Default policy `qubes-core-admin/qubes-rpc-policy/90-default.policy:25,26,34` allows `@anyvm -> dom0` for `qubes.FeaturesRequest`, `qubes.NotifyTools`, and `qubes.NotifyUpdates`.
  2. Dom0 RPC wrappers `qubes-core-admin/qubes-rpc/qubes.FeaturesRequest:3-4`, `qubes-core-admin/qubes-rpc/qubes.NotifyTools:3-4`, and `qubes-core-admin/qubes-rpc/qubes.NotifyUpdates:3-4` invoke `/usr/bin/qubesd-query -c /var/run/qubesd.misc.sock ...`.
  3. `qubesd` dispatches requests concurrently onto its single-threaded `asyncio` event loop in `qubes-core-admin/qubes/api/__init__.py:332-345` (`QubesDaemonProtocol.eof_received` -> `respond` -> `self.mgmt.execute`) with no per-source rate limit or concurrency cap.
  4. `qubes-core-admin/qubes/api/misc.py:42-69` (`QubesMiscAPI.qubes_features_request`) and `qubes-core-admin/qubes/api/misc.py:72-103` (`QubesMiscAPI.qubes_notify_tools`) call `self.app.save()` unconditionally at lines `69` and `103` — even when the calling qube is a template-based AppVM/DispVM with zero QubesDB entries and zero state changes. `qubes-core-admin/qubes/api/misc.py:106-144` (`QubesMiscAPI.qubes_notify_updates`) also writes `last-updates-check` and calls `self.app.save()` at lines `131` and `144` (for any updateable VM, or any AppVM with `update_count > 0` whose template is halted and not outdated).
  5. `qubes-core-admin/qubes/app.py:1198-1239` (`Qubes.save`) synchronously builds the full XML DOM via `self.__xml__()` (`qubes/app.py:1173-1193`) and writes it through `qubes-core-admin/qubes/utils.py:247-305` (`replace_file` -> `os.fsync(tmp.fileno())` -> `os.rename` -> `fsync_path(dst_dir)`).

- **Attacker-controlled input and vulnerable code**:
  An unprivileged process inside any running qube controls the invocation frequency and concurrency of `qubes.FeaturesRequest`, `qubes.NotifyTools`, and `qubes.NotifyUpdates` calls (bounded only by `qrexec-daemon`'s `MAX_CLIENTS = MAX_FDS` in `qubes-core-qrexec/daemon/qrexec-daemon.c:96`, with no rate limiting in `qrexec-daemon`, `qubes/api/__init__.py`, `qubes/api/misc.py`, or `qubes/app.py`).

  Vulnerable code in `qubes-core-admin/qubes/app.py:1198-1239`:
  ```python
    def save(self, lock=True, log_level=logging.DEBUG):
        if not self.__locked_fh:
            self._acquire_lock(for_save=True)

        with qubes.utils.replace_file(
            self._store,
            permissions=0o660,
            close_on_success=False,
            logger=self.log,
            log_level=log_level,
        ) as fh_new:
            lxml.etree.ElementTree(self.__xml__()).write(
                fh_new, encoding="utf-8", pretty_print=True
            )
            with suppress(KeyError):  # group not found
                os.fchown(fh_new.fileno(), -1, grp.getgrnam("qubes").gr_gid)

        # update stored mtime, in case of multiple save() calls without
        # loading qubes.xml again
        self.__load_timestamp = os.path.getmtime(self._store)

        # this releases lock for all other processes,
        # but they should instantly block on the new descriptor
        self.__locked_fh.close()
        self.__locked_fh = fh_new

        if not lock:
            self._release_lock()
  ```
  And in `qubes-core-admin/qubes/utils.py:260-285` called synchronously inside `Qubes.save`:
  ```python
    tmp_dir, prefix = os.path.split(dst + "~")
    tmp = tempfile.NamedTemporaryFile(dir=tmp_dir, prefix=prefix, delete=False)
    try:
        yield tmp
        tmp.flush()
        os.fchmod(tmp.fileno(), permissions)
        os.fsync(tmp.fileno())
        if close_on_success:
            tmp.close()
        rename_file(tmp.name, dst, logger=logger, log_level=log_level)
  ```
  (where `rename_file` calls `os.rename(src, dst)` followed by `fsync_path(dst_dir)`).

  **What goes wrong**: `Qubes.save()` performs full-system XML serialization (iterating over all labels, pools, global properties, and every domain's properties, features, tags, devices, and volumes) and two synchronous `fsync()` calls on dom0's filesystem directly on `qubesd`'s single-threaded `asyncio` event loop, with no dirty tracking, no coalescing/debouncing, and no per-caller rate limit. While `Qubes.save()` is blocked in XML serialization and disk `fsync()`, `qubesd` cannot process any other `admin.*`, `internal.*` (such as `internal.GetSystemInfo` used during qrexec policy updates), `admin.Events`, libvirt domain lifecycle callbacks, or QubesDB watch events for any other qube. Repeated concurrent calls from a single unprivileged qube starve `qubesd` system-wide and generate sustained full-file write + double-`fsync` amplification on dom0 storage (even when zero state changed, or by toggling a single `supported-rpc.*` key or invoking `qubes.NotifyUpdates` so state changes on every call).

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - **Preconditions**: None beyond code execution as an unprivileged user inside any running qube (`@anyvm`). All three services (`qubes.FeaturesRequest`, `qubes.NotifyTools`, `qubes.NotifyUpdates`) are `allow` to `dom0` in default `90-default.policy`.
  - **Unverified assumptions**: Exact wall-clock blocking latency of `qubesd` per call and aggregate starvation severity depend on real dom0 storage latency (LUKS/dm-crypt + LVM + ext4/btrfs `fsync()` cost), `qubes.xml` size (number of qubes/features), and the achievable qrexec spawn rate from one guest. Live latency measurements on real Qubes OS 4.3.2 hardware have not been run in this source-only audit.

- **Decisive observation for a verification test**:
  On a live Qubes OS 4.3.2 system, send repeated concurrent `qubes.NotifyTools` (or empty `qubes.FeaturesRequest`) requests from a single unprivileged template-based AppVM while measuring: (1) `/var/lib/qubes/qubes.xml` inode/mtime churn and `fsync` counts on `qubesd` (expected before fix: every request rewrites and double-`fsync`s `qubes.xml` despite zero config changes; expected after fix: no disk write on unchanged state, and coalesced/rate-limited saves on real mutations), and (2) response latency of unrelated dom0/other-qube `qubesd` calls (e.g., `admin.vm.List` / `qvm-ls`) during the flood.

- **Duplicate check (`history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`)**:
  - **New / distinct from existing reports**:
    - `QubesOS/qubes-core-admin#1023` (`Limit the number of features in qubes.FeaturesRequest`) caps the QubesDB key count in a single `qubes.FeaturesRequest` call at 1024 inside `qubes/api/misc.py`, which mitigates single-call `qubes.xml` bloat, but does **not** prevent repeated unconditional `Qubes.save()` + double-`fsync()` execution on 0-key `qubes.FeaturesRequest` calls, on `qubes.NotifyTools` (untouched by `#1023`), or on `qubes.NotifyUpdates`.
    - `QubesOS/qubes-core-admin#1022` addresses `admin.Events` `LimitOverrunError` on oversized `features-request` events, unrelated to `Qubes.save()`.
    - `ADV:06` (`06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md`) covers `qmemman` and `qubesdb-daemon` memory exhaustion, not `Qubes.save()` event-loop blocking.
    - `ADV:11` (`11-LOW-dom0-qubesd-startup-and-save-failures.md`) covers XML-invalid control characters breaking `Qubes.save()`, not guest-triggered `fsync` DoS.

- **`r44` tree check**:
  **Present identically in `r44`**: `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/app.py:1533-1575` (`Qubes.save`) is identical to `r43`, and `r44/qubes-core-admin/qubes/api/misc.py:80,124,162,175` still unconditionally invoke `self.app.save()` on `qubes.FeaturesRequest`, `qubes.NotifyTools`, and `qubes.NotifyUpdates`.

- **Cross-repo variant check (`qubesidx.py`)**:
  - `qubesidx.py similar -k 10 r43:qubes-core-admin/qubes/app.py:Qubes.save` top hits checked:
    - `qubes-core-admin/qubes/firewall.py:Firewall.save` (`600-643`, score `0.7165`): also invokes synchronous `qubes.utils.replace_file()` inside `qubesd`'s event loop, but is only reachable via `admin.vm.firewall.Set` (`scope="local", write=True`, not allowed for `@anyvm` under defaults; reachable only by dom0, delegated local admins, or `@tag:backup-restore-mgmt` on `@tag:backup-restore-in-progress`). Not an `@anyvm` variant.
    - `qubes-core-admin/qubes/backup.py:BackupHeader.save` (`114-123`, score `0.6417`): dom0 backup creation only, not guest-triggerable.
    - `qubes-core-admin/qubes/storage/file.py:FileVolume.commit` (`393-405`, score `0.6269`): VM stop/commit lifecycle only.
    - `qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.set_notes` (`2757-2769`, score `0.6092`): synchronous file write without `fsync`, gated by `admin.vm.notes.Set` (`scope="local", write=True`, not allowed for `@anyvm`).
  - `qubesidx.py query --tree r43 -k 12 "synchronous save replace_file fsync XML write called from guest qrexec RPC without rate limit"` top hits checked:
    - `qubes-core-admin/qubes/app.py:Qubes.save` (`1198-1239`, score `0.7386`) and `qubes/firewall.py:Firewall.save` (`600-643`, score `0.6439`, checked above).
    - `qubes-core-admin/qubes/storage/reflink.py:_replace_file` (`448-452`, score `0.5634`): storage volume operations only, not directly triggerable via `misc.sock`.
    - `qubes-gui-daemon/gui-daemon/xside.c:save_clipboard_metadata` (`861-892`, score `0.5906`), `save_clipboard_file_xevent_timestamp` (`827-841`), `save_clipboard_source_vmname` (`844-858`): per-VM `qubes-guid` metadata files written only on user-triggered clipboard shortcuts (Ctrl+Shift+C/V), not unprompted guest RPCs.

- **Confidence**: `medium` — Default-policy reachability from any unprivileged qube (`90-default.policy`), unconditional `self.app.save()` calls on no-op `qubes.FeaturesRequest`/`qubes.NotifyTools` requests, synchronous double-`fsync` execution on `qubesd`'s single-threaded event loop, and absence of any rate limiting across `qrexec-daemon` / `qubesd` are confirmed in both `r43` and `r44`. Rated `medium` rather than `high` because real-world `qubesd` stall duration and whether the resulting impact rises above low-priority local DoS (given qrexec per-call fork overhead) require live timing on real Qubes OS 4.3.2 dom0 storage.
