# Security Findings — Chunk Q44-G-0154 (`qubes-core-agent-linux/qubes-rpc/tar2qfile.c:1-864`)

## LEAD Q44-G-0154-01 | qubes-core-agent-linux/qubes-rpc/tar2qfile.c:739-772 | Unbounded heap growth and quadratic CPU scan in `dirs_headers_sent` allow DoS of `backup-restore-storage` VM

- **Trust boundary:** Untrusted backup archive creator (and/or compromised `@tag:backup-restore-mgmt` disposable VM in paranoid mode) -> `@tag:backup-restore-storage` AppVM (the user's VM holding backups and potentially other personal data/workloads) during `qubes.RestoreById` (or `qubes.Restore` when restoring an untrusted archive stored in a higher-trust AppVM).
- **Exact call chain:**
  1. `85-admin-backup-restore.policy:29` allows `@tag:backup-restore-mgmt` to invoke `qubes.RestoreById+*` on `@tag:backup-restore-storage` during `qvm-backup-restore --paranoid-mode`.
  2. `qubes-core-agent-linux/qubes-rpc/qubes.RestoreById:39` reads attacker-controlled `untrusted_paths` from stdin (when `backup-restore-mgmt` is compromised) and invokes `/usr/lib/qubes/tar2qfile "$TARGET" "${untrusted_paths[@]}"` (`qubes.RestoreById:49`) or `/usr/lib/qubes/tar2qfile "$tmpdir/backup-data" "${untrusted_paths[@]}"` (`qubes.RestoreById:65`).
  3. `tar2qfile.c:957` (`main`) -> `tar2qfile.c:868` (`tar_file_processor`) -> `tar2qfile.c:894` calls `ustar_rd(fd, &hdr, buf, &sb, filters)`.
  4. For each `REGTYPE` tar entry matching any filter (or all entries if no filters are passed), `ustar_rd` (`tar2qfile.c:709-789`) splits the 255-byte `prefix`/`name` path on `'/'`, linearly scans `dirs_headers_sent[0..n_dirs-1]` (`tar2qfile.c:739-750`), and appends every unseen directory prefix via `realloc(dirs_headers_sent, ...)` + `malloc(len)` (`tar2qfile.c:759-771`), never freeing entries for the lifetime of the process.
- **What the attacker controls & vulnerable code:**
  An attacker who controls the untrusted backup tar archive (explicitly in scope for `--paranoid-mode`, where the user restores an untrusted backup stored in a trusted storage VM, or via a remote retrieval command like `ssh`/`curl` registered as `backup_location`) controls every USTAR header's `prefix` (155 bytes) and `name` (100 bytes), `typeflag` (`REGTYPE`), and `size` (`0`). In paranoid mode, a compromised `backup-restore-mgmt` disposable also controls `untrusted_paths` (e.g., passing an empty filter list so every entry matches) and controls the receiving end of the `qubes.RestoreById` pipe (so it can drain `stdout` without imposing `qfile-unpacker`'s `UPDATES_MAX_FILES` / `EDQUOT` cutoff, and can invoke `qubes.RestoreById+<id>` repeatedly while `qubes.RegisterBackupLocation` stays open).

  Vulnerable code (`qubes-core-agent-linux/qubes-rpc/tar2qfile.c:738-772`):
  ```c
		// Verify if qfile headers for the current path have already been sent based on the dirs_headers_sent table
		dir_found = 0;
		for (i = 0; i < n_dirs; ++i) {
#ifdef DEBUG
			fprintf(stderr,"Comparing with %d %d %s %s\n",i,n_dirs,dirs_headers_sent[i],path);
#endif
			if (strcmp(dirs_headers_sent[i],path)==0) {
#ifdef DEBUG
				fprintf(stderr,"Directory headers already sent\n");
#endif
				dir_found=1;
				break;
			}
		}
		if (dir_found == 0) {
                        // Register the current path as being sent in the dirs_headers_sent table
#ifdef DEBUG
			fprintf(stderr,"Inserting %s into register\n",path);
#endif
			size_t new_alloc_size;
			if (n_dirs >= INT_MAX || __builtin_mul_overflow(sizeof(char *), ++n_dirs, &new_alloc_size))
				gui_fatal("Too many directories already sent");
			dirs_headers_sent = realloc(dirs_headers_sent, new_alloc_size);
			if (dirs_headers_sent == NULL)
				return MEMORY_ALLOC_FAILED;
			size_t len = strlen(path) + 1;
			dirs_headers_sent[n_dirs-1] = malloc(len);
			if (dirs_headers_sent[n_dirs-1] == NULL)
				return MEMORY_ALLOC_FAILED;

			memcpy(dirs_headers_sent[n_dirs-1], path, len);
  ```
