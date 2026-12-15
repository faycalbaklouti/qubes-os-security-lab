import hashlib
import json
import os
import sys

R = "/srv/qubes-lab/runs/completion-20261212"
QUEUE = R + "/JUDGE-QUEUE"
ITEM_ID = "RESUBMIT-CODE-core-qrexec-263"
ITEM = "%s/items/%s.json" % (QUEUE, ITEM_ID)
LANE = R + "/RESUBMIT-PROSE-core-qrexec"
BODY = LANE + "/PR-263/body.md"
SOURCES = LANE + "/PR-263/model-line-sources.json"
COUNCIL = R + "/COUNCIL/RESUBMIT-PROSE-core-qrexec-263"
EXPECT = {
    "id": ITEM_ID,
    "lane": "RESUBMIT-CODE-core-qrexec",
    "kind": "pr-revision",
    "target": "QubesOS/qubes-core-qrexec#263",
    "branch": "fix/remotevm-transport-target",
    "base": "main",
    "head_commit": "f2ac6b7e6b684bb69321b3926cabf9fd2ab585b1",
    "tree_hash": "ce404c673990757b8aa7b1de00735face6451a8a",
    "proof": "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/"
             "proofs/QubesOS__qubes-core-qrexec__263/README.md",
}
NEW_KEYS = ("body_file", "body_council", "model_line_sources")


def sha(path):
    return hashlib.sha256(open(path, "rb").read()).hexdigest()


def main(apply):
    item = json.load(open(ITEM, encoding="utf-8"))
    for key, want in EXPECT.items():
        if item.get(key) != want:
            sys.exit("stop: the item's %s is %r, expected %r" % (key, item.get(key), want))
    for folder, suffix in (("held", ".md"), ("done", ".md"), ("claimed", ""), ("prejudge", ""), ("verdicts", ".json")):
        if os.path.exists("%s/%s/%s%s" % (QUEUE, folder, ITEM_ID, suffix)):
            sys.exit("stop: the item has a marker in %s/" % folder)
    if not os.path.isdir(COUNCIL):
        sys.exit("stop: no council record at %s" % COUNCIL)
    if open(BODY, encoding="utf-8").read().rstrip("\n").split("\n")[-1] != "Written with AI assistance.":
        sys.exit("stop: the body's last line is not the disclosure line")
    before = sorted(item)
    present = [k for k in NEW_KEYS + ("title_file",) if k in item]
    if present and not apply:
        print("already present: %s" % ", ".join(present))
    item["body_file"] = BODY
    item["body_council"] = COUNCIL
    item["model_line_sources"] = json.load(open(SOURCES, encoding="utf-8"))
    print("item before: sha256 %s, keys %d" % (sha(ITEM), len(before)))
    print("body: %s sha256 %s" % (BODY, sha(BODY)))
    print("keys added or set: %s" % ", ".join(k for k in NEW_KEYS))
    print("keys left as they were: %s" % ", ".join(k for k in before if k not in NEW_KEYS))
    if not apply:
        print("dry run: nothing written")
        return
    tmp = ITEM + ".tmp-prose"
    with open(tmp, "w", encoding="utf-8") as out:
        json.dump(item, out, indent=1)
    os.replace(tmp, ITEM)
    back = json.load(open(ITEM, encoding="utf-8"))
    for key, want in EXPECT.items():
        assert back[key] == want, key
    assert back["body_file"] == BODY and back["body_council"] == COUNCIL and "title_file" not in back
    print("item after: sha256 %s, keys %d" % (sha(ITEM), len(back)))


if __name__ == "__main__":
    main(len(sys.argv) > 1 and sys.argv[1] == "--apply")
