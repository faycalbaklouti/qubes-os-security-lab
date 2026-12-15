#!/usr/bin/env python3
import json
import re

import gen_guides as g

DOCS = ["qubes-doc", "qubesos.github.io", "qubes-posts", "qubes-secpack"]

HEAD = """# Repository index

Read `repos/<repo>.md` of the repository you are changing before you write any code there (SKILL.md C0.0), and its
family guide in `families/`. Each guide gives, in a table at its top, the exact test and lint commands, the helpers a
change must reuse and the test fixtures a new test goes into; below it, the repository's code style, commit and PR
habits and what its reviewers ask for, each measured on its own history (commits by people since Dec 2024, the 200
most recently updated PRs, as of 14 Dec 2026).

Commands below are the ones CI runs, or the build that stands in for tests where a repository has none. "none in CI"
means no lint job exists: then run nothing that reformats files, and match the file you edit. Lengths and counts in
the guides are reference data for judging a draft, never a pass or fail line.

| Repository | Family | Languages | Test | Lint | Guide |
|---|---|---|---|---|---|
"""

SHARED_CI = """
## Shared CI jobs

Most repositories include templates from QubesOS/qubes-continuous-integration (`r4.3/gitlab-*.yml` builds and
openQA, `common.yml` lint jobs). A repository runs the lint jobs only if its `.gitlab-ci.yml` extends `.lint` or
`.shellcheck`. `.lint` runs `black -l80 -v --diff --color --check --extend-exclude artifacts/ <DIR>` and, when a
`.pylintrc` exists, `pylint-3 --ignore=artifacts <DIR>`, with Fedora's current black. `.shellcheck` runs
`shellcheck -x -e SC1117` on tracked files that `file --mime-type` reports as shell scripts, skipping `.j2`, `.tpl`
and `.jinja` templates. Packaging-only repositories are checked by building with qubes-builderv2:
`./qb -c <component> -d <distribution> package fetch prep build` for every distribution in `.qubesbuilder`.
"""


def cell(text):
    return text.replace("|", "\\|").replace("\n", " ")


def main():
    index = json.load(open(g.ROOT + "/work/build/index.json"))
    for name in DOCS:
        text = open("%s/repos/%s.md" % (g.OUT, name), encoding="utf-8").read()
        field = dict(re.findall(r"^\| (\w+) \| (.*) \|$", text, flags=re.M))
        index.append(dict(repo=name, family="docs", languages=field["Languages"], test=field["Test"],
                          lint=field["Lint"]))
    inv = {x["name"] for x in g.INV}
    have = {x["repo"] for x in index}
    assert inv == have, (inv - have, have - inv)
    rows = ["| %s | %s | %s | %s | %s | [repos/%s.md](repos/%s.md) |" % (
        x["repo"], x["family"], cell(x["languages"]), cell(x["test"]), cell(x["lint"]), x["repo"], x["repo"])
        for x in sorted(index, key=lambda x: x["repo"])]
    with open(g.OUT + "/repos.md", "w", encoding="utf-8") as f:
        f.write(HEAD + "\n".join(rows) + "\n" + SHARED_CI)
    json.dump(sorted(index, key=lambda x: x["repo"]), open(g.ROOT + "/work/build/index-all.json", "w"), indent=1)
    print(len(rows), "rows")


if __name__ == "__main__":
    main()
