"""Add "proof_author_lane" to the judge queue item and change nothing else. Runs on the lab host.

usage: queue_key.py <item.json>
Re-reads the item, keeps its exact text, inserts the key before the final brace with the file's own indent, writes a
temp file in the same directory and renames it over the item. Refuses if the result does not parse back to the old
object plus the one key.
"""
import json
import os
import sys
import tempfile

path = sys.argv[1]
KEY, VALUE = "proof_author_lane", "REV-999-PROOF"
text = open(path).read()
old = json.loads(text)
if old.get(KEY) == VALUE:
    print("already there, nothing written")
    sys.exit(0)
assert KEY not in old, f"{KEY} is set to something else: {old[KEY]!r}"
body = text.rstrip()
assert body.endswith("}")
head = body[:-1].rstrip()
indent = " "
for line in text.splitlines()[1:]:
    if line.strip():
        indent = line[: len(line) - len(line.lstrip())]
        break
new_text = head + ",\n" + indent + json.dumps(KEY) + ": " + json.dumps(VALUE) + "\n}" + text[len(body):]
new = json.loads(new_text)
expect = dict(old)
expect[KEY] = VALUE
assert new == expect and list(new)[:-1] == list(old), "the item would change beyond the new key"
assert new_text.startswith(head), "existing bytes would change"
st = os.stat(path)
fd, tmp = tempfile.mkstemp(prefix=".REV-999-DEDUP.", suffix=".tmp", dir=os.path.dirname(path))
with os.fdopen(fd, "w") as f:
    f.write(new_text)
    f.flush()
    os.fsync(f.fileno())
os.chmod(tmp, st.st_mode & 0o777)
try:
    os.chown(tmp, st.st_uid, st.st_gid)
except PermissionError:
    pass
os.rename(tmp, path)
print("written:", path, len(text), "->", len(new_text), "bytes; keys", len(old), "->", len(new))
