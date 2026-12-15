import sys
src, log, dst = sys.argv[1], sys.argv[2], sys.argv[3]
lines = open(log, encoding="utf-8").read().split("\n")
excerpt = lines[0:13] + ["[two driver version lines left out, see above]"] + lines[15:145]
text = open(src, encoding="utf-8").read()
assert text.count("@@FOLD@@") == 1
text = text.replace("@@FOLD@@", "```text\n" + "\n".join(excerpt) + "\n```")
open(dst, "w", encoding="utf-8").write(text)
