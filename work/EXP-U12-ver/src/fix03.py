import sys
p = sys.argv[1]
s = open(p).read()
old = """    int tmpfd = -1;
    char *tempfile;
    if (asprintf(&tempfile, "%.248s.XXXXXX", fname) != -1) {"""
new = """    int tmpfd = -1;
    char *tempfile;
    const char *base = strrchr(fname, '/');
    int dirlen = base ? (int)(base + 1 - fname) : 0;

    /* limit only the last path component, the directory must stay intact */
    if (asprintf(&tempfile, "%.*s%.248s.XXXXXX", dirlen, fname, fname + dirlen) != -1) {"""
assert s.count(old) == 1
s = s.replace(old, new)
if "#include <string.h>" not in s:
    s = s.replace("#include <stdio.h>\n", "#include <stdio.h>\n#include <string.h>\n", 1)
open(p, "w").write(s)
