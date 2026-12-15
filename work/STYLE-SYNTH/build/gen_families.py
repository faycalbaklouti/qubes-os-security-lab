#!/usr/bin/env python3
"""Write references/families/<family>.md from the lanes' FAMILY.md files.

Keeps the shared-practice sections, drops the sections that propose changes
to the skills (those are merged into SKILL.md and listed in CHANGES.md), adds
a repository table, and appends the lanes' shared sub-guides.
"""
import json
import os
import re

import gen_guides as g

SHARED = {
    "build-ci": [("Template content", "template-content", g.IN + "/STYLE-BUILD-CI/shared/template-content.md")],
    "desktop-ui": [("Desktop environments", "desktop-environments",
                    g.IN + "/STYLE-DESKTOP-UI/repos/_desktop-environments-shared.md")],
}
DROP = re.compile(r"^(\d+\.?\s*)?(Corrections|Gaps|Method|Sources)\b", re.I)


def split_h2(text):
    parts = re.split(r"(?m)^## ", text)
    return parts[0], [p.split("\n", 1) for p in parts[1:]]


def scrub(text, fam):
    text = re.sub(r"`?/root/\.omo/agent/skills/[\w./-]*`?", "the installed skills", text)
    text = re.sub(r"`(?:prs|data)/[^`]*`", "the study data", text)
    text = re.sub(r"\bSTYLE-[A-Z-]+\b", "the family study", text)
    return g.fix_refs(text, fam)


def demote(body):
    return re.sub(r"(?m)^(#+) ", lambda m: "#" * (len(m.group(1)) + 1) + " ", body)


def main():
    index = json.load(open(g.ROOT + "/work/build/index.json"))
    os.makedirs(g.OUT + "/families", exist_ok=True)
    for lane, fam in g.LANES.items():
        text = open("%s/%s/FAMILY.md" % (g.IN, lane), encoding="utf-8").read()
        pre, secs = split_h2(text)
        title = pre.strip().split("\n", 1)[0].lstrip("# ").strip()
        title = re.sub(r",?\s*(and\s+)?(\d+\s+)?(gaps\s+and\s+)?corrections?\b.*$", "", title, flags=re.I)
        title = re.sub(r"\s*\(FAMILY\.md\)", "", title)
        intro = pre.strip().split("\n", 1)[1].strip() if "\n" in pre.strip() else ""
        intro = re.sub(r"\s*\(method at the end\)", "", intro)
        repos = sorted((x for x in index if x["family"] == fam), key=lambda x: x["repo"])
        out = ["# Family: %s" % fam, "", "%s." % title.rstrip("."), ""]
        if intro:
            out += [intro, ""]
        out += ["| Repository | Test | Guide |", "|---|---|---|"]
        out += ["| %s | %s | [repos/%s.md](../repos/%s.md) |" % (r["repo"], r["test"].replace("|", "\\|"),
                                                                 r["repo"], r["repo"]) for r in repos]
        n = 0
        for head, *rest in secs:
            body = rest[0] if rest else ""
            name = re.sub(r"^\d+\.?\s*", "", head.strip())
            if DROP.match(head.strip()):
                continue
            n += 1
            out += ["", "## %d. %s" % (n, name), "", body.strip()]
        for label, anchor, path in SHARED.get(fam, []):
            body = open(path, encoding="utf-8").read()
            body = re.sub(r"\A# [^\n]*\n", "", body).strip()
            n += 1
            out += ["", '<a id="%s"></a>' % anchor, "", "## %d. %s" % (n, label), "", demote(body)]
        result = scrub("\n".join(out) + "\n", fam)
        result = re.sub(r"\n{3,}", "\n\n", result)
        with open("%s/families/%s.md" % (g.OUT, fam), "w", encoding="utf-8") as f:
            f.write(result)
        print(fam, result.count("\n"), "lines,", len(repos), "repos")


if __name__ == "__main__":
    main()
