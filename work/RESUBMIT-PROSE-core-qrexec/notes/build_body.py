import hashlib
import json
import os
import sys

CUT = ", KSM run=0"
MARK = " [...]"
FENCE = "```"
LIMIT = 65536


def text(path):
    return open(path, encoding="utf-8").read().rstrip("\n")


def fold(spec, proof):
    parts = ["<details><summary>%s</summary>" % spec["summary"]]
    if spec.get("note"):
        parts.append(spec["note"])
    cuts = 0
    for name in spec["files"]:
        content = text(os.path.join(proof, name))
        if FENCE in content:
            sys.exit("%s contains a code fence" % name)
        cuts += content.count(CUT)
        parts.append("`%s`" % name)
        parts.append("%s\n%s\n%s" % (FENCE, content.replace(CUT, MARK), FENCE))
    parts.append("</details>")
    return "\n\n".join(parts), cuts


def main(visible, manifest, proof, trailer, out):
    specs = json.load(open(manifest, encoding="utf-8"))
    built = [fold(spec, proof) for spec in specs]
    folds = "\n\n".join(block for block, _cuts in built)
    if "KSM" in folds:
        sys.exit("KSM is still named in a fold")
    body = "\n\n".join([text(visible), folds, text(trailer)]) + "\n"
    if len(body) >= LIMIT:
        sys.exit("the body has %d characters, GitHub takes %d" % (len(body), LIMIT))
    open(out, "w", encoding="utf-8").write(body)
    print("characters %d, bytes %d, folds %d, log blocks %d, header fields cut %d, sha256 %s"
          % (len(body), len(body.encode()), len(specs), sum(len(spec["files"]) for spec in specs),
             sum(cuts for _block, cuts in built), hashlib.sha256(body.encode()).hexdigest()))


if __name__ == "__main__":
    main(*sys.argv[1:6])
