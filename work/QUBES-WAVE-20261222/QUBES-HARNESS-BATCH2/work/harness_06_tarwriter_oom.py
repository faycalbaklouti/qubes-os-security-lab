#!/usr/bin/env python3
import io
import os
import shutil
import sys
import tempfile
import tracemalloc

sys.path.insert(0, "<lanes>/QUBES-HARNESS-BATCH2/work")
import r44_env

r44_env.setup_r44_paths()

import tarfile
import qubes.tarwriter as tw


class CountingReader:
    def __init__(self, f):
        self._f = f
        self.seeks = 0
        self.reads = 0

    def seek(self, pos, whence=0):
        self.seeks += 1
        return self._f.seek(pos, whence)

    def read(self, n=-1):
        self.reads += 1
        return self._f.read(n)

    def readinto(self, b):
        self.reads += 1
        return self._f.readinto(b)


class NullWriter:
    def __init__(self):
        self.bytes_written = 0
        self.writes = 0

    def write(self, data):
        self.writes += 1
        self.bytes_written += len(data)
        return len(data)


def measure_size(tmpdir, size_mib):
    path = os.path.join(tmpdir, f"alt_{size_mib}m.img")
    pair = (b"\x41" * 512) + (b"\x00" * 512)
    chunk = pair * 1024
    with open(path, "wb") as f:
        for _ in range(size_mib):
            f.write(chunk)

    tracemalloc.start()
    with io.open(path, "rb") as inp:
        sparse_map = list(tw.get_sparse_map(inp))
        _, peak_after_map = tracemalloc.get_traced_memory()
        tar_info = tw.TarSparseInfo("vm1/private.img", sparse_map)
        _, peak_after_info = tracemalloc.get_traced_memory()
        hdr_buf = tar_info.tobuf(tarfile.PAX_FORMAT)
        _, peak_after_tobuf = tracemalloc.get_traced_memory()

        cr = CountingReader(inp)
        nw = NullWriter()
        tw.copy_sparse_data(cr, nw, sparse_map)
    tracemalloc.stop()

    entries = len(sparse_map)
    map_buf_len = len(tar_info.sparsemap_buf)
    os.remove(path)
    return {
        "size_mib": size_mib,
        "entries": entries,
        "peak_after_map": peak_after_map,
        "peak_after_info": peak_after_info,
        "peak_after_tobuf": peak_after_tobuf,
        "sparsemap_buf_bytes": map_buf_len,
        "hdr_buf_bytes": len(hdr_buf),
        "bytes_per_entry": peak_after_tobuf / entries,
        "copy_seeks": cr.seeks,
        "copy_reads": cr.reads,
    }


def main():
    print("=== Q44-G-0099-01: qubes.tarwriter unbounded sparse_map growth on alternating 512B blocks ===")
    tmpdir = tempfile.mkdtemp(prefix="q44_0099_01_", dir="<lanes>/QUBES-HARNESS-BATCH2/work")
    try:
        r16 = measure_size(tmpdir, 16)
        r64 = measure_size(tmpdir, 64)
        for r in (r16, r64):
            print(
                f"[SIZE={r['size_mib']} MiB] entries={r['entries']} "
                f"peak_map={r['peak_after_map']/1048576:.2f} MiB "
                f"peak_info={r['peak_after_info']/1048576:.2f} MiB "
                f"peak_tobuf={r['peak_after_tobuf']/1048576:.2f} MiB "
                f"({r['bytes_per_entry']:.1f} B/entry) "
                f"sparsemap_buf={r['sparsemap_buf_bytes']/1048576:.2f} MiB "
                f"copy_seeks={r['copy_seeks']} copy_reads={r['copy_reads']}"
            )

        ratio_entries = r64["entries"] / r16["entries"]
        ratio_peak = r64["peak_after_tobuf"] / r16["peak_after_tobuf"]
        proj_10g_gib = (r64["bytes_per_entry"] * (10 * 1024 * 1024)) / (1024 ** 3)
        proj_20g_gib = (r64["bytes_per_entry"] * (20 * 1024 * 1024)) / (1024 ** 3)
        print(
            f"[SCALING] 16->64 MiB: entries_ratio={ratio_entries:.2f}x, "
            f"peak_mem_ratio={ratio_peak:.2f}x; "
            f"projected traced peak: 10 GiB={proj_10g_gib:.2f} GiB, 20 GiB={proj_20g_gib:.2f} GiB"
        )
        ok = (
            r16["entries"] == 16 * 1024 + 1
            and r64["entries"] == 64 * 1024 + 1
            and ratio_peak > 3.5
            and r64["copy_seeks"] == r64["entries"]
        )
        print(f"RESULT: {'REPRODUCED' if ok else 'FAILED'}")
        return 0 if ok else 1
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
