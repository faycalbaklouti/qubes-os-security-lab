#!/usr/bin/env python3
"""Assemble out/reports/<report>/ from the working folders and write the queue updates (run on the lane host).

Usage: deliver.py OUT_DIR LAB_LANE_DIR
Each report folder gets the posted text, its body without the title line, the plan, every round's answers,
the final style check and COUNCIL.md (round, council item, result, record path). updates.json goes next to this script.
"""
import json
import pathlib
import re
import shutil
import sys

OUT = pathlib.Path(sys.argv[1])
LAB = sys.argv[2]
COUNCIL_LAB = "/srv/qubes-lab/runs/completion-20261212/COUNCIL"
COUNCIL_LOCAL = pathlib.Path("/srv/lanes/council")
TRACKER = "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs"

REPORTS = [
    {
        "name": "alex-schose__qubes-mcp__lead-clone",
        "dir": "qubes-mcp/lead-clone", "plan_dir": "qubes-mcp", "plan_item": "COMMUNITY-SEC-DRAFT-qubes-mcp",
        "item": "EXP-U43-ver-qubes-mcp-lead-clone-issue", "repo": "alex-schose/qubes-mcp",
        "texts": ["issue.md"], "proof": "alex-schose__qubes-mcp__v1.2.0-review", "page": "lead-clone.md",
        "channel": "public GitHub issue on alex-schose/qubes-mcp (no SECURITY.md, private reporting off; OPEN_QUESTIONS.md lines 8-10 invite design review in a GitHub issue)",
        "kind": "new-issue",
        "author": "anthropic/claude-fable-5-2 (text until 14 Dec 18:47 UTC), anthropic/claude-opus-5-5 (revisions after it)",
    },
    {
        "name": "alex-schose__qubes-mcp__menu-items",
        "dir": "qubes-mcp/menu-items", "plan_dir": "qubes-mcp", "plan_item": "COMMUNITY-SEC-DRAFT-qubes-mcp",
        "item": "EXP-U43-ver-qubes-mcp-menu-items-issue", "repo": "alex-schose/qubes-mcp",
        "texts": ["issue.md"], "proof": "alex-schose__qubes-mcp__v1.2.0-review", "page": "menu-items.md",
        "channel": "public GitHub issue on alex-schose/qubes-mcp (same reasons as the lead-clone report)",
        "kind": "new-issue",
        "author": "anthropic/claude-fable-5-2 (text until 14 Dec 18:47 UTC and the 15 Dec revisions for rounds 7 to 9), anthropic/claude-opus-5-5 (14 Dec revisions after 18:47 UTC)",
    },
    {
        "name": "alex-schose__qubes-mcp__name-probes",
        "dir": "qubes-mcp/name-probes", "plan_dir": "qubes-mcp", "plan_item": "COMMUNITY-SEC-DRAFT-qubes-mcp",
        "item": "EXP-U43-ver-qubes-mcp-policy-oracles-issue", "repo": "alex-schose/qubes-mcp",
        "texts": ["issue.md"], "proof": "alex-schose__qubes-mcp__v1.2.0-review", "page": "name-probes.md",
        "channel": "public GitHub issue on alex-schose/qubes-mcp (same reasons as the lead-clone report)",
        "kind": "new-issue",
        "author": "anthropic/claude-fable-5-2 (text until 14 Dec 18:47 UTC and the 15 Dec revision for round 11), anthropic/claude-opus-5-5 (14 Dec revisions after 18:47 UTC and the 15 Dec revisions for rounds 11 and 12)",
    },
    {
        "name": "slchris__qubes-salt-config__grpc-direct-calls",
        "dir": "slchris/grpc", "plan_dir": "slchris", "plan_item": "COMMUNITY-SEC-DRAFT-slchris",
        "item": "EXP-U52-ver-qubes-salt-config-grpcproxy-bypass", "repo": "slchris/qubes-salt-config",
        "texts": ["issue.md"], "proof": "slchris__qubes-air__direct-transport-calls", "page": "grpc.md",
        "channel": "public GitHub issue on slchris/qubes-salt-config (no SECURITY.md, private reporting off; the owner takes outside reports as public issues). Post first.",
        "kind": "new-issue",
        "author": "anthropic/claude-fable-5-2 (text until 14 Dec 18:47 UTC), anthropic/claude-opus-5-5 (revisions after it, including every 15 Dec revision from round 8 on)",
    },
    {
        "name": "slchris__qubes-air__ssh-direct-calls",
        "dir": "slchris/ssh", "plan_dir": "slchris", "plan_item": "COMMUNITY-SEC-DRAFT-slchris",
        "item": "EXP-U52-ver-qubes-air-sshproxy-bypass", "repo": "slchris/qubes-air",
        "texts": ["issue.md"], "proof": "slchris__qubes-air__direct-transport-calls", "page": "ssh.md",
        "channel": "public GitHub issue on slchris/qubes-air, after the qubes-salt-config report, with SALT_CONFIG_ISSUE_URL filled in",
        "kind": "new-issue",
        "author": "anthropic/claude-fable-5-2 (text until 14 Dec 18:47 UTC and the 15 Dec revisions for rounds 5 and 6), anthropic/claude-opus-5-5 (14 Dec revisions after 18:47 UTC and every 15 Dec revision from round 7 on)",
    },
    {
        "name": "Nio692001__qubes-bsd-guests__base-errata",
        "dir": "qubes-bsd-guests", "plan_dir": "qubes-bsd-guests", "plan_item": "COMMUNITY-SEC-DRAFT-qubes-bsd-guests",
        "item": "EXP-U54-BSD-GUESTS-base-errata", "repo": "Nio692001/qubes-bsd-guests",
        "texts": ["advisory.md", "contact-request.md"], "proof": "Nio692001__qubes-bsd-guests__openbsd-base-errata",
        "page": "README.md",
        "public": {"item": "COMMUNITY-SEC-DRAFT-bsd-public", "title": "issue-title.txt", "body": "issue.md",
                   "files": ["style-check-public.txt", "CHANGES-from-advisory-round-9.diff"]},
        "channel": "one public GitHub issue on Nio692001/qubes-bsd-guests for drop 1 and drop 2, as the user decided on 15 Dec 2026 at about 14:25 UTC; posted through the API without an issue template (POSTING.md note 9). Private vulnerability reporting was off at every check (API last at 15 Dec 21:16 UTC, Security tab page at 22:05 UTC); advisory.md and contact-request.md are the superseded private-channel texts and are not posted",
        "kind": "new-issue",
        "author": "anthropic/claude-opus-5-5 (every version of the advisory, the contact request and the proof index, from the first draft for round 2 on 14 Dec through every 15 Dec revision, and the public issue made from the round-9 advisory on 15 Dec); the joint plan of round 1 by anthropic/claude-fable-5-2",
        "dup": "qubes-bsd-guests/DUPLICATE-SEARCH-20261215.md",
    },
]


