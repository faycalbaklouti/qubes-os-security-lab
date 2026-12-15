import sys
src, log, dst = sys.argv[1], sys.argv[2], sys.argv[3]
lines = open(log, encoding="utf-8").read().split("\n")
blocks = {"@@FOLD_A@@": lines[0:13], "@@FOLD_B@@": lines[15:133]}
text = open(src, encoding="utf-8").read()
for key, part in blocks.items():
    assert text.count(key) == 1, key
    text = text.replace(key, "```text\n" + "\n".join(part) + "\n```")
open(dst, "w", encoding="utf-8").write(text)
