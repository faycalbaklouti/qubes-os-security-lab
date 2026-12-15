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
    },
    {
        "name": "alex-schose__qubes-mcp__menu-items",
        "dir": "qubes-mcp/menu-items", "plan_dir": "qubes-mcp", "plan_item": "COMMUNITY-SEC-DRAFT-qubes-mcp",
        "item": "EXP-U43-ver-qubes-mcp-menu-items-issue", "repo": "alex-schose/qubes-mcp",
        "texts": ["issue.md"], "proof": "alex-schose__qubes-mcp__v1.2.0-review", "page": "menu-items.md",
        "channel": "public GitHub issue on alex-schose/qubes-mcp (same reasons as the lead-clone report)",
        "kind": "new-issue",
    },
    {
        "name": "alex-schose__qubes-mcp__name-probes",
        "dir": "qubes-mcp/name-probes", "plan_dir": "qubes-mcp", "plan_item": "COMMUNITY-SEC-DRAFT-qubes-mcp",
        "item": "EXP-U43-ver-qubes-mcp-policy-oracles-issue", "repo": "alex-schose/qubes-mcp",
        "texts": ["issue.md"], "proof": "alex-schose__qubes-mcp__v1.2.0-review", "page": "name-probes.md",
        "channel": "public GitHub issue on alex-schose/qubes-mcp (same reasons as the lead-clone report)",
        "kind": "new-issue",
    },
    {
        "name": "slchris__qubes-salt-config__grpc-direct-calls",
        "dir": "slchris/grpc", "plan_dir": "slchris", "plan_item": "COMMUNITY-SEC-DRAFT-slchris",
        "item": "EXP-U52-ver-qubes-salt-config-grpcproxy-bypass", "repo": "slchris/qubes-salt-config",
        "texts": ["issue.md"], "proof": "slchris__qubes-air__direct-transport-calls", "page": "grpc.md",
        "channel": "public GitHub issue on slchris/qubes-salt-config (no SECURITY.md, private reporting off; the owner takes outside reports as public issues). Post first.",
        "kind": "new-issue",
    },
    {
        "name": "slchris__qubes-air__ssh-direct-calls",
        "dir": "slchris/ssh", "plan_dir": "slchris", "plan_item": "COMMUNITY-SEC-DRAFT-slchris",
        "item": "EXP-U52-ver-qubes-air-sshproxy-bypass", "repo": "slchris/qubes-air",
        "texts": ["issue.md"], "proof": "slchris__qubes-air__direct-transport-calls", "page": "ssh.md",
        "channel": "public GitHub issue on slchris/qubes-air, after the qubes-salt-config report, with SALT_CONFIG_ISSUE_URL filled in",
        "kind": "new-issue",
    },
    {
        "name": "Nio692001__qubes-bsd-guests__base-errata",
        "dir": "qubes-bsd-guests", "plan_dir": "qubes-bsd-guests", "plan_item": "COMMUNITY-SEC-DRAFT-qubes-bsd-guests",
        "item": "EXP-U54-BSD-GUESTS-base-errata", "repo": "Nio692001/qubes-bsd-guests",
        "texts": ["advisory.md", "contact-request.md"], "proof": "Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata",
        "page": "README.md",
        "channel": "private GitHub security advisory (Security tab, 'Report a vulnerability') as SECURITY.md asks; it was off at 20:14 UTC, so until the maintainer switches it on the judge posts only contact-request.md through createIssue with issueTemplate 'Bug'",
        "kind": "private-advisory (fallback: contact-request issue)",
    },
]


def result_line(log):
    text = log.read_text(errors="replace") if log.exists() else ""
    m = re.search(r"^RESULT: .*$", text, re.M)
    return m.group(0)[len("RESULT: "):] if m else "not finished"


def council_rows(rep):
    rows = []
    plan_log = OUT / rep["plan_dir"] / "council-round-1.log"
    rows.append((1, rep["plan_item"], "plan", result_line(plan_log)))
    for log in sorted((OUT / rep["dir"]).glob("council-round-*.log"), key=lambda p: int(re.search(r"(\d+)", p.name).group(1))):
        n = int(re.search(r"(\d+)", log.name).group(1))
        if n == 1:
            continue
        rows.append((n, rep["item"], "prose", result_line(log)))
    return rows


def title_of(path):
    first = path.read_text().splitlines()[0]
    return first[len("Title: "):] if first.startswith("Title: ") else first


def models_of(path):
    lines = [l for l in path.read_text().splitlines() if l.startswith("Models used:")]
    return lines[-1] if lines else ""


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
    for extra in ["style-check.txt", "PLAN.md"]:
        if (src / extra).exists():
            shutil.copy(src / extra, dst / extra)
    plan_src = OUT / rep["plan_dir"]
    for f in sorted(plan_src.glob("PLAN-round-1.md")) + sorted(plan_src.glob("RESPONSES-*round-1.md")) + sorted(plan_src.glob("RESPONSES-round-1.md")):
        shutil.copy(f, dst / ("plan-" + f.name))
    if not (dst / "PLAN.md").exists() and (plan_src / "PLAN.md").exists():
        shutil.copy(plan_src / "PLAN.md", dst / "PLAN.md")
    for f in sorted(src.glob("RESPONSES-round-*.md")):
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
        "channel": rep["channel"],
        "title": title_of(main_text),
        "planned": [f"{LAB}/reports/{rep['name']}/{t}" for t in rep["texts"]],
        "planned_body": [f"{LAB}/reports/{rep['name']}/{t.replace('.md', '.body.md')}" for t in rep["texts"]],
        "proof": f"{LAB}/proof-for-publish/{rep['proof']}/ (publish first; the text links {TRACKER}/{rep['proof']}/{rep['page']})",
        "council_record": f"{LAB}/reports/{rep['name']}/COUNCIL.md; rounds under {COUNCIL_LAB}/{rep['item']}/ and {COUNCIL_LAB}/{rep['plan_item']}/round-1/",
        "council_last_round": f"round {rows[-1][0]}: {rows[-1][3]}",
        "models_line": models_of(main_text),
        "author_model": "anthropic/claude-fable-5-2 (first texts, until 18:47 UTC) and anthropic/claude-opus-5-5 (revisions after 18:47 UTC); see SUMMARY.md",
        "posting_notes": f"{LAB}/POSTING.md",
        "duplicate_search": f"{LAB}/DUPLICATE-SEARCH.md",
        "writer_lane": "COMMUNITY-SEC-DRAFT",
    }
    print(rep["name"], "->", rows[-1][0], rows[-1][3])

(pathlib.Path(__file__).parent / "updates.json").write_text(json.dumps(updates, indent=2, ensure_ascii=False) + "\n")
print("updates.json written")
