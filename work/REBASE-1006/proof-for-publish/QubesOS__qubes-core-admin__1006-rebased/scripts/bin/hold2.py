import sys
import time


def pswpout():
    with open("/proc/vmstat", encoding="ascii") as vmstat:
        for line in vmstat:
            if line.startswith("pswpout "):
                return int(line.split()[1])
    return 0


mib, hold_s = int(sys.argv[1]), float(sys.argv[2])
swap0 = pswpout()
t0 = time.monotonic()
chunks = []
for _ in range(mib // 64):
    chunks.append(b"\x01" * (64 << 20))
print(
    "allocated %d MiB in %.2f s, pswpout +%d pages"
    % (len(chunks) * 64, time.monotonic() - t0, pswpout() - swap0),
    flush=True,
)
time.sleep(hold_s)
