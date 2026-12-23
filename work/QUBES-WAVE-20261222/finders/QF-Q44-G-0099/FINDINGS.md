# Security Audit Findings: Q44-G-0099 (`qubes-core-admin/qubes/tarwriter.py`)

## LEAD Q44-G-0099-01 | qubes-core-admin/qubes/tarwriter.py:179 | Compromised qube can trigger dom0 OOM and backup DoS via alternating 512-byte blocks in `qubes.tarwriter`

### Trust boundary and call chain
- **Trust boundary**: `guest -> dom0` (compromised AppVM, StandaloneVM, or TemplateVM -> dom0 `qubesd` / `python3 -m qubes.tarwriter`).
- **Call chain**:
  1. User or scheduled backup invokes `qvm-backup` / `QubesAdminAPI.backup_execute` (`qubes-core-admin/qubes/api/admin.py:2510-2546`).
  2. `Backup.backup_do` (`qubes-core-admin/qubes/backup.py:825-992`) starts `Backup._wrap_and_send_files` (`qubes-core-admin/qubes/backup.py:687-788`).
  3. For every `save_on_stop=True` volume (`private` on AppVMs/StandaloneVMs/TemplateVMs, and `root` on StandaloneVMs/TemplateVMs; `qubes-core-admin/qubes/backup.py:411-421`), `volume.export()` returns a block device path on Qubes OS's default `lvm_thin` pool (`/dev/mapper/<vg>-<vid>`, `qubes-core-admin/qubes/storage/lvm.py:370-373, 570-575`) or `zfs` pool (`/dev/zvol/...`, `qubes-core-admin/qubes/storage/zfs.py:2515-2556`).
  4. Because `stat.S_ISBLK(file_stat.st_mode)` is `True` (and `file_info.name != os.path.basename(path)`), `Backup._wrap_and_send_files` (`qubes-core-admin/qubes/backup.py:725-756`) spawns `python3 -m qubes.tarwriter --override-name=vm<qid>/<vol>.img [--use-compress-program=<filter>] <dev_path>` directly in dom0 (under `qubesd.service`, which sets no memory cgroup cap in `qubes-core-admin/linux/systemd/qubesd.service:1-16`).
  5. `main` (`qubes-core-admin/qubes/tarwriter.py:179`) calls `list(get_sparse_map(input_file))` (`tarwriter.py:84-122`), passes the full list to `TarSparseInfo(header_name, sparse_map)` (`tarwriter.py:31-50`) which calls `format_sparse_map()` (`tarwriter.py:58-71`), then calls `tar_info.tobuf(tarfile.PAX_FORMAT)` (`tarwriter.py:73-81`) and `copy_sparse_data(input_file, output, sparse_map)` (`tarwriter.py:125-148`).

