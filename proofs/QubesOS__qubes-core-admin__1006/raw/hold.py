import sys, time
chunks = []
for i in range(int(sys.argv[1]) // 64):
    chunks.append(b"\x01" * (64 << 20))
print("holding", len(chunks) * 64, "MiB", flush=True)
time.sleep(int(sys.argv[2]))
