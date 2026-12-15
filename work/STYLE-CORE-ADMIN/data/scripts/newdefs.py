import collections
import json
import os
import re
import subprocess
import sys

W = os.environ.get("REPOS_DIR", "work")
EXCLUDED = {"hippalectryon", "anon", "faycalbaklouti", "bhuvan-somisetty"}


def main():
    repo = sys.argv[1]
    raw = subprocess.run(
        ["git", "-C", f"{W}/{repo}", "log", "--since=2024-12-14", "--no-merges", "-p", "--format=\x1eC %H\t%an", "--", "*.py"],
        capture_output=True, text=True, check=True,
    ).stdout
    stats = collections.defaultdict(lambda: collections.Counter())
    new_files = collections.defaultdict(list)
    for chunk in raw.split("\x1e"):
        if not chunk.startswith("C "):
            continue
        header, _, body = chunk.partition("\n")
        sha, author = header[2:].split("\t")
        group = "excluded" if author in EXCLUDED else "norm"
        lines = body.split("\n")
        cur_file = None
        is_test = False
        for i, line in enumerate(lines):
            if line.startswith("+++ b/"):
                cur_file = line[6:]
                is_test = "/tests/" in cur_file or cur_file.startswith("tests/")
            if line.startswith("new file mode") and i + 3 < len(lines):
                nxt = next((l for l in lines[i:i + 6] if l.startswith("+++ b/")), None)
                if nxt:
                    path = nxt[6:]
                    head = "\n".join(l[1:] for l in lines[i:i + 40] if l.startswith("+"))
                    new_files[group].append({
                        "sha": sha[:10], "author": author, "path": path,
                        "lgpl_or_gpl_header": "General Public License" in head,
                        "spdx": "SPDX-License-Identifier" in head,
                    })
            m = re.match(r"^\+\s*(async\s+)?def\s+\w+\s*\((.*)$", line)
            if m and cur_file:
                sig = m.group(2)
                j = i
                while ")" not in sig.split("#")[0] and j + 1 < len(lines) and j - i < 15:
                    j += 1
                    sig += lines[j][1:] if lines[j].startswith("+") else lines[j]
                params = sig.split(")")[0]
                ret = ")".join(sig.split(")")[1:])
                plist = [p.strip() for p in params.split(",") if p.strip() and p.strip() not in ("self", "cls", "*", "/")]
                annotated = "->" in ret or any(":" in p for p in plist)
                key = "test" if is_test else "code"
                stats[group][f"{key}_new_defs"] += 1
                if annotated:
                    stats[group][f"{key}_new_defs_annotated"] += 1
    out = {"repo": repo, "window": "--since=2024-12-14 --no-merges, added def lines in *.py", "by_group": {k: dict(v) for k, v in stats.items()}, "new_files": new_files}
    print(json.dumps(out, indent=1))


if __name__ == "__main__":
    main()