### Attacker control, vulnerable code, and failure mode
- **What the attacker controls**: Arbitrary contents of the qube's `private` volume (default 2 GiB, `qubes/config.py:78`, frequently resized to 10-50+ GiB for user qubes) and, for StandaloneVMs and TemplateVMs, its `root` volume (default 10 GiB, `qubes/config.py:79`). Even an **unprivileged process** inside an AppVM can populate `/home/user` (on ext4 over `private.img`) with a regular file containing alternating 512-byte non-zero and 512-byte zero sectors, because each 4 KiB filesystem block maps to four alternating non-zero/zero 512-byte sectors on the underlying block device; guest root can fill 100% of the volume directly.
- **Vulnerable code** (`qubes-core-admin/qubes/tarwriter.py`):
  - `get_sparse_map` (`tarwriter.py:95-116`):
    ```python
        zero_block = bytearray(tarfile.BLOCKSIZE)
        buf = bytearray(BUF_SIZE)
        in_data_block = False
        data_block_start = 0
        buf_start_offset = 0
        while True:
            buf_len = input_file.readinto(buf)
            if not buf_len:
                break
            for offset in range(0, buf_len, tarfile.BLOCKSIZE):
                if buf[offset : offset + tarfile.BLOCKSIZE] == zero_block:
                    if in_data_block:
                        in_data_block = False
                        yield (
                            data_block_start,
                            buf_start_offset + offset - data_block_start,
                        )
                else:
                    if not in_data_block:
                        in_data_block = True
                        data_block_start = buf_start_offset + offset
            buf_start_offset += buf_len
    ```
  - `main` (`tarwriter.py:178-183, 198-199`):
    ```python
        with io.open(args.input_file, "rb") as input_file:
            sparse_map = list(get_sparse_map(input_file))
            header_name = args.input_file
            if args.override_name:
                header_name = args.override_name
            tar_info = TarSparseInfo(header_name, sparse_map)
    ...
                output.write(tar_info.tobuf(tarfile.PAX_FORMAT))
                copy_sparse_data(input_file, output, sparse_map)
    ```
  - `TarSparseInfo.__init__`, `format_sparse_map`, and `tobuf` (`tarwriter.py:33-40, 58-81`):
    ```python
            if sparsemap is not None:
                self.type = tarfile.REGTYPE
                self.sparsemap = sparsemap
                self.sparsemap_buf = self.format_sparse_map()
                # compact size
                self.size = functools.reduce(
                    lambda x, y: x + y[1], sparsemap, 0
                ) + len(self.sparsemap_buf)
    ...
        def format_sparse_map(self):
            sparsemap_txt = (
                str(len(self.sparsemap))
                + "\n"
                + "".join("{}\n{}\n".format(*entry) for entry in self.sparsemap)
            )
            sparsemap_txt_len = len(sparsemap_txt)
            if sparsemap_txt_len % tarfile.BLOCKSIZE:
                padding = "\0" * (
                    tarfile.BLOCKSIZE - sparsemap_txt_len % tarfile.BLOCKSIZE
                )
            else:
                padding = ""
            return (sparsemap_txt + padding).encode()

        def tobuf(
            self,
            format=tarfile.PAX_FORMAT,
            encoding=tarfile.ENCODING,
            errors="strict",
        ):
            # pylint: disable=redefined-builtin
            header_buf = super().tobuf(format, encoding, errors)
            return header_buf + self.sparsemap_buf
    ```
  - `copy_sparse_data` (`tarwriter.py:135-146`):
    ```python
        for chunk in sparse_map:
            input_stream.seek(chunk[0])
            left = chunk[1]
            while left:
                if left > BUF_SIZE:
                    read = input_stream.readinto(buf)
                    output_stream.write(buf[:read])
                else:
                    buf_trailer = input_stream.read(left)
                    read = len(buf_trailer)
                    output_stream.write(buf_trailer)
                left -= read
    ```
