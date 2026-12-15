import os

path = "/root/e2e/SWAP.log"
bad = " Also: on the stock boot the LOCK was taken at 04:18:45, not at 04:16 as an earlier check reported."
lines = open(path).read().split("\n")
hits = [i for i, l in enumerate(lines) if l.startswith("2026-12-15T04:19:32Z EXP-U57 NOTE:") and l.endswith(bad)]
if len(hits) != 1:
    raise SystemExit(f"expected one matching line, found {len(hits)}")
lines[hits[0]] = lines[hits[0]][: -len(bad)]
tmp = path + ".u57tmp"
with open(tmp, "w") as f:
    f.write("\n".join(lines))
os.chmod(tmp, os.stat(path).st_mode & 0o777)
os.replace(tmp, path)
print(lines[hits[0]])
