import os
import re
import subprocess

L = "/srv/lanes/CLOSE-11414"
PAGE = "proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md"
INDEX = "proofs/README.md"
A, B = L + "/tracker-work/a/", L + "/tracker-work/b/"

REPLACED_LINE_NO_AND_OLD_START = [
    (13, "- Live host: bare-metal Qubes OS 4.3.2 (R4.3), KSM off in dom0 (`DOM0_KSM=0`), `boot_id="),
    (21, "## Three-arm bare-metal result"),
    (23, "The disposable template `e2e-u23v-priv-dvm` (not in the backup, not the global default) holds "),
    (27, "| 1. stock | `c02ffb93` | exit 0 | `e2e-u23v-priv-dvm` | `disp8670` read "),
    (29, "| 3. reverted | `c02ffb93` | exit 0 | `e2e-u23v-priv-dvm` | `disp7716` read "),
    (33, "1. Paranoid restore of a backup holding a disposable template (`e2e-u23v-bkdvm`) and a qube (`e2e-u23v-bk2`)"),
    (34, "2. Restore of the first backup from dom0 without `--paranoid-mode`: exit 0, `default_dispvm=e2e-u23v-priv-dvm` kept."),
    (62, "- `unit-3arm.log`: three-arm unit test output on `main` `e4f81ba1`"),
]


def fences(note, lang, count):
    m = re.findall(r"^```%s\n(.*?)^```$" % lang, note, flags=re.S | re.M)
    assert len(m) == count, (lang, len(m))
    return [block.rstrip("\n").split("\n") for block in m]


note_text = open(L + "/tracker-note.md", encoding="utf-8").read()
note = note_text.split("\n")
quote = [ln for ln in note if ln.startswith(">")]
assert quote[0].startswith("> **Status, ") and quote[1] == ">" and len(quote) == 3, quote
models = [ln for ln in note if ln.startswith("Models used: ")]
row = [ln for ln in note if ln.startswith("| QubesOS/qubes-core-admin#1033 ")]
assert len(models) == 1 and len(row) == 1, (len(models), len(row))
models, row = models[0], row[0]
new_lines = fences(note_text, "markdown", 1)[0]
subject, row_subject = fences(note_text, "text", 2)
assert len(new_lines) == len(REPLACED_LINE_NO_AND_OLD_START) == 8, len(new_lines)
assert len(subject) == len(row_subject) == 1, (subject, row_subject)

src = open(A + PAGE, encoding="utf-8").read().split("\n")
assert src[0].startswith("# End-to-end proof:") and src[1] == "" and src[2].startswith("Posted commit:")
assert src[-1] == "" and src[-2].startswith("- `0001-ext-backup_restore-restrict-restored-default_dispvm.patch`")
page = list(src)
for (no, start), new in zip(REPLACED_LINE_NO_AND_OLD_START, new_lines):
    old = page[no - 1]
    assert old.startswith(start), (no, old[:80])
    page[no - 1] = new
    print("line %d\n  old: %s\n  new: %s" % (no, old, new))
page = page[:2] + quote + [""] + page[2:-1] + ["", models, ""]
text = "\n".join(page)
assert not re.search(r"e2e-|three-arm", text, re.I), re.findall(r".{20}(?:e2e-|three-arm).{20}", text, re.I)
open(B + PAGE, "w", encoding="utf-8").write(text)
open(L + "/page-after-edit.md", "w", encoding="utf-8").write(text)

idx = open(A + INDEX, encoding="utf-8").read().split("\n")
hits = [i for i, ln in enumerate(idx) if "(QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md)" in ln]
assert len(hits) == 1, hits
assert row.count("|") == idx[hits[0]].count("|") == 5
idx[hits[0]] = row
open(B + INDEX, "w", encoding="utf-8").write("\n".join(idx))

os.makedirs(L + "/scratch", exist_ok=True)


def put(name, body):
    open(L + "/scratch/" + name, "w", encoding="utf-8").write(body)


put("tracker-insert.md", "\n".join(quote) + "\n\n" + models + "\n")
put("tracker-insert-plain.md", "\n".join(q[2:] if q.startswith("> ") else q[1:] for q in quote) + "\n\n" + models + "\n")
put("tracker-row.md", row + "\n")
cells = [c.strip() for c in row.strip().strip("|").split("|")]
put("tracker-row-plain.md", "\n\n".join(cells[:3]) + "\n")
put("commit-msg.txt", subject[0] + "\n")
put("commit-msg-row.txt", row_subject[0] + "\n")
diff = subprocess.run(["git", "diff", "--no-index", "--no-color", "--no-prefix", "a/proofs", "b/proofs"],
                      cwd=L + "/tracker-work", capture_output=True, text=True)
open(L + "/tracker-note.patch", "w", encoding="utf-8").write(diff.stdout)
stat = subprocess.run(["git", "diff", "--no-index", "--shortstat", "a/proofs", "b/proofs"],
                      cwd=L + "/tracker-work", capture_output=True, text=True)
print("patch bytes", len(diff.stdout), "| old row line", hits[0] + 1, "|", stat.stdout.strip())