def result_line(log):
    text = log.read_text(errors="replace") if log.exists() else ""
    m = re.search(r"^RESULT: .*$", text, re.M)
    return m.group(0)[len("RESULT: "):] if m else "not finished"


def prose_rows(folder, prefix, item, first=2):
    logs = []
    for log in folder.glob(f"{prefix}*.log"):
        m = re.fullmatch(re.escape(prefix) + r"(\d+)(?:-(\w+))?\.log", log.name)
        if not m or int(m.group(1)) < first:
            continue
        logs.append((int(m.group(1)), 0 if m.group(2) else 1, m.group(2), log))
    rows = []
    for n, _, suffix, log in sorted(logs):
        res = result_line(log)
        if suffix:
            res = f"{suffix}, not counted ({res})"
        rows.append((f"{n}-{suffix}" if suffix else str(n), item, "prose", res))
    return rows


def council_rows(rep):
    plan_log = OUT / rep["plan_dir"] / "council-round-1.log"
    rows = [("1", rep["plan_item"], "plan", result_line(plan_log))]
    rows += prose_rows(OUT / rep["dir"], "council-round-", rep["item"])
    if rep.get("public"):
        rows += prose_rows(OUT / rep["dir"], "council-public-round-", rep["public"]["item"], first=1)
    return rows


def title_of(path):
    first = path.read_text().splitlines()[0]
    return first[len("Title: "):] if first.startswith("Title: ") else first


def models_of(path):
    lines = [l for l in path.read_text().splitlines() if l.startswith("Models used:")]
    return lines[-1] if lines else ""


def first_paragraph(path):
    body = path.read_text()
    if body.startswith("Title: "):
        body = body.split("\n", 1)[1]
    return body.strip().split("\n\n", 1)[0].strip()


def tag_of(title):
    m = re.search(r"\[(\w+:\w+)\]$", title)
    return m.group(1) if m else ""


