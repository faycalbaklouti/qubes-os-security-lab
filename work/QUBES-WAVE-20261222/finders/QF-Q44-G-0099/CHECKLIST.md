# Bug-Class Sweep Checklist: Q44-G-0099 (`qubes-core-admin/qubes/tarwriter.py:1-209`)

Second-pass whole-chunk review across all 209 lines and 8 functions of `qubes-core-admin/qubes/tarwriter.py` (tree `r44`, identical to `r43`).

## a. C memory & integer safety
- **Checked**: Full file (`qubes/tarwriter.py:1-209`). Pure Python 3 module (`argparse`, `functools`, `os`, `subprocess`, `sys`, `tarfile`, `io`); no C extensions, `ctypes`, or manual memory management.
- **Integer handling**:
  - `TarSparseInfo.__init__` (`tarwriter.py:38-40`): `self.size` uses Python arbitrary-precision integers; verified `TarSparseInfo.tobuf(tarfile.PAX_FORMAT)` (`tarwriter.py:73-81`) emits PAX `size` extended header cleanly when `self.size >= 8 GiB` (`0o100000000000`).
  - `TarSparseInfo.realsize` (`tarwriter.py:52-56`): O(1) sum `self.sparsemap[-1][0] + self.sparsemap[-1][1]`. Minor non-security edge-case bug: if a direct Python API caller passes an empty list `sparsemap=[]`, `if self.sparsemap:` evaluates `False` and `realsize` returns `self.size` (`512`) instead of `0`; unreachable via `main()` because `get_sparse_map()` always yields at least `(buf_start_offset, 0)` at line 122.
  - `get_sparse_map` (`tarwriter.py:95-116`): `BUF_SIZE = 409600` (`800 * 512`) is an exact multiple of `tarfile.BLOCKSIZE` (`512`). Checked partial `readinto` behavior: `main()` opens `input_file` with `io.open(..., "rb")` (`io.BufferedReader`), whose `readinto()` loops until the buffer is full or EOF. Minor non-security quirk: `buf` is not zeroed between reads, so on a file > 409600 bytes whose size is not a multiple of 512 and ends with zero bytes, `buf[buf_len:offset+512]` contains stale bytes from the prior chunk, causing trailing zero bytes to be stored literally instead of as a hole (data integrity preserved; cannot occur on 512-byte-aligned block devices).
  - `copy_sparse_data` (`tarwriter.py:125-148`) and `finalize` (`tarwriter.py:151-154`): Checked short reads/writes. `copy_sparse_data` tracks `left -= read` and raises `EOFError("premature EOF")` if `not read` (lines 146-148). `output_stream` in `main()` is `io.BufferedWriter` (`io.open(..., "wb")` or `subprocess.Popen(..., stdin=PIPE)`), guaranteeing full writes or `OSError`. Minor non-security bug: neither `copy_sparse_data` nor `finalize` pads member payload to a 512-byte boundary before writing the two 512-byte EOF zero blocks when `file_size % 512 != 0` (tested on 600 B and 513 B files: GNU `tar` emits `tar: A lone zero block at 7`); unreachable for Qubes block volumes (`lvm_thin`/`zfs`), which are always multiples of 512 bytes.
- **Finding**: Clean for security; minor non-security edge cases noted above.

## b. Shared memory & double-fetch (TOCTOU)
- **Checked**: Two-pass reading of `input_file` between `get_sparse_map(input_file)` (`tarwriter.py:179`) and `copy_sparse_data(input_file, output, sparse_map)` (`tarwriter.py:199`), plus all storage drivers' `export()` methods (`qubes/storage/lvm.py:570-575`, `reflink.py:364-370`, `file.py:387-400`, `zfs.py:2515-2556`) and `qubes/backup.py:829-833`.
- **Analysis**:
  - Under Qubes OS defaults (`revisions_to_keep >= 1`, `snapshots_disabled = False`), `lvm.py:export()` returns `_vid_current` while running guests write only to `_vid_snap` (`lvm.py:804-819, 856-867`); `zfs.py:export()` clones the clean snapshot; `reflink.py:export()` returns `_path_clean` (and uses GNU `tar`, not `tarwriter`, unless renamed). Thus a running guest cannot mutate the volume open in `tarwriter.py` under defaults.
  - Even if `snapshots_disabled = True` (opt-in `revisions_to_keep = -1`) and dom0 starts the VM mid-backup after the initial check at `backup.py:829`, the block device size does not shrink and pass 2 copies exact `chunk[1]` byte counts matching the tar header `self.size`, so tar framing cannot be corrupted (only filesystem crash-consistency is affected); if a regular file shrinks, `copy_sparse_data` fails closed with `EOFError`.
