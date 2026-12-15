import sys

path = sys.argv[1]
size = 128 << 20
with open(path, "wb") as f:
    f.truncate(size)
    for base in (20 << 20, 24 << 20):
        f.seek(base)
        lines = []
        for i in range(0, 1 << 20, 64):
            s = f"U33V-ATTACKER-CONTENT-{base + i:012d}-from-storage-qube"
            lines.append(s.ljust(63, "#")[:63] + "\n")
        f.write("".join(lines).encode())
print(f"IMAGE_READY {path} size={size} attacker_regions=20MiB+1MiB,24MiB+1MiB")
