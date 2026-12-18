import select
import struct
import sys
import time

fd = open(sys.argv[1], "rb", buffering=0)
end = time.time() + float(sys.argv[2])
while time.time() < end:
    r, _, _ = select.select([fd], [], [], 0.2)
    if not r:
        continue
    data = fd.read(24)
    if len(data) < 24:
        break
    sec, usec, t, c, v = struct.unpack("<qqHHi", data)
    print(f"{time.time():.3f} type={t} code={c:#x} value={v}", flush=True)