- **Finding**: Clean for cross-boundary security.

## c. Path, filename & filesystem safety
- **Checked**: `TarSparseInfo.__init__` (`tarwriter.py:43-47`), `main` (`tarwriter.py:157-190`), and caller `Backup._wrap_and_send_files` (`qubes/backup.py:409-427, 709-755`).
- **Analysis**:
  - `args.input_file` comes from `volume.export()` in dom0 (`/dev/mapper/...`, `/dev/zvol/...`, or dom0-owned `/var/lib/qubes/...`); not guest-controlled.
  - `args.override_name` (`name`) is constructed in dom0 as `os.path.join(file_info.subdir, os.path.basename(file_info.name))` (`backup.py:739-744`), where `subdir = "vm%d/" % vm.qid` (`backup.py:409`) and `file_info.name = vol_name + ".img"` (`backup.py:417`) from fixed dom0 volume keys (`root`, `private`, `volatile`, `kernel`, `private-changes`); not guest-controlled.
  - `args.output_file` is always omitted (`"-"`, opening `"/dev/stdout"`) when called by `backup.py`. No temporary files are created by `tarwriter.py`.
  - Minor non-security quirk: if `--override-name` has no directory separator (direct CLI only, not `backup.py`), `os.path.dirname(name)` is `""`, producing `self.name = "/GNUSparseFile.<pid>/<basename>"` with a leading `/`; GNU tar uses `GNU.sparse.name` instead.
- **Finding**: Clean.

## d. Protocol framing & escaping
- **Checked**: `TarSparseInfo.__init__` (`tarwriter.py:41-47`), `TarSparseInfo.format_sparse_map` (`tarwriter.py:58-71`), `TarSparseInfo.tobuf` (`tarwriter.py:73-81`), `finalize` (`tarwriter.py:151-154`).
- **Analysis**:
  - PAX headers (`GNU.sparse.major`, `GNU.sparse.minor`, `GNU.sparse.name`, `GNU.sparse.realsize`) are serialized by stdlib `tarfile.TarInfo.tobuf(tarfile.PAX_FORMAT)`. `name` is dom0-controlled (`vm<qid>/<vol>.img`), and `realsize` is an integer string.
  - `format_sparse_map()` emits pure ASCII decimal digits, `\n`, and `\0` padding; `len(sparsemap_txt)` equals byte length in UTF-8, so padding calculation to 512 bytes is exact and cannot be broken by multi-byte characters or delimiter injection.
  - Missing 512-byte member alignment padding in `finalize()` only affects non-512-aligned files (see class a).
- **Finding**: Clean for injection/framing corruption; unbounded sparse-map length belongs to class h (`LEAD Q44-G-0099-01`).

## e. Command & option injection (Shell/C/Python)
- **Checked**: `main` (`tarwriter.py:157-196`) and `Backup._wrap_and_send_files` (`qubes/backup.py:735-755`), plus `QubesAdminAPI._load_backup_profile` (`qubes/api/admin.py:2390-2504`).
- **Analysis**:
  - `subprocess.Popen([args.use_compress_program], stdin=subprocess.PIPE, stdout=output)` (`tarwriter.py:190-195`) uses `shell=False` and a single-element argv list (no shell expansion, no argument splitting).
  - `self.compression_filter` originates from root-owned dom0 profile files `/etc/qubes/backup/<profile>.conf` (`api/admin.py:2399, 2499`) or dom0 CLI `qvm-backup -Z`, not from untrusted qubes.
  - `backup.py:739, 750` passes `--override-name=%s` and `--use-compress-program=%s` with `=`, and `path` is always an absolute dom0 path starting with `/`, preventing leading-dash option confusion in `argparse`.
- **Finding**: Clean.

## f. Policy, authorization & state machine
- **Checked**: `qubes/api/admin.py:2510-2600` (`admin.backup.Execute`, `Cancel`, `Info`, `Dom0HomeSize`), `qubes-rpc-policy/85-admin-backup-restore.policy`, `linux/systemd/qubesd.service`.
- **Analysis**:
  - `admin.backup.Execute` requires `dest_adminvm=True, scope="global", read=True, execute=True` and is not granted to ordinary qubes under default policies.
  - However, triggering `tarwriter.py` does NOT require the attacker to invoke `admin.backup.Execute`: the attacker merely writes alternating 512-byte non-zero/zero blocks to their own disk volume and waits for the user's routine `qvm-backup` or scheduled backup to run in dom0.
  - `qubesd.service` sets no `MemoryMax`, `MemoryHigh`, or cgroup memory cap on `qubesd` or its `python3 -m qubes.tarwriter` child processes (`KillMode=process`).
