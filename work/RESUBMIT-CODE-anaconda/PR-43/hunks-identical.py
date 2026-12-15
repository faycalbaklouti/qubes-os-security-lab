import re, sys
def hunks(text):
    start = text.index("diff --git a/dracut/driver-updates-genrules.sh")
    end = text.index("\n-- \n", start)
    return text[start:end]
pr_diff = open(sys.argv[1]).read()
pr_patch = "\n".join(line[1:] for line in pr_diff.splitlines() if line.startswith("+") and not line.startswith("+++ b/0048")) + "\n"
new_patch = open(sys.argv[2]).read()
a, b = hunks(pr_patch), hunks(new_patch)
print("PR head's patch: code part %d bytes; final patch: code part %d bytes; identical: %s" % (len(a), len(b), a == b))
sys.exit(0 if a == b else 1)