updates = {}
for rep in REPORTS:
    src = OUT / rep["dir"]
    dst = OUT / "reports" / rep["name"]
    if dst.exists():
        shutil.rmtree(dst)
    dst.mkdir(parents=True)
    for text in rep["texts"]:
        shutil.copy(src / text, dst / text)
        shutil.copy(src / text.replace(".md", ".body.md"), dst / text.replace(".md", ".body.md"))
    for extra in ["style-check.txt", "PLAN.md", "POSTING.md"] + ([pathlib.Path(rep["dup"]).name] if rep.get("dup") else []):
        if (src / extra).exists():
            shutil.copy(src / extra, dst / extra)
    shutil.copy(OUT / "delivery" / "DUPLICATE-SEARCH.md", dst / "DUPLICATE-SEARCH.md")
    plan_src = OUT / rep["plan_dir"]
    for f in sorted(plan_src.glob("PLAN-round-1.md")) + sorted(plan_src.glob("RESPONSES-plan-round-1.md")) + sorted(plan_src.glob("RESPONSES-round-1.md")):
        shutil.copy(f, dst / ("plan-" + f.name))
    if not (dst / "PLAN.md").exists() and (plan_src / "PLAN.md").exists():
        shutil.copy(plan_src / "PLAN.md", dst / "PLAN.md")
    for f in sorted(src.glob("RESPONSES-round-*.md")):
        shutil.copy(f, dst / f.name)
    pub = rep.get("public")
    if pub:
        for f in [src / pub["title"], src / pub["body"], *(src / n for n in pub["files"]),
                  *sorted(src.glob("QUESTION-public-round-*.txt")), *sorted(src.glob("RESPONSES-public-round-*.md"))]:
            shutil.copy(f, dst / f.name)
    rows = council_rows(rep)
    lines = [f"# Council record: {rep['name']}", "",
             f"Repository: {rep['repo']}. Every round's prompt, critiques, SUMMARY.md and RESPONSES.md are in the record folder.", "",
             "| Round | Council item | Kind | Result | Record (lab host) |", "|---|---|---|---|---|"]
    for n, item, kind, res in rows:
        lines.append(f"| {n} | `{item}` | {kind} | {res} | `{COUNCIL_LAB}/{item}/round-{n}/` |")
    (dst / "COUNCIL.md").write_text("\n".join(lines) + "\n")
    main_text = dst / rep["texts"][0]
    updates[rep["item"]] = {
        "kind": rep["kind"],
        "target": rep["repo"],
        "channel": rep["channel"],
        "title": title_of(main_text),
        "kind_priority": tag_of(title_of(main_text)),
        "security_grounds": first_paragraph(main_text),
        "notes": ("Text written by writer lane COMMUNITY-SEC-DRAFT and council-clean at its last round (council_last_round). "
                  "Post only the files in planned, after publishing the proof folder in proof and filling TRACKER_SHA as "
                  "POSTING.md says. The older planned texts and proof folders of the finder and verifier lanes must not be "
                  "posted or published for this item."),
        "planned": [f"{LAB}/reports/{rep['name']}/{t}" for t in rep["texts"]],
        "planned_body": [f"{LAB}/reports/{rep['name']}/{t.replace('.md', '.body.md')}" for t in rep["texts"]],
        "proof": f"{LAB}/proof-for-publish/{rep['proof']}/ (publish first; the text links {TRACKER}/{rep['proof']}/{rep['page']})",
        "council_record": f"{LAB}/reports/{rep['name']}/COUNCIL.md; rounds under {COUNCIL_LAB}/{rep['item']}/ and {COUNCIL_LAB}/{rep['plan_item']}/round-1/",
        "council_last_round": f"round {rows[-1][0]}: {rows[-1][3]}",
        "models_line": models_of(main_text),
        "author_model": rep["author"] + "; see SUMMARY.md",
        "posting_notes": f"{LAB}/reports/{rep['name']}/POSTING.md",
        "duplicate_search": f"{LAB}/reports/{rep['name']}/DUPLICATE-SEARCH.md" + (f" and {LAB}/reports/{rep['name']}/DUPLICATE-SEARCH-20261215.md" if rep.get("dup") else ""),
        "writer_lane": "COMMUNITY-SEC-DRAFT",
    }
    if pub:
        body, title = (f"{LAB}/reports/{rep['name']}/{pub[k]}" for k in ("body", "title"))
        updates[rep["item"]].update({
            "lane": "COMMUNITY-SEC-DRAFT",
            "title": title_of(dst / pub["title"]),
            "kind_priority": tag_of(title_of(dst / pub["title"])),
            "security_grounds": first_paragraph(dst / pub["body"]),
            "planned": [body, title],
            "body_file": body,
            "title_file": title,
            "planned_body": None,
            "models_line": models_of(dst / pub["body"]),
            "council_record": (f"{LAB}/reports/{rep['name']}/COUNCIL.md; public-issue rounds under {COUNCIL_LAB}/{pub['item']}/, "
                               f"advisory rounds under {COUNCIL_LAB}/{rep['item']}/ and {COUNCIL_LAB}/{rep['plan_item']}/round-1/"),
            "notes": ("User decision, 15 Dec 2026 at about 14:25 UTC, relayed by the orchestrator: \"post in public issue tracker in their's\". "
                      "Post title_file as the title and body_file as the body of one public issue in Nio692001/qubes-bsd-guests, through the "
                      "API without an issue template, after publishing the proof folder in proof and filling TRACKER_SHA as POSTING.md "
                      "says. Right before posting, check private vulnerability reporting again; if it is on, hold the item and ask the "
                      "orchestrator. advisory.md and contact-request.md in the report folder are the superseded private-channel texts: "
                      "don't post them. The older planned texts and proof folders of the finder and verifier lanes must not be posted "
                      "or published for this item."),
        })
    print(rep["name"], "->", rows[-1][0], rows[-1][3])

shutil.copy(OUT / "delivery" / "README-report-folder.md", OUT / "reports" / "README.md")
(pathlib.Path(__file__).parent / "updates.json").write_text(json.dumps(updates, indent=2, ensure_ascii=False) + "\n")
print("updates.json written")