- **What goes wrong**:
  1. `get_sparse_map()` detects holes at 512-byte (`tarfile.BLOCKSIZE`) granularity with no minimum hole size and no cap on entry count, so alternating 512-byte non-zero and 512-byte zero blocks produce `N = volume_size // 1024` entries: `2,097,152` entries for a default 2 GiB AppVM `private` volume, `10,485,760` entries for a default 10 GiB StandaloneVM/TemplateVM `root` volume, and `20,971,520` entries for a 20 GiB volume.
  2. `main()` materializes all `N` tuples into `sparse_map` in dom0 RAM. On CPython 3.12 (`tracemalloc` measured on `qubes.tarwriter.TarSparseInfo` with offsets >= 2 GiB), `sparse_map` consumes **126.9 B/entry** (list pointers + 2-tuples + freshly allocated `offset` and `512` `int` objects, since `512` exceeds CPython's small-int cache).
  3. While `sparse_map` remains live on `self.sparsemap`, `format_sparse_map()` passes a generator to `"".join(...)`, which CPython's `PySequence_Fast` materializes into a second `N`-element list of formatted strings, then allocates the joined string, the padded string, and the encoded `bytes` (`self.sparsemap_buf`), reaching a **205.9 B/entry traced peak** (actual process RSS is higher due to pymalloc/libc allocator overhead):
     - Default 2 GiB AppVM `private`: ~423 MiB traced (~470+ MiB RSS) + ~29 MiB `sparsemap_buf`.
     - Default 10 GiB StandaloneVM/TemplateVM `root`: **2.01 GiB traced (~2.3+ GiB RSS)** + ~157 MiB `sparsemap_buf`.
     - 20 GiB AppVM `private` or StandaloneVM `root`: **4.02 GiB traced (~4.5+ GiB RSS)** + ~315 MiB `sparsemap_buf`.
  4. `tobuf()` then allocates another full contiguous copy via `header_buf + self.sparsemap_buf` while `self.sparsemap` and `self.sparsemap_buf` stay pinned for the entire copy phase.
  5. Because Qubes OS caps dom0 memory at `dom0_mem=max:4096M` by default (typically leaving ~1.5-2.5 GiB free after Xorg, `qubesd`, `qmemman`, GUI daemons, and `qrexec-daemon`), backing up a single compromised 10-20 GiB qube exhausts dom0 RAM and triggers swap thrashing or the dom0 OOM killer — either killing `tarwriter` (permanently failing every backup job that includes that qube, via `backup.py:778-780`) or disrupting/killing other dom0 services (`qubesd`, `Xorg`, GUI/qrexec daemons).
  6. Even below the OOM threshold (e.g., on a default 2 GiB AppVM or dom0 with large swap), `copy_sparse_data()` executes `N` iterations of `input_stream.seek(chunk[0])` + `read(512)` + `write(512)`, discarding `BufferedReader`'s buffer on every seek and causing millions of dom0 syscalls and a ~29-315 MiB sparse map header that must also be parsed on restore.
  7. By contrast, if `tarwriter.py` caps the sparse map count (falling back to a single non-sparse range `[(0, total_size)]` or coalescing small holes below e.g. 64 KiB, matching LVM thin chunk size) and streams the sparse map instead of holding multiple copies in RAM, dom0 memory stays O(1).

### Preconditions under Qubes OS defaults and unverified assumptions
- **Preconditions**:
  - Default Qubes OS `lvm_thin` storage pool (or `zfs`), where `volume.export()` returns a block device so `backup.py:725` runs `qubes.tarwriter` (on `file-reflink` / `file` pools, `backup.py` invokes GNU `tar -Pc --sparse` instead, which operates at 4 KiB filesystem block granularity in C with ~16 B/entry).
  - The user or an automated profile backs up the compromised qube (`qvm-backup` or `admin.backup.Execute`).
  - For immediate dom0 OOM on a default 4 GiB dom0: either a default 10 GiB StandaloneVM/TemplateVM (`root.img`, ~2.3+ GiB RSS) under normal desktop memory usage, or an AppVM whose `private` volume has been enlarged to >= 16-20 GiB (~3.6-4.5+ GiB RSS). A default 2 GiB AppVM still consumes ~470+ MiB RSS and forces 2.1M seek/read syscalls.
- **Unverified assumptions**:
  - Live dom0 OOM-killer victim selection (whether the kernel always terminates `python3 -m qubes.tarwriter` vs terminating another dom0 daemon or wedging the desktop during swap thrashing) has not been tested on a live Qubes dom0 in this source-only review; the per-entry Python memory scaling was measured directly against `qubes.tarwriter.TarSparseInfo` on CPython 3.12 (`tracemalloc`).

### Decisive observation for a verification test
- Create a throwaway test qube on an `lvm_thin` pool (e.g., a 10 GiB StandaloneVM or an AppVM with a 16-20 GiB `private` volume) whose disk contains alternating 512-byte non-zero and 512-byte zero blocks, then run `qvm-backup` (or invoke `python3 -m qubes.tarwriter` against its exported block device) while recording `VmPeak`/`VmHWM`, dom0 `dmesg` OOM events, elapsed time, and `strace -c` `lseek`/`read` counts.
- **Expected pre-fix observation**: `qubes.tarwriter` `VmHWM` scales linearly at ~206+ MiB traced (~230+ MiB RSS) per GiB of crafted volume (>2 GiB for 10 GiB, >4 GiB for 20 GiB), triggering dom0 memory exhaustion / OOM kill and aborting the backup (or, if enough swap/RAM exists, emitting millions of `lseek`/`read` syscalls and a >150 MiB sparse map header).
- **Expected post-fix observation**: With hole coalescing and/or a sparse-map entry cap falling back to a contiguous range (and streaming output), `VmHWM` stays bounded (e.g., <20 MiB regardless of volume size), backup completes cleanly, and restored volume bytes match identically.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-051` (2019): backup compression filter validation on restore (unrelated).
  - `QubesOS/qubes-core-admin#1007` (closed PR, `tracker/docs/submissions.md:329`): `tarwriter: check a whole zero buffer at once` — performance PR skipping all-zero 400 KiB buffers in `get_sparse_map()`; did not address alternating 512-byte blocks or unbounded `sparse_map` RAM exhaustion.
  - `QubesOS/qubes-issues#11401` (`history.tsv:469`): `qvm-backup-restore` DoS on crafted backup header (restore side, unrelated).
- **Status**: **New** (not fixed, not reported, and not tracked in `history.tsv` or `ref/tracker/`).

### Comparison with `r43`
- `diff -u /srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/tarwriter.py /srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/tarwriter.py` returned exit code `0` with empty diff (`r43-delta.tsv:243` confirms `identical to r44`).
- **Status**: **`r43` has the exact same vulnerable code.**

### Cross-repo variant check
- `qubesidx.py similar -k 10 r44:qubes-core-admin/qubes/tarwriter.py:get_sparse_map` and `format_sparse_map` and `main`, plus `qubesidx.py query --tree r44 -k 10 "sparse map tar backup volume readinto memory unbounded list"`:
  - `qubes-core-admin/qubes/tarwriter.py` (`get_sparse_map`, `copy_sparse_data`, `TarSparseInfo.__init__`, `format_sparse_map`, `tobuf`, `realsize`, `main`, `finalize`) — all part of this chunk.
  - `qubes-core-admin/qubes/storage/file.py:bytes_used` (lines 59-64), `has_any_data` (lines 67-83), `create_sparse_file` (lines 623-633), `FileVolume.import_data` (lines 429-437) — checked; O(1) `os.fstat`/`SEEK_DATA`/`truncate`, no unbounded memory allocation.
  - `qubes-core-admin/qubes/storage/reflink.py:_create_sparse_file` (lines 501-505), `ReflinkVolume.import_data` (lines 371-379) — checked; O(1) `truncate`, no unbounded allocation.
  - `qubes-core-admin/qubes/utils.py:get_disk_usage_one` (lines 286-298) — checked; `os.stat` only.
  - `qubes-core-agent-linux/qubes-rpc/tar2qfile.c:main` (lines 957-1015) — checked; streams outer POSIX tar members sequentially in fixed buffers without building a per-block sparse map.
  - `qubes-core-admin/qubes/backup.py:Backup._wrap_and_send_files` (lines 687-788) — checked; streams `tar_sparse.stdout` in 400 KiB chunks via `handle_streams` (`backup.py:995-1028`), so the unbounded allocation is isolated to `qubes/tarwriter.py`.
- **Result**: No cross-repo sibling variants found in `r44`.

### Confidence
- **Confidence**: `high`
- **Reason**: The dom0 execution path on Qubes OS's default `lvm_thin` pool, absence of any cgroup/memory limit in `qubesd.service`, guest control over disk block contents (including unprivileged AppVM users), and deterministic linear memory growth (~206 B/entry traced -> >2.0 GiB for a default 10 GiB StandaloneVM/TemplateVM volume and >4.0 GiB for a 20 GiB volume against dom0's default 4 GiB RAM ceiling) are all directly verified from source and CPython 3.12 measurement.
