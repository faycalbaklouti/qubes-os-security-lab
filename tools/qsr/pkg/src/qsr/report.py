"""The plain-English report of one review."""

from typing import assert_never

from qsr.review import Checked, Plan, answered, survived
from qsr.schema import FinderReport, Finding, Lane, RefuterReport


def _finding(finding: Finding, reporter: Lane) -> list[str]:
    return [
        f"### [{finding.severity}] {finding.title} (found by {reporter})",
        "",
        (
            f"- **Where:** `{finding.file}:{finding.line}`. **Attacker:** {finding.attacker}. "
            f"**Boundary:** {finding.boundary}."
        ),
        f"- **Source:** {finding.source}. **Sink:** {finding.sink}.",
        f"- **Scenario:** {finding.exploit_scenario}",
        f"- **Finder's own check:** {finding.verification}",
    ]


def _block(item: Checked) -> list[str]:
    lines = _finding(item.finding, item.reporter)
    match item.outcome:
        case RefuterReport() as answer:
            place = "inside" if answer.in_threat_model else "outside"
            severity = answer.severity or "none"
            verdict = f"{answer.verdict}, {place} the threat model, severity {severity}"
            lines.append(f"- **{item.refuter} refuter:** {verdict}. {answer.reasoning}")
            lines.append(f"- **Refuter's test:** {answer.test}")
        case str() as reason:
            lines.append(f"- **{item.refuter} refuter:** gave no answer ({reason}).")
        case _:
            assert_never(item.outcome)
    return [*lines, ""]


def _lane_line(lane: Lane, found: FinderReport | str) -> str:
    match found:
        case FinderReport():
            counts = (
                f"{len(found.findings)} findings, {len(found.outside_threat_model)} outside the threat model, "
                f"{len(found.files_reviewed)} files read"
            )
            return f"- **{lane}:** {counts}. {found.summary}"
        case str():
            return f"- **{lane}:** failed: {found}"
        case _:
            assert_never(found)


def write(plan: Plan, found: dict[Lane, FinderReport | str], checked: list[Checked]) -> str:
    """Build the report: findings both lanes accept first, then the rest, then each lane's summary."""
    kept = [item for item in checked if survived(item)]
    dropped = [item for item in checked if not survived(item)]
    target = plan.target
    scope = f"change {target.base[:12]}..{target.rev[:12]}" if target.base else f"{target.label} at {target.rev[:12]}"
    intro = (
        f"Files in scope: {len(plan.files)}. Each finding was handed to the other model family to disprove. "
        "Everything here is a lead to verify, not a confirmed vulnerability: nothing was run on a live system."
    )
    lines = [
        f"# Security review of {target.repo.name}, {scope}",
        "",
        intro,
        "",
        f"## Findings both model families accept ({len(kept)})",
        "",
    ]
    for item in kept:
        lines += _block(item)
    lines += [f"## Findings the other model family rejected or could not check ({len(dropped)})", ""]
    for item in dropped:
        lines += _block(item)
    outside = [
        (lane, finding) for lane, found_report in answered(found) for finding in found_report.outside_threat_model
    ]
    lines += [f"## Reported outside the threat model, not cross-checked ({len(outside)})", ""]
    for lane, finding in outside:
        lines += [*_finding(finding, lane), ""]
    lines += ["## What each lane said", ""]
    lines += [_lane_line(lane, report) for lane, report in found.items()]
    return "\n".join(lines) + "\n"
