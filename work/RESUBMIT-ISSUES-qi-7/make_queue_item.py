#!/usr/bin/env python3
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path

LANE = Path(__file__).resolve().parent
RUNS = "/srv/qubes-lab/runs/completion-20261212"
REMOTE = f"{RUNS}/RESUBMIT-ISSUES-qi-7"
COUNCIL = f"{RUNS}/COUNCIL"
LOCAL_COUNCIL = Path("/srv/lanes/council")
SNAPSHOT = f"{RUNS}/GITHUB-SNAPSHOT"


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def snapshot_body(issue):
    script = (
        "import json, hashlib\n"
        f"d = json.load(open('{SNAPSHOT}/QubesOS__qubes-issues__{issue}.json'))\n"
        f"i = json.load(open('{SNAPSHOT}/INDEX.json'))\n"
        "print(hashlib.sha256((d.get('body') or '').encode()).hexdigest(), i.get('taken_at'), d.get('updatedAt'))\n"
    )
    out = subprocess.run(["ssh", "-o", "BatchMode=yes", "aws", "python3", "-"], input=script,
                         capture_output=True, text=True, timeout=120, check=True).stdout.split()
    return out[0], out[1], out[2]


def build(issue):
    folder = f"ISSUE-qubes-issues-{issue}"
    item = f"RESUBMIT-ISSUES-qi-7-{issue}"
    meta = json.loads((LANE / folder / "queue-meta.json").read_text())
    rounds = sorted((p for p in (LOCAL_COUNCIL / item).iterdir() if re.fullmatch(r"round-\d+", p.name)),
                    key=lambda p: int(p.name.split("-")[1]))
    attempts = sorted(p.name for p in (LOCAL_COUNCIL / item).iterdir()
                      if p.name.startswith("round-") and not re.fullmatch(r"round-\d+", p.name))
    last = rounds[-1]
    result = next(line for line in (last / "SUMMARY.md").read_text().splitlines() if line.startswith("RESULT:"))
    if not result.startswith("RESULT: clean"):
        sys.exit(f"{issue}: last round {last.name} is not clean: {result}")
    missing = [p.name for p in rounds if not (p / "RESPONSES.md").exists()]
    if missing:
        sys.exit(f"{issue}: rounds without RESPONSES.md: {missing}")
    body = (LANE / folder / "body.md").read_bytes()
    if body != (last / "inputs" / "body.md").read_bytes():
        sys.exit(f"{issue}: body.md differs from the artifact of {last.name}")
    current_sha, taken_at, updated_at = snapshot_body(issue)
    planned = [f"{REMOTE}/{folder}/body.md"]
    data = {
        "id": f"RESUBMIT-ISSUES-qi-7-qubes-issues-{issue}",
        "lane": "RESUBMIT-ISSUES-qi-7",
        "kind": "body-edit",
        "target": f"QubesOS/qubes-issues#{issue}",
        "target_url": f"https://github.com/QubesOS/qubes-issues/issues/{issue}",
    }
    if meta.get("security_grounds"):
        data["security_grounds"] = meta["security_grounds"]
    data.update({
        "edit": "Replace the issue body in place with body.md. The title stays.",
        "planned": planned,
        "planned_body_sha256": sha256(body),
        "current_body_sha256_at_snapshot": current_sha,
        "snapshot_taken_at": taken_at,
        "issue_updated_at_snapshot": updated_at,
        "title": "unchanged: " + (LANE / folder / "title.current.txt").read_text().strip(),
        "council_record": f"{COUNCIL}/{item}",
        "last_round": int(last.name.split("-")[1]),
        "council_result": "clean",
        "council_rounds": [p.name for p in rounds],
        "council_failed_attempts_kept": attempts,
        "style_check": f"{REMOTE}/{folder}/style-check.final.txt",
        "plan": f"{REMOTE}/{folder}/PLAN.md",
        "proof": meta.get("proof", ""),
        "linked_fix_pr": meta.get("linked_fix_pr", ""),
        "not_before": "",
        "model_line": next(line for line in body.decode().splitlines() if line.startswith("Models used:")),
        "model_line_sources": meta["model_line_sources"],
        "notes": meta.get("notes", ""),
    })
    if meta.get("proof_for_publish"):
        data["proof_for_publish"] = meta["proof_for_publish"]
    return data


def main():
    if len(sys.argv) != 2:
        sys.exit("usage: make_queue_item.py <issue>  (needs ISSUE-qubes-issues-<issue>/queue-meta.json and a clean last council round)")
    issue = int(sys.argv[1])
    data = build(issue)
    target = LANE / f"ISSUE-qubes-issues-{issue}" / f"RESUBMIT-ISSUES-qi-7-qubes-issues-{issue}.json"
    target.write_text(json.dumps(data, indent=2) + "\n")
    print(target, data["last_round"], data["council_result"], data["planned_body_sha256"][:16])


if __name__ == "__main__":
    main()
