#!/usr/bin/env python3
"""EXP-U20: count crash reports per job and signature from campaign/jobs/*/*/fuzz.log
(libFuzzer -fork=1 copies each crashing child's report into fuzz.log)."""
import collections, glob, os, re
L = "/srv/qubes-lab/runs/completion-20261212/EXP-U20/campaign/jobs"
SKIP = re.compile(r"libc\.so|__asan|__ubsan|__sanitizer|fuzzer::|LLVMFuzzer|libFuzzer|abort|raise|pthread_kill|__assert|_start|__libc|g_assertion|g_log|qtest_|generic_fuzz|fuzz_|flush_events|main_loop|aio_|glib|qemu_main|memory_region_|access_with|address_space_stm|address_space_ldub|address_space_write\b|flatview_|qemu_bh|timerlist|bdrv_co|blk_aio_complete|coroutine")
START = re.compile(r"(ERROR: AddressSanitizer: [\w-]+|runtime error: [^\n]{0,70}|Assertion `[^']{0,80}' failed|assertion failed: \([^)]{0,60}\)|ERROR: libFuzzer: (?:out-of-memory|deadly signal|timeout))")
FRAME = re.compile(r"^\s+#\d+ 0x[0-9a-f]+ in (\w+)")
tot = collections.Counter()
for f in sorted(glob.glob(f"{L}/*/*/fuzz.log")):
    job = "/".join(f.split("/")[-3:-1])
    lines = open(f, errors="replace").read().splitlines()
    sigs = collections.Counter()
    i = 0
    while i < len(lines):
        m = START.search(lines[i])
        if m:
            kind = m.group(1)
            loc = re.search(r"(\S+\.(?:c|h|inc)):(\d+)", lines[i])
            frames = []
            j = i + 1
            while j < len(lines) and j < i + 80 and len(frames) < 3:
                fm = FRAME.match(lines[j])
                if fm and not SKIP.search(fm.group(1)):
                    frames.append(fm.group(1))
                if START.search(lines[j]) and j > i + 2:
                    break
                j += 1
            where = (os.path.basename(loc.group(1)) + ":" + loc.group(2)) if loc else ""
            kind = re.sub(r"0x[0-9a-f]+", "0x..", kind)
            sigs[(kind[:70], where, " <- ".join(frames))] += 1
            i = j
        else:
            i += 1
    if sigs:
        print(f"## {job}")
        for (k, w, fr), n in sigs.most_common():
            print(f"  {n:3d}  {k} {w}  [{fr}]")
            tot[job] += n
print("total reports per job:", dict(tot))