- **Finding**: Relevant to `LEAD Q44-G-0099-01` (no cgroup/memory limit isolates `tarwriter` from dom0).

## g. Network & firewall
- **Checked**: Full file (`qubes/tarwriter.py:1-209`).
- **Analysis**: No networking, sockets, DNS, or firewall logic present.
- **Finding**: Not applicable / clean.

## h. Error paths & resource exhaustion
- **Checked**: `get_sparse_map` (`tarwriter.py:84-122`), `main` (`tarwriter.py:178-205`), `TarSparseInfo.__init__` (`tarwriter.py:31-50`), `TarSparseInfo.format_sparse_map` (`tarwriter.py:58-71`), `TarSparseInfo.tobuf` (`tarwriter.py:73-81`), `copy_sparse_data` (`tarwriter.py:125-148`).
- **Analysis**:
  - **LEAD Q44-G-0099-01 (Resource Exhaustion — Dom0 OOM & CPU/I/O Storm)**:
    - `get_sparse_map` scans guest-controlled block devices (`lvm_thin` default pool, or `zfs`) at 512-byte granularity with no hole-coalescing or entry cap, allowing up to `volume_size // 1024` entries.
    - `main:179` materializes all entries into an in-memory Python list `sparse_map = list(get_sparse_map(input_file))` (~126.9 B/entry traced).
    - `TarSparseInfo.__init__:35-36` + `format_sparse_map:59-71` keeps `self.sparsemap` live while `"".join(generator)` forces CPython `PySequence_Fast` to allocate a second `N`-element string list, plus joined string, padded string, and encoded `bytes` (`self.sparsemap_buf`), peaking at **205.9 B/entry traced** (measured on CPython 3.12 for offsets >= 2 GiB): **2.01 GiB traced (~2.3+ GiB RSS)** for a default 10 GiB StandaloneVM/TemplateVM `root` volume (`qubes/config.py:79`) and **4.02 GiB traced (~4.5+ GiB RSS)** for a 20 GiB AppVM `private` or StandaloneVM volume, exceeding dom0's default `dom0_mem=max:4096M` ceiling.
    - `TarSparseInfo.tobuf:80` allocates an additional contiguous copy via `header_buf + self.sparsemap_buf`.
    - `copy_sparse_data:135-146` performs `input_stream.seek(chunk[0])` + `read(512)` per entry, discarding `BufferedReader` read-ahead on every 1 KiB and causing `volume_size // 1024` syscalls (10.5M for 10 GiB) when below OOM.
  - **Error paths**:
    - `copy_sparse_data:147-148` raises `EOFError` on unexpected EOF (fails closed).
    - `main:201-204` propagates `compress.returncode` (fails closed). If an exception (`BrokenPipeError`, `EOFError`) occurs inside `with io.open(...) as output:` (`tarwriter.py:184-200`), `compress.stdin.close()` and `compress.wait()` are skipped, but `main()` exits immediately with non-zero status and `backup.py:778-780` aborts the backup cleanly.
- **Finding**: **1 high-confidence lead (`LEAD Q44-G-0099-01`)**.

## i. Historical QSB & duplicate check
- **Checked**: `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- **Hits reviewed**:
  - `QSB-051` (2019): Insufficient validation of backup compression filter on **restore** — unrelated (restore path, not `tarwriter.py`).
  - `QubesOS/qubes-core-admin#1007` (closed perf PR, `submissions.md:329`): `tarwriter: check a whole zero buffer at once` — optimized all-zero 400 KiB buffer scanning in `get_sparse_map()`; did not address alternating 512-byte blocks, unbounded `sparse_map` memory allocation, or dom0 OOM.
  - `QubesOS/qubes-issues#11401` (`history.tsv:469`): DoS in `qvm-backup-restore` rejecting crafted backup headers — unrelated (restore side).
  - `QubesOS/qubes-issues#11383`, `#11402`: backup restore verification/exit-code bugs — unrelated.
- **Finding**: `LEAD Q44-G-0099-01` is **new** (not previously reported, fixed, or tracked in `history.tsv` or `ref/tracker/`).