- **What goes wrong:**
  1. **Amplified unbounded heap growth:** A single 512-byte zero-length `REGTYPE` tar block with a 255-byte nested path (e.g. `0/1/2/.../x`, up to ~127 slash-separated directory components) inserts up to ~127 distinct strings (cumulative string length ~16 KB plus glibc malloc chunk headers and an ever-growing `realloc` pointer array) into `dirs_headers_sent`. That is a >32x RAM amplification relative to tar input bytes, and up to ~127x amplification relative to `qfile-unpacker`'s file-count limit. Because `dirs_headers_sent` is only bounded at `INT_MAX` (~2.1 billion entries), `tar2qfile` can exhaust the storage VM's memory (triggering the OOM killer inside `backup-restore-storage` and killing other processes in that VM).
  2. **Quadratic CPU consumption (`O(n_dirs^2)`):** Every newly encountered directory prefix scans the entire `dirs_headers_sent` array with `strcmp` before insertion, AND every subsequent file sharing deep prefixes scans linearly for each component. Even a modest tar archive (a few megabytes of 512-byte headers with ~100,000 unique directory paths) triggers ~5 billion `strcmp` calls plus repeated `realloc` copies, pegging CPU at 100% and stalling `backup-restore-storage` / the restore operation.
  3. **Compounding factor in `qubes.RestoreById`:** While `qubes.RegisterBackupLocation` stays open during paranoid restore, a compromised `backup-restore-mgmt` disposable can invoke `qubes.RestoreById+<id>` concurrently (multiple parallel `tar2qfile` instances) against `backup-restore-storage` with empty filters, multiplying both RAM and CPU exhaustion in `backup-restore-storage`.
  4. *(Related reliability bug already tracked in `ADV:12-LOW`)*: When `realloc`/`malloc` eventually fails under OOM, `ustar_rd` returns `MEMORY_ALLOC_FAILED` after leaking `dirs_headers_sent`, `path`, and `dirbuf`, and `tar_file_processor` (`tar2qfile.c:894-905`, outside this chunk) ignores `MEMORY_ALLOC_FAILED` and exits `0`.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - User runs `qvm-backup-restore --paranoid-mode` (or `qvm-backup-restore`) against a backup archive stored in (or streamed through) a separate AppVM (`backup-restore-storage`) where the archive contents are untrusted.
  - Under normal (honest) `dom0` or `backup-restore-mgmt` header retrieval, `_retrieve_backup_header_files` passes specific filter filenames (`backup-header`, `qubes.xml.000`, etc.) and sets `UPDATES_MAX_FILES` in `qfile-unpacker`. However:
    - During header retrieval, `tar2qfile` uses prefix matching (`strncmp` without component boundary), so an archive containing many files prefixed with `backup-header/...` or `qubes.xml.000/...` still matches the header filter and emits up to ~120 directory headers per matched entry BEFORE `qfile-unpacker` hits `UPDATES_MAX_FILES` (though `qfile-unpacker` counts `total_files++` per header including `S_IFDIR`, so an honest `qfile-unpacker` limits `dirs_headers_sent` to `UPDATES_MAX_FILES`, e.g. `len(files)` during header fetch and `2*(10*len(vms_dirs) + vms_size/100MB)` during VM restore, unless `--ignore-size-limit` is passed).
    - **Crucially**, in `--paranoid-mode`, if the untrusted backup compromises `backup-restore-mgmt` (or `backup-restore-mgmt` is otherwise malicious), `backup-restore-mgmt` is the peer on the `qubes.RestoreById` qrexec channel, does NOT have to run `qfile-unpacker` or enforce `UPDATES_MAX_FILES`, can pass empty filters, and can spawn multiple parallel `qubes.RestoreById+<id>` calls to exhaust RAM/CPU in `backup-restore-storage`.
    - Also, during honest restore with `--ignore-size-limit` (`limit_count = '0'`), `qfile-unpacker` imposes no file-count cap, allowing a single untrusted backup archive to trigger unbounded `dirs_headers_sent` growth and `O(N^2)` CPU exhaustion in the backup storage VM.
  - Unverified assumption: whether a realistic backup storage VM's default memory limit (e.g., 400-4000 MB) is exhausted faster via `dirs_headers_sent` than via concurrent `qubes.RestoreById` invocations alone, and whether the attacker's archive is large enough (a few MB of 512-byte headers suffices for multi-hundred-MB heap usage and multi-minute CPU burn).
