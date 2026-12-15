import re, sys
MARK = re.compile(r"^\s*ascii=TEST-(VICTIM-SECRET|ATTACKER-CONTENT|TRIGGER)-")
HEX = re.compile(r"^(\s*first_foreign_byte_at=\+0x[0-9a-f]+ hex=)([0-9a-f]+)$")
ASC = re.compile(r"^(\s*ascii=)(.*)$")
NOTE = "[left out: sample of unrelated guest memory]"

def redact(lines):
    out, n = [], 0
    i = 0
    while i < len(lines):
        h = HEX.match(lines[i])
        if h and i + 1 < len(lines) and ASC.match(lines[i + 1]):
            if MARK.match(lines[i + 1]):
                out += [lines[i], lines[i + 1]]
            else:
                out += [h.group(1) + NOTE, ASC.match(lines[i + 1]).group(1) + NOTE]
                n += 1
            i += 2
            continue
        out.append(lines[i]); i += 1
    return out, n

mode = sys.argv[1]
for path in sys.argv[2:]:
    text = open(path, encoding="utf-8", errors="surrogateescape").read()
    lines = text.split("\n")
    new, n = redact(lines)
    print(f"{n:3d} samples  {path}")
    if mode == "apply" and n:
        open(path, "w", encoding="utf-8", errors="surrogateescape").write("\n".join(new))