- **Decisive observation for verification testing (description only):**
  Feed `tar2qfile` (with no filters or a matching prefix filter) a small synthetic USTAR archive (e.g., 1-2 MB) consisting of 0-byte `REGTYPE` entries whose 255-byte `prefix`+`name` paths generate distinct deep directory prefixes (`d00001/a/b/.../z`, `d00002/a/b/.../z`, ...), draining stdout without `EDQUOT`. Measure RSS memory growth (expecting >30x amplification over archive size and unbounded monotonic growth) and wall-clock CPU time as entry count doubles from 1,000 to 2,000 to 4,000 (expecting ~4x quadratic growth per doubling). Compare against a fixed version enforcing a bounded directory cache/hash set or sane directory cap.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
    - `ADV:12-LOW-backup-restore-gpt-and-salt-update-error-handling.md` and `ref/tracker/patches/qubes-core-agent-linux.patch` (PATCH 01/02/03) previously reported three reliability bugs in `tar2qfile.c` (`MEMORY_ALLOC_FAILED` ignored + realloc leaks, `INVALID_HEADER` ignored -> exit 0, and prefix-only filter matching), all judged outside threat model and not submitted upstream.
    - Upstream `qubes-core-agent-linux/debian/changelog:525` (`tar2qfile: Avoid integer overflow`) fixed `sizeof(char *) * ++n_dirs` overflow at `INT_MAX`, but did **not** bound memory or fix the `O(N^2)` linear scan in `dirs_headers_sent`.
    - `qubes-issues#11401` is about slow `scrypt` KDF parameters in `qubesadmin/backup/restore.py`, not `tar2qfile.c`.
  - **Status:** New (not previously reported in `history.tsv` or `ref/tracker/`).
- **r43 comparison:**
  `/srv/lanes/qubeswave/trees/r43/qubes-core-agent-linux/qubes-rpc/tar2qfile.c` is byte-for-byte identical to `r44` (`diff -u` returned empty, confirmed in `r43-delta.tsv:374`). `r43` has the exact same vulnerable code at lines 738-772.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-agent-linux/qubes-rpc/tar2qfile.c:ustar_rd -k 10`: top hits are `tar2qfile.c` (`tar_file_processor`, `ustar_id`, `main`), `qubes-linux-utils/qrexec-lib/unpack.c` (`process_one_file*`, `do_unpack_ext` — checked; `unpack.c` keeps no unbounded per-directory array and enforces `files_limit`/`bytes_limit`), and `qubes-linux-utils/qrexec-lib/pack.c` (`single_file_processor` — checked; no directory table).
  - `qubesidx.py query 'unbounded realloc array growing in loop on untrusted input' -k 10`: checked `qubes-core-qrexec/libqrexec/buffer.c:limited_malloc` (bounded by `BUFFER_LIMIT`), `qubes-gui-daemon/gui-common/double-buffer.c:double_buffer_append` (bounded by `BUFFER_SIZE_MAX`), `qubes-core-qrexec/libqrexec/ioall.c:qubes_read_all_to_malloc` (bounded by `max_bytes`), and `qubes-core-qubesdb/daemon/buffer.c:buffer_append` (unbounded growth in qubesdb daemon — already covered in `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion`). No unaddressed sibling variant found for `tar2qfile.c`'s directory deduplication table.
- **Confidence:** `low` — The unbounded `dirs_headers_sent` heap growth and `O(N^2)` linear scan at `tar2qfile.c:739-772` are unequivocally present in code, and cross a real trust boundary (`backup-restore-mgmt` / untrusted backup -> `backup-restore-storage`) during paranoid restore. Confidence is rated `low` as a Qubes security impact because: (1) it is DoS-only (CPU/RAM exhaustion inside the `backup-restore-storage` AppVM, not code execution or confidentiality/integrity break, and never affects `dom0`), (2) in default non-paranoid restore `tar2qfile` is considered part of the untrusted backup storage VM and `qfile-dom0-unpacker`'s `UPDATES_MAX_FILES` caps emitted headers unless `--ignore-size-limit` is used, and (3) even in paranoid mode it requires the user to restore an untrusted backup stored in a separate trusted storage VM and either `--ignore-size-limit` or a compromised `backup-restore-mgmt` peer.

---

### Non-security / already-tracked reliability notes (not filed as new security leads)
The following defects in `tar2qfile.c:1-864` were also observed during line-by-line review, but are already recorded in `ref/tracker/advisories/02-outside-threat-model-worth-fixing/12-LOW-backup-restore-gpt-and-salt-update-error-handling.md` and `ref/tracker/patches/qubes-core-agent-linux.patch` (PATCH 01-03) and do not cross a Qubes security boundary on their own:
1. **`tar2qfile.c:720-729, 761-769`:** Memory leaks on `malloc`/`realloc` failure (`dirbuf`, `path`, and overwritten `dirs_headers_sent` pointer) and pre-incrementing `++n_dirs` before allocation succeeds; `MEMORY_ALLOC_FAILED` return value is ignored by `tar_file_processor` (`tar2qfile.c:894-905`), causing silent truncation with exit status 0.
2. **`tar2qfile.c:440-445`:** `INVALID_HEADER` return value is ignored by `tar_file_processor`, causing silent truncation with exit status 0.
3. **`tar2qfile.c:671-682`:** Filter matching uses raw prefix `strncmp` without checking path-component boundaries (`/` or `\0`), allowing filter `vm1` to match `vm10/...`.
4. **`tar2qfile.c:496`:** `#if defined(_FILE_OFFSET_BITS) && _FILE_OFFSET_BITS == 64` calls undeclared `asc_uqd(...)` (dead on 64-bit builds without `-D_FILE_OFFSET_BITS=64`, would fail to compile if defined).
